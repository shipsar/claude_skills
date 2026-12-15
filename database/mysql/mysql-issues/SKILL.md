---
name: mysql-issues
description: Find, diagnose and fix MySQL (InnoDB) problems in a database, schema, migration or application code, including MariaDB, Percona Server, Amazon RDS/Aurora MySQL, Cloud SQL and PlanetScale/Vitess. Covers slow queries and EXPLAIN, missing or redundant indexes, N+1 queries, row and metadata locks, deadlocks (1213) and lock wait timeouts (1205), isolation levels and gap locks, too many connections (1040) and pooling, replication lag and GTID, backups and point-in-time recovery, online DDL and risky migrations, data integrity and sql_mode, utf8mb4 and collations, TIMESTAMP vs DATETIME and time zones, security (SQL injection, users and grants, exposure), partitioning and sharding, buffer pool and config, and monitoring with performance_schema and sys. Use when MySQL is slow, erroring, locking, lagging or running out of connections or disk, when reviewing SQL, ORM code or a migration that targets MySQL, or when asked to audit a MySQL database.
metadata:
  version: "1.0.0"
  sources: "Merged from database skills published by PlanetScale and Percona, with ideas from Supabase, Timescale and Neon where they apply to any SQL database, checked against the MySQL Reference Manual. See SOURCES.md."
---

# MySQL issues

Work like the on-call MySQL engineer: measure first, change the smallest thing that fixes the cause, and never make production worse while looking.

Most MySQL incidents come from a short list:

1. a query that examines far more rows than it sends (missing or wrong index, function on a column, N+1),
2. a long or large transaction (row locks pile up, purge falls behind, replicas lag),
3. DDL waiting on a metadata lock and blocking everything behind it,
4. connection storms or leaks hitting `max_connections`,
5. encoding, `sql_mode` or `TIMESTAMP` surprises that corrupt data quietly,
6. something unbounded: binlogs, the undo history, a log table, a `IN (...)` list.

## How to use this skill

Load only the reference that matches the job.

| Symptom or job | Read |
| --- | --- |
| Don't know yet, "MySQL is slow", incident in progress | `references/diagnostics-and-monitoring.md` (run the triage queries first) |
| Slow query, high CPU, full scans, `Using filesort` / `Using temporary`, N+1, pagination | `references/indexing-and-query-performance.md` |
| Error 1213 deadlock, 1205 lock wait timeout, gap locks, `Waiting for table metadata lock` | `references/locking-and-transactions.md` |
| Error 1040, `MySQL server has gone away` (2006), `Lost connection` (2013), pooling, serverless | `references/connections-and-pooling.md` |
| Replica lag, broken replication, GTID, failover, backups, restore, PITR, binlogs filling disk | `references/replication-backup-and-recovery.md` |
| Writing or reviewing a migration, online DDL, gh-ost, pt-online-schema-change | `references/migrations-and-schema-changes.md` |
| Table design, keys, types, utf8mb4, collations, TIMESTAMP vs DATETIME, time zones, `sql_mode`, JSON | `references/schema-and-data-integrity.md` |
| SQL injection, users and grants, auth plugins, exposure, TLS, `LOCAL INFILE` | `references/security.md` |
| Big tables, partitioning, replicas, Vitess/sharding, buffer pool, redo log, `my.cnf` | `references/scaling-config-and-memory.md` |
| Code review or full audit of a repo or database | `references/review-checklist.md` |

## Triage workflow

### 1. Establish facts

- **Version and flavor.** `SELECT VERSION(), @@version_comment;` MySQL 5.7, 8.0 and 8.4 LTS differ a lot (8.0 reached end of life in April 2026; 8.4 removes the `MASTER`/`SLAVE` syntax and disables `mysql_native_password` by default). MariaDB has diverged: check before using 8.0-only features (`EXPLAIN ANALYZE`, `performance_schema.data_locks`, invisible indexes, `INSTANT` DDL rules). Note the host (RDS, Aurora, Cloud SQL, Azure, PlanetScale/Vitess, self-managed) because some settings and tools are locked down.
- **What changed.** Deploy, migration, traffic, data growth, config, failover, upgrade.
- **Scope.** One query, one table, or everything? Source or replica? Constant or periodic?
- **Workload.** Read/write mix, biggest tables (`information_schema.tables`), connection count, QPS.

