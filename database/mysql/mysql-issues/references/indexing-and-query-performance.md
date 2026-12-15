# Indexing and query performance

## Contents

1. How InnoDB indexes work, in one screen
2. Reading EXPLAIN
3. Full table scan (missing index)
4. Wrong composite order and the leftmost prefix
5. Index exists but is not used
6. Filesort and temporary tables
7. Bad estimates and statistics
8. N+1 queries
9. OFFSET pagination
10. Too many, duplicate or unused indexes
11. Other query anti-patterns

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. How InnoDB indexes work, in one screen

- The table **is** the primary key index (clustered). Rows are stored in PK order.
- Every secondary index stores the PK columns at its leaf. A lookup through a secondary index goes index → PK → row, unless the index alone covers the query (`Using index`).
- So: a wide PK makes every secondary index wide; a random PK (UUIDv4) scatters inserts across the whole table; a covering index skips the second lookup.
- Composite indexes are used from the left. `(a, b, c)` serves `a`, `a,b`, `a,b,c`, but not `b` or `c` alone. The first range condition stops later columns from narrowing the search.

## 2. Reading EXPLAIN

```sql
EXPLAIN SELECT ...;                 -- plan only
EXPLAIN FORMAT=TREE SELECT ...;     -- 8.0.16+, readable tree
EXPLAIN ANALYZE SELECT ...;         -- 8.0.18+, runs it; actual rows and time per step
EXPLAIN FORMAT=JSON SELECT ...;     -- cost details, used_key_parts
```

Traditional output, column by column:

- `type` (best to worst): `const`/`eq_ref` → `ref` → `range` → `index` (full index scan) → `ALL` (full table scan). `ALL` or `index` on a big table in an OLTP query is the first red flag.
- `key` / `key_len`: which index and how many bytes of it are used. A short `key_len` on a composite index means only the leading columns help.
- `rows` × `filtered`: estimated rows examined and the share kept. A large `rows` with tiny `filtered` means most rows are read and thrown away.
- `Extra`: `Using index` (covering, good); `Using where` (filtering after reading rows); `Using filesort` (sort not served by an index); `Using temporary` (temp table for `GROUP BY`/`DISTINCT`/`UNION`); `Using join buffer (hash join)` (no usable index for the join); `Using index condition` (index condition pushdown, fine).

`EXPLAIN ANALYZE` shows `actual time=first..last rows=N loops=L`; compare estimated rows with actual rows to spot bad statistics.

## 3. Full table scan (missing index)

- **Symptoms:** slow endpoint that degrades as data grows; `sum_no_index_used` high in digests; `Select_scan` rising.
- **Diagnose:** `EXPLAIN` shows `type: ALL`; slow log shows `Rows_examined` far above `Rows_sent`.
- **Causes:** no index on filter, join or `ORDER BY` columns; FK columns without an index (InnoDB creates one automatically when you add an FK, but not if the FK is enforced only in the application or in Vitess/PlanetScale without FKs).
- **Fix:** add an index with an online algorithm:
  ```sql
  SET SESSION lock_wait_timeout = 5;
  ALTER TABLE orders ADD INDEX idx_orders_customer (customer_id), ALGORITHM=INPLACE, LOCK=NONE;
  ```
  On very large or busy tables use gh-ost or pt-online-schema-change (see `migrations-and-schema-changes.md`). Index creation is replicated and can lag replicas.

## 4. Wrong composite order and the leftmost prefix

- **Symptoms:** an index on the right columns exists but `key_len` shows only part of it used, or `Using filesort` appears.
- **Fix:** order columns **equality first, then the `ORDER BY` columns, then ranges**. For `WHERE tenant_id = ? AND status = ? ORDER BY created_at DESC LIMIT 20` use `(tenant_id, status, created_at)`; InnoDB reads it backwards for `DESC` (8.0 also supports descending indexes). Add the selected columns at the end to make it covering when the query is hot. A composite `(a, b)` makes a separate `(a)` index redundant.

## 5. Index exists but is not used

- **Function or expression on the column:** `WHERE DATE(created_at) = ?`, `WHERE YEAR(d) = 2026`, `WHERE LOWER(email) = ?`, `WHERE col + 1 = ?`. Rewrite as a range (`created_at >= ? AND created_at < ? + INTERVAL 1 DAY`) or add a functional index (8.0.13+): `ALTER TABLE users ADD INDEX ((LOWER(email)));` (or a generated column with an index).
- **Implicit type conversion:** comparing a `VARCHAR` column to a number (`WHERE phone = 5551234`) converts every row and can't use the index. Quote strings; match parameter types in the driver.
- **Charset or collation mismatch in joins:** joining a `utf8mb3` column to a `utf8mb4` column, or two different collations, prevents index use on one side. Make them identical.
- **Leading wildcard:** `LIKE '%term'`. Use a `FULLTEXT` index (`MATCH ... AGAINST`) or an external search engine.
- **`OR` across columns:** may use index merge, often poorly; rewrite as `UNION ALL`.
- **Low selectivity:** the optimizer correctly prefers a scan when most rows match.
- **Stale statistics or optimizer misestimate:** see section 7. Test with `FORCE INDEX` to confirm, but prefer fixing statistics or the query over leaving hints in code.
- **Invisible index:** `SELECT index_name, is_visible FROM information_schema.statistics WHERE table_name = 't';`.

