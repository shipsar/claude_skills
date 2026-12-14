# Diagnostics and monitoring

Run these first in any incident. Every query here is read-only and safe on a busy primary. Most need `pg_monitor` (or superuser) to see other sessions' query text.

## Contents

1. Session setup
2. The five-minute triage
3. Top queries with pg_stat_statements
4. Table and index health
5. Database-wide counters
6. Logging that pays for itself
7. What to alert on
8. Tools

## 1. Session setup

```sql
SET statement_timeout = '30s';
SET lock_timeout = '3s';
SET application_name = 'triage';
SELECT version(), current_setting('server_version_num'), now();
SHOW max_connections; SHOW shared_buffers; SHOW work_mem;
```

## 2. The five-minute triage

**What is running and what is it waiting on?**

```sql
SELECT pid, usename, application_name, client_addr, state,
       wait_event_type, wait_event,
       now() - xact_start  AS xact_age,
       now() - query_start AS query_age,
       left(query, 120)    AS query
FROM pg_stat_activity
WHERE backend_type = 'client backend' AND state <> 'idle'
ORDER BY xact_start NULLS LAST;
```

Read `wait_event_type`: `Lock` means blocked by another session (go to blockers below). `IO` means reading from disk (cache too small or a scan too big). `LWLock` on buffer or WAL names means contention inside the server. `Client` / `ClientRead` means Postgres is waiting on the application. NULL with `state = 'active'` means it is on CPU.

**Who blocks whom?**

```sql
SELECT a.pid AS blocked_pid, left(a.query, 80) AS blocked_query,
       b.pid AS blocking_pid, b.state AS blocking_state,
       now() - b.xact_start AS blocking_xact_age, left(b.query, 80) AS blocking_query
FROM pg_stat_activity a
JOIN LATERAL unnest(pg_blocking_pids(a.pid)) AS bp(pid) ON true
JOIN pg_stat_activity b ON b.pid = bp.pid;
```

The root blocker is the `blocking_pid` that is not itself blocked. Very often it is `idle in transaction`.

**Long and idle-in-transaction sessions** (they hold locks and stop VACUUM):

```sql
SELECT pid, usename, state, now() - xact_start AS xact_age, left(query, 100)
FROM pg_stat_activity
WHERE xact_start < now() - interval '5 minutes'
ORDER BY xact_start;
```

**Connection usage:**

```sql
SELECT count(*) FILTER (WHERE state = 'active')              AS active,
       count(*) FILTER (WHERE state = 'idle')                AS idle,
       count(*) FILTER (WHERE state LIKE 'idle in transaction%') AS idle_in_tx,
       count(*) AS total,
       current_setting('max_connections')::int               AS max
FROM pg_stat_activity WHERE backend_type = 'client backend';
```

**Oldest transaction ID age** (wraparound risk; see `mvcc-and-vacuum.md`):

```sql
SELECT datname, age(datfrozenxid) AS xid_age,
       round(100.0 * age(datfrozenxid) / 2147483647, 1) AS pct_to_wraparound
FROM pg_database ORDER BY 2 DESC;
```

**Replication and slots** (on the primary):

```sql
SELECT application_name, state, sync_state, write_lag, flush_lag, replay_lag,
       pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn)) AS replay_bytes_behind
FROM pg_stat_replication;

SELECT slot_name, slot_type, active, wal_status,
       pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn)) AS retained_wal
FROM pg_replication_slots ORDER BY restart_lsn;
```

An inactive slot with growing `retained_wal` will fill the disk.

**Disk:** largest relations.

```sql
SELECT relname, relkind,
       pg_size_pretty(pg_total_relation_size(c.oid)) AS total,
       pg_size_pretty(pg_relation_size(c.oid))       AS heap
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')
ORDER BY pg_total_relation_size(c.oid) DESC LIMIT 20;
```

## 3. Top queries with pg_stat_statements

Enable once (needs a restart for `shared_preload_libraries`; managed hosts usually have it on):

```sql
-- postgresql.conf: shared_preload_libraries = 'pg_stat_statements'
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
```

Rank by **total** time, not mean. A 2 ms query run 5 million times costs more than a 4 s report run twice.

```sql
SELECT queryid, calls,
       round(total_exec_time::numeric / 1000, 1)       AS total_s,
       round(mean_exec_time::numeric, 2)                AS mean_ms,
       rows / NULLIF(calls, 0)                          AS rows_per_call,
       round(100.0 * shared_blks_hit / NULLIF(shared_blks_hit + shared_blks_read, 0), 1) AS hit_pct,
       temp_blks_written,
       left(query, 120) AS query
FROM pg_stat_statements
ORDER BY total_exec_time DESC LIMIT 20;
```

On 12 and older the columns are `total_time` / `mean_time`. Signals to read:

- very high `calls` with tiny `rows_per_call`: likely N+1 from the application;
- low `hit_pct`: reading from disk; working set bigger than cache or a scan that shouldn't happen;
- `temp_blks_written > 0`: sorts or hashes spilling; raise `work_mem` for that query or fix the plan;
- high mean and low calls: a report or a missing index on a rare path.

