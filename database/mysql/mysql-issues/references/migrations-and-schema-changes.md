# Migrations and schema changes

Two things cause most MySQL migration outages: a DDL statement waiting for a metadata lock while every query queues behind it, and a "copy" algorithm rewriting a big table while holding locks and lagging every replica.

## Contents

1. Rules for every migration
2. Online DDL: INSTANT, INPLACE, COPY
3. Online schema change tools
4. Safe recipes
5. Backfills and big deletes
6. Expand and contract
7. Reviewing a migration
8. Rollback

## 1. Rules for every migration

- Set a short metadata lock timeout and retry:
  ```sql
  SET SESSION lock_wait_timeout = 5;
  ```
- State the algorithm and lock explicitly so MySQL errors out instead of silently choosing a blocking path:
  ```sql
  ALTER TABLE t ADD COLUMN note VARCHAR(255) NULL, ALGORITHM=INSTANT;
  ALTER TABLE t ADD INDEX idx_x (x), ALGORITHM=INPLACE, LOCK=NONE;
  ```
- DDL commits implicitly and can't be rolled back. One risky change per migration.
- Check for long transactions first (`information_schema.innodb_trx`).
- Test on a production-sized copy (snapshot restore, PlanetScale branch, Aurora clone) and time it, including replica lag.
- Deploy code compatible with both the old and new schema around the change.

## 2. Online DDL: INSTANT, INPLACE, COPY

| Change | Best algorithm (8.0) | Notes |
| --- | --- | --- |
| Add nullable column or column with constant default | `INSTANT` (8.0.12 at the end; any position from 8.0.29) | metadata only; instant changes per table are limited (64 row versions), then a rebuild is needed |
| Drop column | `INSTANT` from 8.0.29, else `INPLACE` (rebuild) | remove code usage first |
| Rename column | `INSTANT`/`INPLACE` | breaks running code; expand/contract |
| Add or drop secondary index | `INPLACE, LOCK=NONE` | reads and writes continue; replicas apply it serially afterwards (lag) |
| Add `FULLTEXT` / `SPATIAL` index | `INPLACE` but `LOCK=SHARED` for the first one | blocks writes |
| Change column type (e.g. `INT` → `BIGINT`), change charset | `COPY` | full rebuild, blocks writes: use an online tool |
| Extend `VARCHAR` length within the same length-byte range (≤255 or >255 bytes) | `INPLACE` without rebuild | crossing 255 bytes needs `COPY` |
| `NULL` ↔ `NOT NULL` | `INPLACE` with rebuild | rewrites the table; requires strict `sql_mode` to avoid silent changes |
| Add primary key | `INPLACE` with rebuild | expensive |
| Add foreign key | `INPLACE` only with `foreign_key_checks = 0`, otherwise `COPY` | consider whether you need DB-level FKs at your scale |
| `OPTIMIZE TABLE` | `INPLACE` rebuild | heavy I/O; replica lag |

Check behavior for your exact version in the MySQL manual's "Online DDL Operations" page; MariaDB and Aurora differ in details.

## 3. Online schema change tools

For rebuilds of large or hot tables:

- **gh-ost** (GitHub): triggerless, reads the binlog, throttles on replica lag and load, controllable cut-over. Needs row-based binlog and a PK or unique key.
- **pt-online-schema-change** (Percona Toolkit): trigger-based copy with `--max-lag`, `--chunk-time`; always `--dry-run` first, then `--execute`. Triggers add write overhead and conflict with existing triggers on older versions.
- **PlanetScale / Vitess:** non-blocking schema changes through deploy requests (online DDL with VReplication), with revert support.
- Both gh-ost and pt-osc need disk for a full copy and take a brief metadata lock at cut-over.

## 4. Safe recipes

**Add an index**

```sql
SET SESSION lock_wait_timeout = 5;
ALTER TABLE orders ADD INDEX idx_orders_status_created (status, created_at), ALGORITHM=INPLACE, LOCK=NONE;
```

**Drop an index safely**

```sql
ALTER TABLE orders ALTER INDEX idx_old INVISIBLE;   -- 8.0+, instant, reversible
-- watch slow log and latency for a business cycle, then:
ALTER TABLE orders DROP INDEX idx_old, ALGORITHM=INPLACE, LOCK=NONE;
```

**Widen an `INT` primary key to `BIGINT`** (before it overflows at 2,147,483,647, or 4,294,967,295 unsigned): use gh-ost or pt-osc, and change every FK column that references it in the same plan. Check headroom:

```sql
SELECT table_schema, table_name, auto_increment
FROM information_schema.tables
WHERE auto_increment IS NOT NULL ORDER BY auto_increment DESC LIMIT 20;
```

(On 8.0, `information_schema.tables.auto_increment` is cached; set `information_schema_stats_expiry = 0` in the session for fresh values.)

**Add a unique key**: find duplicates first (`SELECT col, COUNT(*) FROM t GROUP BY col HAVING COUNT(*) > 1`); adding a unique index with `ALTER IGNORE` was removed in 5.7, so clean data first.

**Convert to `utf8mb4`**: column-by-column with an online tool; check index length limits (3072 bytes with `DYNAMIC` row format; a `VARCHAR(255)` utf8mb4 is 1020 bytes, fine; older `COMPACT` tables limited to 767 bytes).

## 5. Backfills and big deletes

- Never run one `UPDATE`/`DELETE` over millions of rows: it holds row locks for the whole run, bloats undo, and replicates as one huge transaction (lag equals the time it took, at least).
- Batch by PK range, commit each batch, sleep between batches, and make it resumable:
  ```sql
  UPDATE orders SET total_cents = ROUND(total * 100)
  WHERE id BETWEEN ? AND ? AND total_cents IS NULL;
  ```
- For archiving or purging: `pt-archiver --purge --where 'created_at < NOW() - INTERVAL 90 DAY' --limit 1000 --commit-each` (dry-run first; note it has no separate safety flag), or drop whole partitions.
- Watch replica lag and history list length while it runs.

## 6. Expand and contract

For renames, type changes and splits that running code depends on:

1. add the new column or table;
2. write to both (app dual-write);
3. backfill in batches;
4. switch reads and verify;
5. stop writing the old one;
6. drop the old one in a later release.

## 7. Reviewing a migration

Flag these:

- no `lock_wait_timeout`;
- no explicit `ALGORITHM`/`LOCK` on a large table, or a change that needs `COPY` on a hot table without gh-ost/pt-osc;
- column type changes, charset conversions, PK changes or FK additions on large tables done inline;
- backfill or mass `UPDATE`/`DELETE` in the same migration, or unbatched;
- `RENAME` or `DROP` of something the deployed code uses;
- new tables without a PK, with `utf8`/`utf8mb3`, `MyISAM`, `FLOAT` money, `TIMESTAMP` for far-future dates;
- `NOT NULL` without a default added to a table that already has rows, under non-strict `sql_mode` (silently fills zero values);
- ORM-generated migrations that drop and recreate instead of renaming.

## 8. Rollback

DDL can't be rolled back in a transaction, so write the reverse migration explicitly and know which changes lose data (`DROP COLUMN`, narrowing types, deleting rows). Take a backup or keep the old column until the new path is proven. PlanetScale deploy requests can revert a schema change while keeping data written since.