## 6. Filesort and temporary tables

- **Symptoms:** `Using filesort`, `Using temporary`; `Created_tmp_disk_tables` and `Sort_merge_passes` rising; slow `GROUP BY` or `DISTINCT`.
- **Fix:** an index that delivers rows in the needed order (`WHERE` equality columns + `ORDER BY` columns); `GROUP BY` on indexed columns; select fewer and narrower columns (large `TEXT`/`BLOB` columns force on-disk temporary tables in older versions); `UNION ALL` instead of `UNION`. Raise `sort_buffer_size`, `tmp_table_size` and `max_heap_table_size` only per session for a known report, not globally (they are allocated per connection).

## 7. Bad estimates and statistics

- **Symptoms:** plan changes suddenly; `EXPLAIN ANALYZE` estimated rows far from actual; wrong join order.
- **Fix:** `ANALYZE TABLE t;` (cheap, brief lock) after large data changes. For skewed columns not worth indexing, add histograms (8.0+): `ANALYZE TABLE orders UPDATE HISTOGRAM ON status WITH 64 BUCKETS;`. Check `innodb_stats_persistent_sample_pages` for very large tables. For a regression after an upgrade, compare `optimizer_switch` and use optimizer hints (`/*+ JOIN_ORDER(...) */`, `/*+ INDEX(...) */`) as a temporary, documented fix.

## 8. N+1 queries

- **Symptoms:** one query per row of a list; digest with enormous `calls`; latency grows with list length.
- **Diagnose:** database call inside a loop; ORM lazy loading in templates or serializers (Rails `includes` missing, Django `select_related`/`prefetch_related` missing, Laravel Eloquent without `with()`, Hibernate/JPA lazy `@OneToMany` in a loop, Sequelize/TypeORM/Prisma relations loaded per row). Count queries per request in tests (Bullet gem, `django-debug-toolbar`, Laravel `preventLazyLoading()`, Hibernate statistics).
- **Fix:** one query with `WHERE id IN (...)` (chunked to a few thousand ids), a join, or eager loading. Add a test asserting the query count.

## 9. OFFSET pagination

- **Symptoms:** deep pages slow; duplicated or skipped rows as data changes.
- **Fix:** keyset pagination:
  ```sql
  SELECT id, created_at, title FROM posts
  WHERE (created_at, id) < (?, ?)
  ORDER BY created_at DESC, id DESC
  LIMIT 20;
  -- index (created_at, id)
  ```
  On older versions, row constructors in `WHERE` may not use the index; expand to `created_at < ? OR (created_at = ? AND id < ?)`. For counts, show an estimate or cap it; `COUNT(*)` scans an index fully.

## 10. Too many, duplicate or unused indexes

- **Symptoms:** slow inserts and updates, large indexes, replica lag on write bursts.
- **Diagnose:** `sys.schema_redundant_indexes`, `sys.schema_unused_indexes` (on every replica, after enough uptime), `pt-duplicate-key-checker`.
- **Fix:** make the index invisible first (`ALTER TABLE t ALTER INDEX idx INVISIBLE;`, 8.0+), watch for regressions for a full business cycle, then drop it. Keep indexes that back unique constraints or FKs.

## 11. Other query anti-patterns

| Pattern | Problem | Fix |
| --- | --- | --- |
| `SELECT *` on hot paths | blocks covering indexes; reads big `TEXT`/`JSON` | name the columns |
| `NOT IN (subquery)` with NULLs | returns no rows | `NOT EXISTS` |
| `COUNT(*) > 0` to test existence | counts everything | `EXISTS` or `LIMIT 1` |
| row-by-row inserts | round trip and commit per row | multi-row `INSERT` (500–5,000 rows), `LOAD DATA` |
| huge `IN (...)` lists | parse cost, range optimizer limits (`range_optimizer_max_mem_size`) | chunk, or join a temporary table |
| `ORDER BY RAND()` | sorts the whole table | random id in a known range, or precomputed sample |
| correlated subqueries | per-row execution in older versions | join or derived table |
| `GROUP BY` selecting non-aggregated columns | error with `ONLY_FULL_GROUP_BY`, random values without it | aggregate or add to `GROUP BY` |
| `INSERT ... SELECT` / `UPDATE ... JOIN` on big sets | long locks, huge transaction, replica lag | batch by PK range |
| `SQL_CALC_FOUND_ROWS` | deprecated, slow | separate `COUNT(*)` or no total |
