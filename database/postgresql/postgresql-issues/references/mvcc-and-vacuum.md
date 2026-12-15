# MVCC, VACUUM, bloat and wraparound

## Contents

1. The model
2. Table and index bloat
3. Autovacuum not keeping up
4. VACUUM can't remove dead rows (the xmin horizon)
5. Transaction ID wraparound
6. Slow index-only scans and stale visibility map
7. Safe maintenance commands

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. The model

An `UPDATE` writes a new row version and marks the old one dead; a `DELETE` marks the row dead. Dead versions stay until VACUUM removes them, and VACUUM can only remove versions that no running transaction could still see. Autovacuum runs VACUUM and ANALYZE in the background when a table crosses `autovacuum_vacuum_threshold + autovacuum_vacuum_scale_factor × rows` (defaults 50 + 20%). Every transaction also consumes a 32-bit transaction ID; old rows must be "frozen" before IDs wrap around.

HOT updates (heap-only tuples) avoid touching indexes when no indexed column changes and the page has free space. Fewer indexes and a lower `fillfactor` on update-heavy tables mean more HOT updates and less bloat.

## 2. Table and index bloat

- **Symptoms:** table or index size keeps growing while row count is flat; sequential scans get slower; more I/O for the same queries.
- **Diagnose:** `n_dead_tup` and `last_autovacuum` in `pg_stat_user_tables`; exact measurement with `pgstattuple` (`SELECT * FROM pgstattuple('t');` reads the whole table, so run off-peak) or `pgstattuple_approx`; HOT ratio:
  ```sql
  SELECT relname, n_tup_upd, n_tup_hot_upd,
         round(100.0 * n_tup_hot_upd / NULLIF(n_tup_upd, 0), 1) AS hot_pct
  FROM pg_stat_user_tables ORDER BY n_tup_upd DESC LIMIT 20;
  ```
- **Causes:** autovacuum too slow for the update rate; a long transaction or slot holding the xmin horizon; mass `DELETE` or `UPDATE` in one go; queue-like tables; many indexes preventing HOT.
- **Fix:** plain `VACUUM` makes space reusable but rarely shrinks the file. To return space to the OS without long locks use `pg_repack` (extension, online) or `REINDEX CONCURRENTLY` for indexes. `VACUUM FULL` and `CLUSTER` rewrite the table under `ACCESS EXCLUSIVE`, blocking all reads and writes: ask first and schedule downtime. For update-heavy tables: `ALTER TABLE t SET (fillfactor = 80);` (applies to new pages), and remove indexes on frequently updated columns that queries don't need. Delete big ranges in batches, or partition and drop whole partitions.

## 3. Autovacuum not keeping up

- **Symptoms:** `n_dead_tup` climbs on big tables; `last_autovacuum` days old; autovacuum workers always busy (`SELECT * FROM pg_stat_progress_vacuum;`).
- **Causes:** the default 20% scale factor means a 500 M-row table waits for 100 M dead rows; cost limits throttle workers; too few workers for many tables.
- **Fix:** per-table settings for big or hot tables:
  ```sql
  ALTER TABLE events SET (
    autovacuum_vacuum_scale_factor = 0.01,
    autovacuum_vacuum_insert_scale_factor = 0.02,   -- 13+, append-only tables
    autovacuum_analyze_scale_factor = 0.01);
  ```
  Globally consider `autovacuum_vacuum_cost_limit` (raise, e.g. 1000–2000 on fast storage), `autovacuum_vacuum_cost_delay` (2 ms default since 12), `autovacuum_max_workers` (restart needed before 18), and `maintenance_work_mem` / `autovacuum_work_mem`. Don't disable autovacuum on any table.

## 4. VACUUM can't remove dead rows (the xmin horizon)

