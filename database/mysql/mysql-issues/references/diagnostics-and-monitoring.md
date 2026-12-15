# Diagnostics and monitoring

Read-only queries to run first in any incident. Most need `PROCESS` and `SELECT` on `performance_schema` and `sys` (8.0 has both on by default; on 5.7 `sys` may need installing). Timer columns in `performance_schema` are in picoseconds; `sys` views format them for you.

## Contents

1. Session setup
2. The five-minute triage
3. Top statements
4. InnoDB status
5. Table and index health
6. Server counters worth watching
7. Logging
8. What to alert on
9. Tools

## 1. Session setup

```sql
SET SESSION MAX_EXECUTION_TIME = 30000;   -- 30 s cap on your own SELECTs
SET SESSION lock_wait_timeout = 5;        -- don't queue behind metadata locks
SELECT VERSION(), @@version_comment, @@hostname, NOW(), @@global.time_zone;
SELECT @@max_connections, @@innodb_buffer_pool_size / 1024 / 1024 / 1024 AS bp_gb,
       @@transaction_isolation, @@sql_mode;
```

## 2. The five-minute triage

**What is running?**

```sql
SELECT id, user, host, db, command, time, state, LEFT(info, 120) AS query
FROM information_schema.processlist
WHERE command <> 'Sleep' ORDER BY time DESC;
-- 8.0: richer view with lock and memory info
SELECT thd_id, conn_id, user, db, command, state, time, current_statement,
       lock_latency, rows_examined, trx_state, trx_latency
FROM sys.processlist WHERE command <> 'Sleep' ORDER BY time DESC;
```

States to notice: `Waiting for table metadata lock` (DDL queue, see `locking-and-transactions.md`), `Sending data`/`executing` for a long time (big scan), `Creating sort index`, `Copying to tmp table` (temporary tables on disk), `Locked`, `statistics` (optimizer), `Waiting for commit lock`.

**Open transactions, oldest first** (they hold locks and block purge):

```sql
SELECT trx_id, trx_state, trx_started, TIMESTAMPDIFF(SECOND, trx_started, NOW()) AS age_s,
       trx_mysql_thread_id AS conn_id, trx_rows_locked, trx_rows_modified,
       LEFT(trx_query, 100) AS query
FROM information_schema.innodb_trx ORDER BY trx_started;
```

A transaction with `trx_query IS NULL` and large age is idle inside a transaction (the app opened it and walked away).

**Row lock waits** (8.0):

```sql
SELECT wait_age, locked_table, locked_index, locked_type,
       waiting_pid, LEFT(waiting_query, 80) AS waiting_query,
       blocking_pid, LEFT(blocking_query, 80) AS blocking_query,
       sql_kill_blocking_connection
FROM sys.innodb_lock_waits;
```

**Metadata lock waits** (8.0):

```sql
SELECT object_schema, object_name, waiting_pid, waiting_query,
       blocking_pid, sql_kill_blocking_connection
FROM sys.schema_table_lock_waits;
```

**Connection usage:**

```sql
SHOW GLOBAL STATUS WHERE Variable_name IN
  ('Threads_connected', 'Threads_running', 'Max_used_connections',
   'Aborted_connects', 'Aborted_clients', 'Connection_errors_max_connections');
SELECT user, SUBSTRING_INDEX(host, ':', 1) AS client, command, COUNT(*)
FROM information_schema.processlist GROUP BY 1, 2, 3 ORDER BY 4 DESC;
```

`Threads_running` near or above CPU cores means the server is saturated, no matter how many are connected.

**Replication** (on a replica; 8.0.22+ names, older uses `SHOW SLAVE STATUS`):

```sql
SHOW REPLICA STATUS\G
-- read: Replica_IO_Running, Replica_SQL_Running, Seconds_Behind_Source,
--       Last_IO_Error, Last_SQL_Error, Retrieved_Gtid_Set, Executed_Gtid_Set
SELECT * FROM performance_schema.replication_applier_status_by_worker\G
```

**Disk:** biggest tables and free space inside them.

```sql
SELECT table_schema, table_name, engine, table_rows,
       ROUND((data_length + index_length) / 1024 / 1024 / 1024, 2) AS total_gb,
       ROUND(data_free / 1024 / 1024 / 1024, 2) AS free_gb
FROM information_schema.tables
WHERE table_schema NOT IN ('mysql', 'sys', 'performance_schema', 'information_schema')
ORDER BY data_length + index_length DESC LIMIT 20;
SHOW BINARY LOGS;   -- sum File_size; binlogs often fill disks
```

`table_rows` and sizes are estimates; `ANALYZE TABLE` refreshes them.

## 3. Top statements

Rank by total latency across all executions:

```sql
SELECT LEFT(digest_text, 120) AS query, count_star AS calls,
       ROUND(sum_timer_wait / 1e12, 1)                AS total_s,
       ROUND(avg_timer_wait / 1e9, 2)                 AS avg_ms,
       ROUND(sum_rows_examined / NULLIF(count_star, 0)) AS rows_examined_per_call,
       ROUND(sum_rows_sent / NULLIF(count_star, 0))     AS rows_sent_per_call,
       sum_no_index_used, sum_created_tmp_disk_tables, sum_sort_merge_passes
FROM performance_schema.events_statements_summary_by_digest
ORDER BY sum_timer_wait DESC LIMIT 20;
```

Signals:

- `rows_examined_per_call` ≫ `rows_sent_per_call`: index doesn't match the predicate.
- `sum_no_index_used > 0`: full scans.
- `sum_created_tmp_disk_tables > 0`: temporary tables spilled to disk (sorts, `GROUP BY`, `DISTINCT`, `UNION`).
- huge `calls` with one row each: N+1 from the application.