Reset after a fix to measure cleanly: `SELECT pg_stat_statements_reset();` (ask first on shared systems).

## 4. Table and index health

**Sequential scans on big tables** (candidates for an index):

```sql
SELECT relname, seq_scan, seq_tup_read, idx_scan, n_live_tup,
       seq_tup_read / NULLIF(seq_scan, 0) AS avg_rows_per_seq_scan
FROM pg_stat_user_tables
WHERE n_live_tup > 100000
ORDER BY seq_tup_read DESC LIMIT 20;
```

**Dead tuples and vacuum recency:**

```sql
SELECT relname, n_live_tup, n_dead_tup,
       round(100.0 * n_dead_tup / NULLIF(n_live_tup + n_dead_tup, 0), 1) AS dead_pct,
       last_autovacuum, last_autoanalyze, autovacuum_count
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC LIMIT 20;
```

**Unused indexes** (check on every replica too, and only after stats have run a full business cycle):

```sql
SELECT s.relname, s.indexrelname, s.idx_scan,
       pg_size_pretty(pg_relation_size(s.indexrelid)) AS size
FROM pg_stat_user_indexes s
JOIN pg_index i ON i.indexrelid = s.indexrelid
WHERE s.idx_scan = 0 AND NOT i.indisunique AND NOT i.indisprimary
ORDER BY pg_relation_size(s.indexrelid) DESC;
```

**Invalid indexes** (left behind by a failed `CREATE INDEX CONCURRENTLY`):

```sql
SELECT indexrelid::regclass FROM pg_index WHERE NOT indisvalid;
```

**Cache hit ratio per table:**

```sql
SELECT relname,
       round(100.0 * heap_blks_hit / NULLIF(heap_blks_hit + heap_blks_read, 0), 1) AS heap_hit_pct
FROM pg_statio_user_tables ORDER BY heap_blks_read DESC LIMIT 20;
```

A busy OLTP database usually sits above 99%. Treat it as a hint, not a goal.

## 5. Database-wide counters

```sql
SELECT datname, numbackends, xact_commit, xact_rollback, deadlocks,
       conflicts, temp_files, pg_size_pretty(temp_bytes) AS temp_bytes,
       blks_read, blks_hit
FROM pg_stat_database WHERE datname = current_database();
```

Rising `xact_rollback` with no code change: errors in the application. Rising `deadlocks`: see `locking-and-transactions.md`. `conflicts` on a replica: queries cancelled by recovery.

Checkpoints: on 17+ read `pg_stat_checkpointer` (`num_timed`, `num_requested`); on older versions `pg_stat_bgwriter` (`checkpoints_timed`, `checkpoints_req`). Many requested checkpoints means `max_wal_size` is too small for the write rate. On 16+ `pg_stat_io` breaks I/O down by backend type and context.

## 6. Logging that pays for itself

Turn these on before you need them:

```
log_min_duration_statement = 500ms     # or 250ms; every query slower than this
log_lock_waits = on                    # waits longer than deadlock_timeout
log_temp_files = 0                     # every temp file spill
log_autovacuum_min_duration = 10s      # slow autovacuum runs
log_checkpoints = on
log_connections = on                   # optional; noisy without a pooler
log_line_prefix = '%m [%p] %q%u@%d app=%a '
```

`auto_explain` (`shared_preload_libraries = 'auto_explain'`, `auto_explain.log_min_duration = '1s'`, `auto_explain.log_analyze = on` with care) logs the real plan of slow queries, which catches plans that differ from what you see in a test session. `log_analyze` adds timing overhead to every statement; sample with `auto_explain.sample_rate` on busy systems.

## 7. What to alert on

| Signal | Warn | Page |
| --- | --- | --- |
| Connections used / max | 70% | 90% |
| Oldest transaction age | 10 min | 1 h |
| `age(datfrozenxid)` | 500 M | 1.2 B |
| Replication replay lag | 30 s | 5 min |
| WAL retained by any slot | 10% of disk | 25% of disk |
| Disk free | 25% | 10% |
| p95 query latency vs baseline | 2× | 5× |
| Deadlocks / min | any sustained | — |
| Autovacuum not run on a hot table | 1 day | — |

Tune the numbers to the system; the list of signals matters more than the thresholds.

## 8. Tools

- Built in: `pg_stat_statements`, `auto_explain`, `pg_stat_activity`, `pg_locks`, `pg_stat_io` (16+), `pg_buffercache`, `pgstattuple` (exact bloat, reads the table).
- Log analysis: pgBadger.
- Dashboards: PMM (Percona), pganalyze, Datadog/New Relic integrations, `postgres_exporter` for Prometheus, the host's own insights (RDS Performance Insights, Cloud SQL Query Insights, PlanetScale Insights, Supabase reports, Neon monitoring).
- Plan reading: `EXPLAIN (ANALYZE, BUFFERS, SETTINGS, WAL)` and a visualizer such as explain.dalibo.com (don't paste sensitive literals into public sites).