- **Symptoms:** VACUUM runs but `n_dead_tup` stays high; `log_autovacuum_min_duration` shows "dead but not yet removable" (`tuples: ... are dead but not yet removable`).
- **Diagnose:** find what holds the oldest snapshot:
  ```sql
  SELECT 'session' AS src, pid::text AS id, age(backend_xmin) AS xmin_age, now() - xact_start AS held_for
  FROM pg_stat_activity WHERE backend_xmin IS NOT NULL
  UNION ALL
  SELECT 'slot', slot_name::text, age(xmin), NULL FROM pg_replication_slots WHERE xmin IS NOT NULL
  UNION ALL
  SELECT 'slot (catalog)', slot_name::text, age(catalog_xmin), NULL FROM pg_replication_slots WHERE catalog_xmin IS NOT NULL
  UNION ALL
  SELECT 'prepared xact', gid, age(transaction), now() - prepared FROM pg_prepared_xacts
  ORDER BY xmin_age DESC;
  ```
  The row with the largest `xmin_age` is what VACUUM is waiting on.
  Also check replicas with `hot_standby_feedback = on`: their long queries hold the primary's horizon.
- **Causes:** long-running or idle-in-transaction sessions; abandoned replication slots; forgotten prepared transactions (two-phase commit); long queries on replicas with feedback on.
- **Fix:** end the long transaction (ask first), drop abandoned slots after confirming no consumer needs them, `ROLLBACK PREPARED 'gid'` for orphaned prepared transactions, move long analytics to a replica without feedback or a separate system. Set `idle_in_transaction_session_timeout`; on 13+ `max_slot_wal_keep_size` caps how much WAL a slot can hold; on 17+ `transaction_timeout` caps any transaction's total length.

## 5. Transaction ID wraparound

- **Symptoms:** warnings `database "x" must be vacuumed within N transactions`; autovacuum runs "to prevent wraparound" on big tables and can't be cancelled; in the worst case the database refuses new transaction IDs (writes stop) until vacuumed.
- **Diagnose:**
  ```sql
  SELECT c.oid::regclass, age(c.relfrozenxid) AS xid_age,
         pg_size_pretty(pg_total_relation_size(c.oid)) AS size
  FROM pg_class c WHERE c.relkind IN ('r', 'm', 't')
  ORDER BY age(c.relfrozenxid) DESC LIMIT 20;
  ```
  Compare with `autovacuum_freeze_max_age` (200 M default). Multixact age: `mxid_age(relminmxid)`.
- **Causes:** the xmin horizon held back (section 4), autovacuum throttled on huge tables, very high transaction rates (many tiny transactions).
- **Fix:** remove whatever holds the horizon, then `VACUUM (FREEZE, VERBOSE) table;` on the oldest tables, largest age first. Never cancel an anti-wraparound autovacuum repeatedly. If the database has stopped accepting writes, follow the PostgreSQL documentation for your version ("Preventing Transaction ID Wraparound Failures"); on modern versions a plain `VACUUM` in the affected database is the fix, and single-user mode is rarely needed. Alert at 500 M age, long before the 2.1 B limit.

## 6. Slow index-only scans and stale visibility map

- **Symptoms:** `Index Only Scan` with high `Heap Fetches`.
- **Fix:** VACUUM the table (updates the visibility map); for insert-only tables on 13+, tune `autovacuum_vacuum_insert_scale_factor` so they get vacuumed.

## 7. Safe maintenance commands

| Command | Lock | Notes |
| --- | --- | --- |
| `VACUUM (VERBOSE, ANALYZE) t` | `SHARE UPDATE EXCLUSIVE` (reads and writes continue) | safe at any time; can be slow and I/O heavy |
| `ANALYZE t` | same | run after bulk loads |
| `REINDEX INDEX CONCURRENTLY i` | non-blocking (12+) | needs disk for a second copy |
| `pg_repack -t t` | brief exclusive lock at start and end | extension; needs a PK or unique not-null index |
| `VACUUM FULL t`, `CLUSTER t` | `ACCESS EXCLUSIVE` (blocks everything) | ask first; needs space for a full copy |
| `REINDEX` (no `CONCURRENTLY`) | blocks writes and reads using the index | avoid on live tables |