Shortcut views: `sys.statement_analysis`, `sys.statements_with_full_table_scans`, `sys.statements_with_temp_tables`, `sys.statements_with_sorting`, `sys.statements_with_errors_or_warnings`. Reset to measure a fix: `TRUNCATE performance_schema.events_statements_summary_by_digest;` (ask first on shared systems).

## 4. InnoDB status

```sql
SHOW ENGINE INNODB STATUS\G
```

Read these sections:

- **LATEST DETECTED DEADLOCK:** the two transactions, their statements and the locks. Only the last one is kept; set `innodb_print_all_deadlocks = ON` to log all of them.
- **TRANSACTIONS → History list length:** undo records not yet purged. Thousands is normal; millions means a long transaction or snapshot is blocking purge, and every read gets slower.
- **BUFFER POOL AND MEMORY:** hit rate and free pages.
- **LOG:** checkpoint age vs redo capacity; if it's near full, writes stall.
- **SEMAPHORES:** long waits indicate internal contention.

History length as a number: `SELECT count FROM information_schema.innodb_metrics WHERE name = 'trx_rseg_history_len';`

## 5. Table and index health

```sql
-- indexes never used since restart (check every replica too; needs uptime covering a full business cycle)
SELECT * FROM sys.schema_unused_indexes;
-- redundant or duplicate indexes
SELECT table_schema, table_name, redundant_index_name, dominant_index_name, sql_drop_index
FROM sys.schema_redundant_indexes;
-- tables without a primary key
SELECT t.table_schema, t.table_name
FROM information_schema.tables t
LEFT JOIN information_schema.table_constraints c
  ON c.table_schema = t.table_schema AND c.table_name = t.table_name
 AND c.constraint_type = 'PRIMARY KEY'
WHERE t.table_type = 'BASE TABLE' AND c.constraint_name IS NULL
  AND t.table_schema NOT IN ('mysql', 'sys', 'performance_schema', 'information_schema');
-- tables still on MyISAM or another non-transactional engine
SELECT table_schema, table_name, engine FROM information_schema.tables
WHERE engine <> 'InnoDB' AND table_schema NOT IN ('mysql', 'sys', 'performance_schema', 'information_schema');
-- per-table I/O and latency
SELECT * FROM sys.schema_table_statistics ORDER BY total_latency DESC LIMIT 20;
```

## 6. Server counters worth watching

```sql
SHOW GLOBAL STATUS WHERE Variable_name IN (
 'Questions', 'Slow_queries', 'Select_full_join', 'Select_scan', 'Sort_merge_passes',
 'Created_tmp_disk_tables', 'Created_tmp_tables', 'Innodb_row_lock_waits',
 'Innodb_row_lock_time_avg', 'Innodb_deadlocks', 'Innodb_buffer_pool_reads',
 'Innodb_buffer_pool_read_requests', 'Innodb_buffer_pool_wait_free',
 'Innodb_log_waits', 'Threads_created', 'Uptime');
```

Read them as rates (sample twice, divide by seconds). `Innodb_buffer_pool_reads / Innodb_buffer_pool_read_requests` is the miss ratio; `Innodb_log_waits > 0` means the redo log buffer is too small; rising `Threads_created` means `thread_cache_size` is too low or connection churn is high; `Select_full_join > 0` means joins without usable indexes.

## 7. Logging

```sql
SET GLOBAL slow_query_log = ON;
SET GLOBAL long_query_time = 0.5;               -- seconds; lower during an investigation
SET GLOBAL log_slow_extra = ON;                 -- 8.0.14+: rows examined, temp tables, etc.
SET GLOBAL log_queries_not_using_indexes = OFF; -- noisy; turn on briefly if useful
SET GLOBAL innodb_print_all_deadlocks = ON;
```

These are `SET GLOBAL` changes: ask first in production, and persist them in the config (or `SET PERSIST` on 8.0) if they should survive restarts. Summarize the slow log with `pt-query-digest` (Percona Toolkit) or `mysqldumpslow`.

## 8. What to alert on

| Signal | Warn | Page |
| --- | --- | --- |
| Threads_connected / max_connections | 70% | 90% |
| Threads_running vs CPU cores | 2× | 4× |
| Oldest transaction age | 5 min | 30 min |
| History list length | 100 k | 1 M |
| Replica lag (`Seconds_Behind_Source` or heartbeat) | 30 s | 5 min |
| Replication threads stopped | — | any |
| Disk free (data + binlogs) | 25% | 10% |
| Deadlocks / min | sustained | — |
| p95 query latency vs baseline | 2× | 5× |

`Seconds_Behind_Source` can read 0 while the IO thread is behind or stopped; use a heartbeat table (`pt-heartbeat`) for accurate lag.

## 9. Tools

- Built in: `performance_schema`, `sys`, `EXPLAIN ANALYZE`, `SHOW ENGINE INNODB STATUS`, MySQL Shell (`util.checkForServerUpgrade()`, dump/load utilities).
- Percona Toolkit: `pt-query-digest`, `pt-heartbeat`, `pt-table-checksum`, `pt-online-schema-change`, `pt-archiver`, `pt-duplicate-key-checker`, `pt-stalk`, `pt-kill`, `pt-mysql-summary`.
- Dashboards: PMM (Percona Monitoring and Management), `mysqld_exporter` for Prometheus, RDS Performance Insights, Cloud SQL Query Insights, PlanetScale Insights.
