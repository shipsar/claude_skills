# Indexing and query performance

## Contents

1. Reading EXPLAIN
2. Missing index (sequential scan on a big table)
3. Wrong column order in a composite index
4. Index exists but is not used
5. Bad row estimates and stale statistics
6. Sort or hash spilling to disk
7. N+1 queries
8. OFFSET pagination
9. Too many, duplicate or bloated indexes
10. Other query anti-patterns
11. Choosing an index type

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. Reading EXPLAIN

```sql
EXPLAIN (ANALYZE, BUFFERS, SETTINGS) SELECT ...;          -- runs the query
BEGIN; EXPLAIN (ANALYZE, BUFFERS) UPDATE ...; ROLLBACK;  -- for writes
EXPLAIN (GENERIC_PLAN) SELECT ... WHERE id = $1;          -- 16+, plan for a parameterized query
```

What to look at, in order:

1. **Rows read vs rows returned.** `Rows Removed by Filter` in the thousands to return ten rows means the index doesn't match the predicate.
2. **Estimated vs actual rows** (`rows=` vs `actual rows=`). Off by 10× or more means the planner is guessing; plans built on bad guesses choose the wrong join type and order.
3. **Node types.** `Seq Scan` on a large table in an OLTP query; `Sort` with `Sort Method: external merge Disk`; `Nested Loop` with a large outer side; `Hash` with `Batches: > 1`.
4. **Buffers.** `shared read` = from disk/OS cache, `shared hit` = from Postgres cache. Large `read` counts explain latency that looks random.
5. **loops.** Actual time and rows in a node are per loop; multiply by `loops`.
6. `Heap Fetches` on an `Index Only Scan`: the visibility map is stale; VACUUM the table.

## 2. Missing index (sequential scan on a big table)

- **Symptoms:** one endpoint is slow and gets slower as data grows; high CPU or I/O; `pg_stat_user_tables.seq_tup_read` huge.
- **Diagnose:** `EXPLAIN (ANALYZE, BUFFERS)` shows `Seq Scan` with large `Rows Removed by Filter`. Find the statement in `pg_stat_statements`.
- **Causes:** no index on the filter, join or sort columns; foreign key columns never indexed (Postgres does not index the referencing side automatically).
- **Fix:**
  ```sql
  SET lock_timeout = '5s';
  CREATE INDEX CONCURRENTLY idx_orders_customer_id ON orders (customer_id);
  ```
  `CONCURRENTLY` cannot run inside a transaction block (most migration tools need a "no transaction" flag). If it fails, it leaves an `INVALID` index: drop it with `DROP INDEX CONCURRENTLY` and retry.

Unindexed foreign keys (they also make `DELETE` on the parent scan the child and take long locks):

```sql
SELECT c.conrelid::regclass AS table_name, a.attname AS fk_column
FROM pg_constraint c
JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
WHERE c.contype = 'f'
  AND NOT EXISTS (
    SELECT 1 FROM pg_index i
    WHERE i.indrelid = c.conrelid AND i.indkey[0] = c.conkey[1]);
```

(Checks the first FK column; review multi-column FKs by hand.)

## 3. Wrong column order in a composite index

- **Symptoms:** an index on the right columns exists, but the plan still sorts or reads many index entries.
- **Diagnose:** `Index Scan` followed by `Sort`, or a large gap between index rows read and rows returned.
- **Causes:** B-tree indexes are used left to right. A range or inequality on an earlier column stops later columns from narrowing the scan or providing order.
- **Fix:** order columns **equality first, then sort, then range**. For `WHERE tenant_id = $1 AND status = 'open' ORDER BY created_at DESC LIMIT 20` use `(tenant_id, status, created_at DESC)`. Add `INCLUDE (col)` to make it covering so the query becomes an `Index Only Scan`. One composite index on `(a, b)` also serves queries on `a` alone; drop a separate `(a)` index.

## 4. Index exists but is not used

- **Diagnose and fix by cause:**
  - **Function or cast on the column:** `WHERE lower(email) = $1`, `WHERE created_at::date = $1`, `WHERE id::text = $1`. Rewrite as a range (`created_at >= $1 AND created_at < $1 + 1`) or create an expression index `ON users (lower(email))`.
  - **Type mismatch:** comparing `bigint` to `numeric`, or `varchar` to a parameter sent as `text` with a different collation. Match the parameter type.
  - **Leading wildcard:** `LIKE '%term'`. Use `pg_trgm` with a GIN index, or full-text search.
  - **`LIKE 'abc%'` with a non-C collation:** needs `text_pattern_ops` (or a `C` collation index).
  - **`OR` across different columns:** rewrite as `UNION ALL` of indexed branches, or rely on a BitmapOr with an index per column.
  - **Low selectivity:** the predicate matches a large share of the table, so a seq scan is correct. Use a partial index for the rare value: `CREATE INDEX ... ON jobs (created_at) WHERE status = 'pending'`.
  - **Generic plan for prepared statements** on skewed data (often after the 5th execution). Check with `EXPLAIN (GENERIC_PLAN)`; set `plan_cache_mode = force_custom_plan` for that role or query if needed.
  - **Stale statistics:** see next section.
  - **`random_page_cost` still 4 on SSD storage:** set 1.1 to 1.5 (per database or tablespace) so index scans are costed realistically.

## 5. Bad row estimates and stale statistics

