# Scaling, configuration and memory

## Contents

1. Scale in the right order
2. Partitioning
3. Read replicas
4. Sharding
5. Memory and the OOM killer
6. Configuration baseline
7. Disk full
8. CPU saturation

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. Scale in the right order

1. Fix the top queries in `pg_stat_statements` (often 10× for free).
2. Add a pooler and cut connection count.
3. Tune autovacuum and memory settings for the hardware.
4. Cache hot reads in the application (with explicit invalidation).
5. Move reads that tolerate lag to replicas.
6. Partition very large tables for maintenance and retention.
7. Scale the machine up (more RAM so the working set fits).
8. Only then shard (Citus, PlanetScale Neki, application-level sharding).

## 2. Partitioning

- **When it helps:** tables in the hundreds of millions of rows or hundreds of GB; time-series or log data with retention (drop a partition instead of `DELETE`); queries that always filter on the partition key; vacuum on one huge table that never finishes.
- **When it hurts:** queries that don't filter by the key scan every partition; thousands of tiny partitions raise planning time and lock overhead; unique constraints must include the partition key.
- **Do:** declarative partitioning by range on time (monthly or daily), or by hash/list on `tenant_id`; create future partitions ahead of time (`pg_partman` or a scheduled job) and keep a `DEFAULT` partition empty with an alert; index each partition (an index on the parent cascades); detach with `ALTER TABLE ... DETACH PARTITION ... CONCURRENTLY` (14+) before dropping.
- **Symptoms of trouble:** inserts failing with `no partition of relation found for row` (missing future partition); every query showing `Append` over all partitions (`enable_partition_pruning`, key not in `WHERE`, or a function on the key).

## 3. Read replicas

Use for analytics, exports and read-heavy endpoints that tolerate a few seconds of lag. Problems and fixes are in `replication-backup-and-recovery.md` (lag, read-after-write, cancelled queries). Route in the application or with a proxy; never send writes or "read then write" flows to a replica.

## 4. Sharding

- Choose a shard key that every hot query filters on and that spreads load (often `tenant_id`/`account_id`). Avoid keys with a few huge values.
- Cross-shard joins, transactions and unique constraints get expensive or impossible; co-locate related tables by the same key.
- Options: Citus (distributed tables, reference tables), PlanetScale Neki, application-level sharding with a routing table. Each needs a resharding plan from day one.

## 5. Memory and the OOM killer

- **Symptoms:** `server process (PID ...) was terminated by signal 9: Killed` in the log; all connections drop and the server restarts in recovery; swap use; `out of memory` errors.
- **Diagnose:** OS logs (`dmesg | grep -i oom`), connection count at the time, queries with many sort/hash nodes or huge `IN` lists, `work_mem` value, `maintenance_work_mem` × autovacuum workers, extensions with memory leaks. On 14+, `pg_backend_memory_contexts` shows one session's memory and `pg_log_backend_memory_contexts(pid)` logs another's.
- **Causes:** `work_mem` × sort/hash nodes × active connections far exceeds RAM; too many connections; big `maintenance_work_mem` with many workers; hash aggregation on 13+ can use up to `work_mem × hash_mem_multiplier`.
- **Fix:** cut connections (pooler); lower global `work_mem` and raise it per session/role for reports; set `vm.overcommit_memory = 2` with a sane `vm.overcommit_ratio` on dedicated hosts so allocations fail instead of the OOM killer taking the postmaster; disable swap-heavy behavior; use huge pages for large `shared_buffers`.

## 6. Configuration baseline

Starting points for a dedicated server with `RAM` memory and SSD storage. Managed hosts set many of these for you; check before overriding.

| Setting | Starting point | Note |
| --- | --- | --- |
| `shared_buffers` | 25% of RAM | restart needed |
| `effective_cache_size` | 50–75% of RAM | planner hint only |
| `work_mem` | 4–64 MB | per sort/hash node per connection; raise per role |
| `maintenance_work_mem` | 256 MB–2 GB | VACUUM, CREATE INDEX |
| `max_connections` | 100–300 behind a pooler | each costs memory |
| `random_page_cost` | 1.1–1.5 on SSD | default 4 assumes spinning disks |
| `effective_io_concurrency` | 200 on SSD | bitmap heap scans, prefetch |
| `max_wal_size` | 4–16 GB+ | fewer forced checkpoints |
| `checkpoint_completion_target` | 0.9 | default from 14 |
| `wal_compression` | `lz4` or `zstd` (15+) | less WAL |
| `default_statistics_target` | 100 (raise per column) | |
| `autovacuum_vacuum_cost_limit` | 1000–2000 on fast storage | |
| `jit` | consider `off` for OLTP | JIT compile time can dominate short queries |
| `statement_timeout`, `idle_in_transaction_session_timeout` | set per role | |
| `track_io_timing` | `on` | I/O time in EXPLAIN and stats |
| `shared_preload_libraries` | `pg_stat_statements` (+ `auto_explain`) | restart |

Check what's set and where it came from:

```sql
SELECT name, setting, unit, source, pending_restart
FROM pg_settings WHERE source NOT IN ('default', 'override') ORDER BY name;
```

Apply with `ALTER SYSTEM SET ...; SELECT pg_reload_conf();` (or the host's parameter group). `pending_restart = true` means the value isn't active yet.

## 7. Disk full

- **Symptoms:** `could not extend file`, `No space left on device`, `PANIC` writing WAL; database refuses writes or shuts down.
- **Diagnose:** what grew? `pg_wal` (slots, failing archiving, `wal_keep_size`), a table or index (bloat, runaway inserts, a log table), temp files (huge sorts), server logs.
- **Fix:** free space safely: fix or drop the stuck slot (ask first), fix `archive_command`, remove old server logs, drop data you are sure you don't need. Never delete files inside `pg_wal` or the data directory by hand; that corrupts the cluster. Then add capacity and alerts at 75% and 90%.

## 8. CPU saturation

- **Symptoms:** CPU at 100%, latency up across the board, load average far above cores.
- **Diagnose:** top statements by `total_exec_time`; `pg_stat_activity` active count; sessions with `wait_event IS NULL` and `state = 'active'` (on CPU); spinlock or `LWLock` waits.
- **Causes:** missing index causing many seq scans; N+1 flood; too many active connections thrashing; JIT on short queries; a bad plan after stats change; a runaway cron or retry storm.
- **Fix:** fix the top query first; limit concurrency with the pooler; disable JIT for OLTP; cap retries with backoff; scale up only after the top queries are fixed.
