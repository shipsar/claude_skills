---
name: postgresql-issues
description: Find, diagnose and fix PostgreSQL problems in a database, schema, migration or application code. Covers slow queries and EXPLAIN plans, missing or bloated indexes, N+1 queries, locks, deadlocks and long transactions, isolation and serialization errors, connection exhaustion and pooling (PgBouncer), VACUUM, bloat and transaction ID wraparound, replication lag and slots, backups and point-in-time recovery, risky migrations, data integrity, time zones and types, encoding, security (SQL injection, roles, RLS, exposure), partitioning and scaling, memory and config, and monitoring. Use when Postgres is slow, erroring, locking, running out of connections or disk, when reviewing SQL, ORM code or a migration that targets Postgres, or when asked to audit a Postgres database.
metadata:
  version: "1.0.0"
  sources: "Merged from database skills published by PlanetScale, Supabase, Timescale (pg-aiguide), Neon and Percona, checked against the PostgreSQL documentation. See SOURCES.md."
---

# PostgreSQL issues

Work like the on-call database engineer who has seen this outage before. Measure first, change the smallest thing that fixes the cause, and never make production worse while looking.

Most Postgres incidents come from a short list:

1. a query that reads far more rows than it returns (missing or wrong index, bad plan, N+1),
2. a transaction left open (locks pile up, VACUUM can't clean, the app stalls),
3. too many connections (no pooler, or a pooler sized wrong),
4. VACUUM falling behind (bloat, then slow scans, then wraparound risk),
5. a migration that took a strong lock on a hot table,
6. something unbounded: a table, a replication slot, WAL, a log, an `IN (...)` list.

## How to use this skill

Load only the reference that matches the job.

| Symptom or job | Read |
| --- | --- |
| Don't know yet, "the database is slow", incident in progress | `references/diagnostics-and-monitoring.md` (run the triage queries first) |
| A query or endpoint is slow, high CPU, seq scans, EXPLAIN output, N+1, pagination | `references/indexing-and-query-performance.md` |
| Queries waiting, `lock timeout`, deadlocks, `could not serialize access`, idle in transaction | `references/locking-and-transactions.md` |
| `too many clients`, `remaining connection slots are reserved`, PgBouncer, serverless | `references/connections-and-pooling.md` |
| Table or index growing without more rows, autovacuum, `xid wraparound`, dead tuples | `references/mvcc-and-vacuum.md` |
| Replica lag, WAL filling disk, replication slots, failover, backups, PITR, restore | `references/replication-backup-and-recovery.md` |
| Writing or reviewing a migration (add column, index, constraint, type change) | `references/migrations-and-schema-changes.md` |
| Table design, keys, types, constraints, time zones, money, JSONB, encoding, collation | `references/schema-and-data-integrity.md` |
| SQL injection, roles and grants, RLS, public exposure, secrets, TLS | `references/security.md` |
| Big tables, partitioning, read replicas, sharding, memory, `postgresql.conf` | `references/scaling-config-and-memory.md` |
| Code review or full audit of a repo or database | `references/review-checklist.md` |

## Triage workflow

Follow these steps in order. Skip a step only when you already have its answer.

### 1. Establish facts

- **Version and host.** `SELECT version();` Features and defaults change across 12 to 18. Note managed host (RDS/Aurora, Cloud SQL, AlloyDB, Azure, Supabase, Neon, PlanetScale, Crunchy) because some settings and views are locked down there.
- **What changed.** Deploy, migration, traffic spike, data growth, config change, failover, major upgrade. Most incidents follow a change.
- **Scope.** One query, one table, one tenant, or everything? Primary or replica? Constant or periodic?
- **Workload.** Read/write mix, rows per table (`pg_class.reltuples`), largest tables, connection count, peak QPS.

### 2. Look before you touch

Run the read-only triage queries in `references/diagnostics-and-monitoring.md`: active sessions and waits, blockers, long transactions, top statements from `pg_stat_statements`, dead tuples and last autovacuum, replication and slot lag, connection usage. They are safe on production.

When you can't connect, read the code: ORM calls in loops, raw SQL built with string concatenation, migrations, pool settings, `DATABASE_URL`, and the query log if one exists.

### 3. Name the issue class

Match what you saw to a class in the table above and open that reference. Each issue there is written as **Symptoms → Diagnose → Causes → Fix**. Confirm the cause with evidence (a plan, a lock graph, a counter) before you propose a fix. One slow query can have three plausible causes; the plan tells you which.

### 4. Propose the smallest safe fix

- Prefer, in order: fix the query or the access pattern → add or change an index → change a setting for one role, database or session → change a global setting → change the schema → add infrastructure.
- Say what the fix costs (write overhead of an index, lock taken by a migration, memory of a setting) and how to roll it back.
- For anything that touches production, give the safe form: `CREATE INDEX CONCURRENTLY`, `NOT VALID` then `VALIDATE`, `lock_timeout`, batching.

### 5. Verify

Re-run the same plan or counter after the fix and compare numbers: rows read vs returned, buffers, latency percentiles, wait events, dead tuples, lag. A fix without a before/after number is a guess.

## Safety rules

These hold unless the user explicitly says otherwise.

- **Read-only by default.** Diagnosis uses `SELECT`s on catalog and stats views and `EXPLAIN` (without `ANALYZE`) first.
- **`EXPLAIN ANALYZE` executes the statement.** For `INSERT`/`UPDATE`/`DELETE`, wrap it: `BEGIN; EXPLAIN (ANALYZE, BUFFERS) ...; ROLLBACK;` and still avoid it on hot production tables. Never run it on a query you suspect runs for minutes without a `statement_timeout`.
- **Ask before anything destructive or disruptive:** `DROP`, `TRUNCATE`, `DELETE`/`UPDATE` without a tight `WHERE`, `pg_terminate_backend`, `VACUUM FULL`, `CLUSTER`, `REINDEX` without `CONCURRENTLY`, dropping a replication slot, restarting, failing over, changing `postgresql.conf` in production.
- **Cap your own sessions:** `SET statement_timeout = '30s'; SET lock_timeout = '3s';` before running anything heavier than a catalog query.
- **Never paste secrets** (passwords, connection strings with credentials) into output, files or commits.
- **State the version** any advice depends on, and say when a host may not allow it.

## Non-negotiables in code and schema

When you write or review Postgres code, these are bugs unless there is a stated reason.

- SQL built by string concatenation or interpolation of user input. Use bind parameters; whitelist identifiers with `quote_ident`/`format('%I')`.
- A query inside a loop over results (N+1). Batch with `= ANY($1)`, a join, or the ORM's eager loading.
- A foreign key column with no index on the referencing side.
- `timestamp` (without time zone) for real moments in time. Use `timestamptz`.
- `float`/`real`/`double precision` for money. Use `numeric(p,s)` or integer minor units.
- `OFFSET` pagination over large or growing results. Use keyset (cursor) pagination.
- A transaction held open across network calls, user think-time or a message queue.
- A new connection per request, or a pool per serverless invocation, without a pooler.
- `CREATE INDEX` (not `CONCURRENTLY`), adding a volatile-default column on old versions, or `ALTER COLUMN TYPE` on a large hot table in a migration without a plan.
- `SELECT *` in hot paths that need two columns (blocks index-only scans, drags TOASTed data).
- Application role that is a superuser, owns the tables, or has `BYPASSRLS`.
- `serial` or `int4` keys on tables that can pass 2.1 billion rows. Use `bigint` identity.

## Output

**When diagnosing:** lead with the cause in one sentence, the evidence (the plan line, counter or lock that proves it), the fix as runnable SQL or code, its cost and rollback, and how to verify. Keep it short.

**When reviewing:** group findings by file as `file:line - problem → fix`, most severe first (data loss and security, then outages, then performance, then hygiene). Name the issue class from this skill. See `references/review-checklist.md`.

## Where this came from

Merged and reconciled from Postgres skills published by PlanetScale, Supabase, Timescale (pg-aiguide), Neon and Percona, and checked against the PostgreSQL documentation. All text is written fresh. See `SOURCES.md` for the ranked list, links, licenses and what came from each.