- **Symptoms:** a plan suddenly flips after a bulk load or as data grows; estimated rows far from actual; nested loop over hundreds of thousands of rows.
- **Diagnose:** compare `rows=` with `actual rows=` node by node; `last_autoanalyze` is old in `pg_stat_user_tables`.
- **Causes:** no `ANALYZE` after a bulk load; skewed columns needing more histogram buckets; correlated columns (city and zip) that the planner assumes are independent.
- **Fix:** `ANALYZE table;` after bulk loads (autovacuum may lag). Raise targets for skewed columns: `ALTER TABLE t ALTER COLUMN c SET STATISTICS 1000; ANALYZE t;`. For correlated columns: `CREATE STATISTICS s (dependencies, ndistinct, mcv) ON city, zip FROM addresses; ANALYZE addresses;`. Never "fix" a plan by disabling planner methods globally (`enable_nestloop = off`).

## 6. Sort or hash spilling to disk

- **Symptoms:** `temp_blks_written` in `pg_stat_statements`; `log_temp_files` lines; `Sort Method: external merge Disk`, or `Batches: 8` on a Hash node.
- **Fix:** add an index that returns rows already ordered; reduce the rows sorted (filter first, select fewer columns); raise `work_mem` for that session or role (`SET work_mem = '64MB'` around the report), not globally, because every sort or hash node in every connection can use it.

## 7. N+1 queries

- **Symptoms:** a page makes 1 query plus 1 per row; `pg_stat_statements` shows a cheap query with enormous `calls`; latency grows with list length even though each query is fast.
- **Diagnose:** in code, a database call inside a loop over a result set, or ORM lazy loading in a template or serializer (Django `obj.related.field`, Rails `post.comments` in a loop, Prisma or TypeORM relation accessed per row, SQLAlchemy lazy relationships). Enable query logging in the test run and count queries per request.
- **Fix:** one round trip.
  ```sql
  SELECT * FROM comments WHERE post_id = ANY($1::bigint[]);  -- pass all ids as one array
  ```
  Or a join, or the ORM's eager loading: Django `select_related` / `prefetch_related`, Rails `includes`, SQLAlchemy `selectinload` / `joinedload`, Prisma `include`, Sequelize `include`, TypeORM `relations`. Add a test that asserts the query count for the endpoint.

## 8. OFFSET pagination

- **Symptoms:** page 1 is fast, page 500 is slow; rows skip or repeat between pages when data changes.
- **Cause:** `OFFSET n` reads and throws away `n` rows every time.
- **Fix:** keyset pagination on a unique, indexed ordering.
  ```sql
  SELECT id, created_at, title FROM posts
  WHERE (created_at, id) < ($1, $2)          -- last row of the previous page
  ORDER BY created_at DESC, id DESC
  LIMIT 20;
  -- index: (created_at DESC, id DESC)
  ```
  For "total count", show an estimate (`reltuples`) or cap the count; `count(*)` on a big table is a full scan.

## 9. Too many, duplicate or bloated indexes

- **Symptoms:** slow writes, WAL volume high, table's indexes bigger than its heap, HOT updates rare.
- **Diagnose:** unused-index query in `diagnostics-and-monitoring.md`. Duplicates and prefixes:
  ```sql
  SELECT indrelid::regclass, array_agg(indexrelid::regclass) AS same_columns
  FROM pg_index
  GROUP BY indrelid, indkey::text, indclass::text,
           coalesce(indexprs::text, ''), coalesce(indpred::text, '')
  HAVING count(*) > 1;
  ```
  Bloat: `pgstattuple`'s `pgstatindex()` (`avg_leaf_density` low) or estimate queries.
- **Fix:** drop unused or redundant indexes with `DROP INDEX CONCURRENTLY` after confirming zero scans on primary and every replica, and that no constraint relies on them. Rebuild bloated ones with `REINDEX INDEX CONCURRENTLY` (12+). Every index slows every `INSERT` and every non-HOT `UPDATE`; index columns you query, not columns you might query.

## 10. Other query anti-patterns

| Pattern | Problem | Fix |
| --- | --- | --- |
| `SELECT *` in hot paths | prevents index-only scans; reads TOASTed columns | select the columns you use |
| `NOT IN (subquery)` | wrong result if the subquery returns NULL; often slow | `NOT EXISTS` |
| `count(*) > 0` to test existence | counts everything | `EXISTS (SELECT 1 ...)` |
| huge `IN (...)` lists built in code | parse and plan cost, plan cache misses | `= ANY($1::type[])` |
| row-by-row inserts | one round trip and commit per row | multi-row `INSERT`, `COPY`, batch in a transaction |
| `UNION` where duplicates are impossible | needless sort/hash | `UNION ALL` |
| correlated subquery per row in `SELECT` | runs once per row | join or `LATERAL` |
| `ORDER BY random()` | sorts the whole table | `TABLESAMPLE`, or pick random ids from a known range |
| CTE assumed to be an optimization fence | 12+ inlines non-recursive CTEs | use `MATERIALIZED` / `NOT MATERIALIZED` explicitly |
| application-side joins or filtering | moves rows over the network | push into SQL |

## 11. Choosing an index type

| Type | Use for |
| --- | --- |
| B-tree (default) | equality, ranges, sorting, `LIKE 'prefix%'` (with the right opclass/collation) |
| Partial | a small subset queried often (`WHERE deleted_at IS NULL`, `status = 'pending'`) |
| Expression | queries on `lower(email)`, `(data->>'sku')` |
| Covering (`INCLUDE`) | index-only scans without widening the key |
| GIN | `jsonb` containment (`@>`; `jsonb_path_ops` is smaller), arrays, full-text `tsvector`, `pg_trgm` |
| GiST / SP-GiST | ranges, geometry (PostGIS), exclusion constraints, nearest neighbor |
| BRIN | huge append-only tables where values follow physical order (time series) |
| Hash | equality only; rarely better than B-tree |
| HNSW / IVFFlat (pgvector) | vector similarity search |