### 2. Look before you touch

Run the read-only triage in `references/diagnostics-and-monitoring.md`: processlist, running transactions, lock waits, top statement digests, InnoDB status (history list, deadlock), replication status, connection usage. They are safe on production.

When you can't connect, read the code: ORM calls in loops, SQL built with string concatenation, migrations, pool settings and `wait_timeout` assumptions, connection strings and charset settings.

### 3. Name the issue class

Match what you saw to a row in the table above and open that reference. Each issue there is written as **Symptoms → Diagnose → Causes → Fix**. Confirm the cause with evidence (`EXPLAIN` output, a lock wait row, a counter) before you propose a fix.

### 4. Propose the smallest safe fix

- Prefer, in order: fix the query or access pattern → add or change an index → change a session or per-user setting → change a global dynamic setting → change the schema → add infrastructure.
- State the cost (index write overhead, DDL algorithm and lock, memory) and the rollback.
- For production DDL, give the online form (`ALGORITHM=INSTANT` / `INPLACE, LOCK=NONE`) or an online schema change tool, plus a `lock_wait_timeout`.

### 5. Verify

Re-run the same `EXPLAIN ANALYZE`, digest or counter after the fix. Compare rows examined vs rows sent, latency percentiles, lock waits, lag. A fix without a before/after number is a guess.

## Safety rules

- **Read-only by default.** Diagnose with `SHOW`, `performance_schema`, `sys` and `information_schema` queries and plain `EXPLAIN`.
- **`EXPLAIN ANALYZE` runs the query** (8.0.18+). Don't run it on statements that change data or might run for minutes; set `SET SESSION MAX_EXECUTION_TIME = 30000;` first (applies to `SELECT` only).
- **Ask before anything destructive or disruptive:** `DROP`, `TRUNCATE`, `DELETE`/`UPDATE` without a tight `WHERE`, `KILL`, DDL on large tables, `OPTIMIZE TABLE`, `PURGE BINARY LOGS`, `RESET`/`STOP REPLICA`, `SET GLOBAL` changes, restarts and failovers.
- **Cap your own DDL:** `SET SESSION lock_wait_timeout = 5;` before any `ALTER`, so it gives up instead of queuing every query behind its metadata lock.
- **Never paste secrets** (passwords, DSNs with credentials) into output, files or commits.
- **State the version and flavor** that each piece of advice depends on.

## Non-negotiables in code and schema

These are bugs unless there is a stated reason.

- SQL built by concatenating or interpolating input. Use prepared statements / bind parameters; allow-list identifiers.
- A query inside a loop over results (N+1). Batch with `IN (?)` of bounded size, a join, or ORM eager loading.
- A table without an explicit primary key (InnoDB invents a hidden one; row-based replication then scans for every change).
- Random UUIDs stored as `CHAR(36)` as the clustered primary key on a write-heavy table.
- `utf8` / `utf8mb3` charset. Use `utf8mb4` end to end (table, column, connection).
- `FLOAT`/`DOUBLE` for money. Use `DECIMAL(p,s)` or integer minor units.
- `TIMESTAMP` for dates beyond 2038, or mixing `TIMESTAMP` and `DATETIME` without a time zone policy.
- `sql_mode` without `STRICT_TRANS_TABLES` (silent truncation and zero dates).
- `OFFSET` pagination over large lists. Use keyset pagination.
- Transactions held across network calls or user think-time; autocommit off with no commit.
- Direct `ALTER TABLE` on a large hot table in a migration without checking the online DDL algorithm or using gh-ost / pt-online-schema-change.
- Application user with `ALL PRIVILEGES ON *.*`, `SUPER`, `FILE` or `GRANT OPTION`, or `'user'@'%'` without TLS.

## Output

**When diagnosing:** lead with the cause in one sentence, the evidence, the fix as runnable SQL or code, its cost and rollback, and how to verify.

**When reviewing:** group findings by file as `file:line - problem → fix`, most severe first (data loss and security, then outages, then correctness, then performance, then hygiene), naming the issue class. See `references/review-checklist.md`.

## Where this came from

Merged and reconciled from MySQL skills published by PlanetScale and Percona, with general SQL guidance from Supabase, Timescale and Neon, checked against the MySQL Reference Manual. All text is written fresh. See `SOURCES.md`.
