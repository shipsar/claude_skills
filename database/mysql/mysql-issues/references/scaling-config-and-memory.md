# Scaling, configuration and memory

## Contents

1. Scale in the right order
2. Partitioning
3. Read replicas and proxies
4. Sharding and Vitess
5. Memory and out-of-memory kills
6. Configuration baseline
7. Disk full
8. CPU saturation and write stalls

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. Scale in the right order

1. Fix the top statements by total latency (often 10× for free).
2. Cut connection count with pooling or a proxy.
3. Size the buffer pool so the working set fits in memory.
4. Cache hot reads in the application, with explicit invalidation.
5. Send lag-tolerant reads to replicas.
6. Archive or partition old data.
7. Scale the machine up.
8. Shard (Vitess/PlanetScale, or application-level) only when one primary's writes are the limit.

## 2. Partitioning

- **Helps:** very large time-series or log tables with retention (drop a partition instead of a giant `DELETE`); queries that always filter on the partition key.
- **Hurts:** every unique key, including the PK, must include the partition column; foreign keys aren't supported on partitioned InnoDB tables; queries without the key touch every partition; many partitions raise open-file and memory overhead.
- **Do:** `RANGE` (or `RANGE COLUMNS`) on a date for time series, created ahead of time by a scheduled job, with a `MAXVALUE` partition and an alert when data lands in it; check pruning with `EXPLAIN` (the `partitions` column); drop old partitions with `ALTER TABLE ... DROP PARTITION` (fast; ask first, it deletes data). Plan partitioning early: adding it later rebuilds the table.
- **Symptoms of trouble:** `Table has no partition for value ...` (missing future partition); queries scanning all partitions.

## 3. Read replicas and proxies

Replicas serve reports, exports and read-heavy endpoints that tolerate lag; see `replication-backup-and-recovery.md` for lag and read-after-write problems. Route with ProxySQL, MySQL Router, the host's reader endpoint, or the application. Never send writes or read-then-write flows to a replica.

## 4. Sharding and Vitess

- Pick a shard key that every hot query filters on and that spreads writes (often `tenant_id`/`account_id`); avoid keys with a few huge values.
- Cross-shard joins, transactions and unique constraints become costly; keep related rows on the same shard by using the same key.
- Vitess (and PlanetScale on top of it) handles routing (VSchema, vindexes), resharding and online DDL; plan for its query limitations and its approach to foreign keys before migrating.

## 5. Memory and out-of-memory kills

- **Symptoms:** `mysqld` killed by the OOM killer (`dmesg | grep -i oom`), restart and crash recovery, swap use.
- **Diagnose:** buffer pool size vs RAM; connection count × per-session buffers at peak; memory by component in `sys.memory_global_by_current_bytes` (8.0, with memory instrumentation on); large temp tables (`TempTable` engine, `temptable_max_ram`); many open tables or partitions.
- **Causes:** `innodb_buffer_pool_size` set too high for a host that also runs other things; per-session buffers (`sort_buffer_size`, `join_buffer_size`, `read_rnd_buffer_size`, `tmp_table_size`) raised globally; connection spikes; huge `IN` lists or range optimizer memory.
- **Fix:** buffer pool 50–75% of RAM on a dedicated host (less on small hosts); keep per-session buffers at defaults globally and raise per session; cap connections; set `temptable_max_ram`/`temptable_max_mmap` (8.0.23+) sensibly; on 8.0.28+ use `global_connection_memory_limit` / `connection_memory_limit` with `global_connection_memory_tracking = ON` to cap runaway sessions.

## 6. Configuration baseline

Starting points for a dedicated 8.0/8.4 InnoDB server. Managed hosts set many of these; check before overriding.

| Setting | Starting point | Why |
| --- | --- | --- |
| `innodb_buffer_pool_size` | 50–75% of RAM | working set in memory |
| `innodb_buffer_pool_instances` | 8 (for pools > 8 GB) | less contention |
| `innodb_redo_log_capacity` (8.0.30+) | enough for ~1 h of writes (often 2–8 GB+) | avoids checkpoint stalls; older versions: `innodb_log_file_size` × files |
| `innodb_flush_log_at_trx_commit` | 1 | durability; 2 loses up to ~1 s on OS crash |
| `sync_binlog` | 1 | binlog durability; with the above, crash-safe replication |
| `innodb_flush_method` | `O_DIRECT` on Linux | avoid double buffering |
| `innodb_io_capacity` / `_max` | match storage (e.g. 1000–2000 / 2000–4000 on SSD) | flushing speed |
| `innodb_dedicated_server` | `ON` on a dedicated host | auto-sizes buffer pool and redo (check results) |
| `max_connections` | sized to real pools + headroom | each costs memory when active |
| `table_open_cache`, `table_definition_cache` | above the number of tables in use | avoid reopening tables |
| `thread_cache_size` | default is usually fine; raise if `Threads_created` climbs | connection churn |
| `binlog_format` | `ROW` | safe replication; the variable itself is deprecated from 8.0.34 because ROW is the way forward |
| `binlog_expire_logs_seconds` | retention covering backups + PITR | disk vs recovery |
| `gtid_mode`, `enforce_gtid_consistency` | `ON` | failover and tooling |
| `sql_mode` | 8.0 defaults (strict) | data integrity |
| `transaction_isolation` | `REPEATABLE-READ` (or `READ-COMMITTED` for heavy concurrency) | locking behavior |
| `long_query_time`, `slow_query_log` | 0.5–1 s, `ON` | diagnosis |
| `performance_schema` | `ON` | diagnosis |

See what differs from defaults:

```sql
SELECT variable_name, variable_value, variable_source
FROM performance_schema.variables_info vi
JOIN performance_schema.global_variables gv USING (variable_name)
WHERE vi.variable_source <> 'COMPILED' ORDER BY variable_name;
```

Use `SET PERSIST` (8.0) or the config file / parameter group so changes survive restarts; ask before changing globals in production.

## 7. Disk full

- **Symptoms:** `ERROR 3 (HY000): Error writing file`, `The table is full`, writes hang, server stops.
- **Diagnose:** what grew: binlogs (`SHOW BINARY LOGS`), relay logs on replicas, the undo tablespaces (long transactions), temp files (`#sql` files, huge sorts), the general or slow log, one table (`information_schema.tables`), a shared `ibdata1` that never shrinks (old installs without `innodb_file_per_table`).
- **Fix:** purge binlogs safely (see `replication-backup-and-recovery.md`), rotate or disable the general log, end long transactions so undo can be truncated, drop data you are sure about (ask first). Never delete files in the data directory by hand. Then add capacity and alerts at 75% and 90%. Reclaiming space inside a table needs a rebuild (`OPTIMIZE TABLE` or an online tool).

## 8. CPU saturation and write stalls

- **Symptoms:** CPU at 100%; `Threads_running` high; or periodic write stalls with `Innodb_log_waits` or checkpoint age near capacity in `SHOW ENGINE INNODB STATUS`.
- **Causes:** full scans and N+1 floods; too many concurrent threads (consider `innodb_thread_concurrency` only as a last resort); redo log too small for the write rate; slow storage for flushes; adaptive hash index contention on some workloads (`innodb_adaptive_hash_index`, off by default in 8.4).
- **Fix:** fix the top statements first; limit concurrency at the proxy; size the redo log for the write rate; raise `innodb_io_capacity` on fast storage; scale up only after the top queries are fixed.
