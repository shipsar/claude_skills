# Locking and transactions

## Contents

1. How Postgres locks, in one screen
2. Blocked queries and lock queues
3. Idle in transaction
4. Deadlocks
5. Serialization failures and isolation levels
6. Lost updates and race conditions
7. Queue tables and hot rows
8. Advisory locks
9. Transaction rules for application code

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. How Postgres locks, in one screen

- Readers never block writers and writers never block readers on rows (MVCC). Row conflicts are writer vs writer: `UPDATE`, `DELETE`, `SELECT ... FOR UPDATE/SHARE`.
- Table-level locks come from DDL. `ALTER TABLE` mostly takes `ACCESS EXCLUSIVE`, which conflicts with **everything**, including plain `SELECT`.
- Lock requests queue in order. A DDL waiting for `ACCESS EXCLUSIVE` behind one long `SELECT` blocks every query that arrives after it. This is the most common migration outage.
- Locks are held until the transaction ends, not until the statement ends.
- Default isolation is `READ COMMITTED`: each statement sees data committed before it started.

## 2. Blocked queries and lock queues

- **Symptoms:** latency spike on everything touching one table; many sessions with `wait_event_type = 'Lock'`; `log_lock_waits` lines; connection pool exhausted because sessions wait.
- **Diagnose:** blockers query in `diagnostics-and-monitoring.md`. Lock detail:
  ```sql
  SELECT l.pid, l.locktype, l.relation::regclass, l.mode, l.granted,
         a.state, now() - a.xact_start AS xact_age, left(a.query, 80)
  FROM pg_locks l JOIN pg_stat_activity a USING (pid)
  WHERE l.relation IS NOT NULL
  ORDER BY l.relation, l.granted DESC;
  ```
- **Causes:** DDL on a hot table; a long report holding `ACCESS SHARE` while a migration waits; a transaction updating many rows that others also update; `idle in transaction` sessions holding row locks.
- **Fix:** find the root blocker. Cancel it first (`SELECT pg_cancel_backend(pid)`), terminate only if cancel fails (`pg_terminate_backend(pid)`), and ask before doing either in production. Then prevent it:
  - every migration sets `lock_timeout` (2–5 s) and retries, so it gives up instead of queuing everyone behind it;
  - set `statement_timeout` per role for the application (for example 30 s) and longer for reporting roles;
  - set `idle_in_transaction_session_timeout` (for example 60 s).

## 3. Idle in transaction

- **Symptoms:** `state = 'idle in transaction'` with large `xact_age`; locks held, dead tuples piling up, VACUUM unable to clean, replicas with `hot_standby_feedback` also affected.
- **Causes:** application opens a transaction, then makes an HTTP call, waits on a queue, or waits for user input; ORM or driver autocommit off and nobody commits (common in Python DB-API, where every statement opens a transaction until `commit()`); an exception path that skips rollback; a pooler in transaction mode with a client that never finishes the transaction.
- **Fix:** keep transactions short and contain only database work; use context managers / `try ... finally` that always commit or roll back; set `idle_in_transaction_session_timeout`; turn on autocommit for read-only work.

## 4. Deadlocks

- **Symptoms:** `ERROR: deadlock detected` (SQLSTATE `40P01`); `pg_stat_database.deadlocks` rising. Postgres resolves it by aborting one transaction after `deadlock_timeout` (1 s).
- **Diagnose:** the server log prints both processes and the statements involved. Find the two code paths and the order in which they lock rows or tables.
- **Causes:** two transactions lock the same rows in different orders (A updates row 1 then 2, B updates 2 then 1); batch updates without `ORDER BY`; FK checks taking `FOR KEY SHARE` on parent rows while another transaction updates them; triggers that update other tables.
- **Fix:** lock in a consistent order (sort ids before updating; `SELECT ... FROM t WHERE id = ANY($1) ORDER BY id FOR UPDATE`); keep transactions small; update parents before children consistently; retry the transaction on `40P01` with backoff and jitter. A rare deadlock with a retry is fine; a frequent one is a design bug.

## 5. Serialization failures and isolation levels

| Level | Prevents | Cost |
| --- | --- | --- |
| `READ COMMITTED` (default) | dirty reads | each statement sees a new snapshot; read-modify-write races possible |
| `REPEATABLE READ` | non-repeatable reads, phantoms (Postgres snapshot isolation) | `40001 could not serialize access due to concurrent update` on write conflicts; write skew still possible |
| `SERIALIZABLE` | all anomalies including write skew | more `40001` errors to retry; predicate lock memory |

- **Symptoms:** `ERROR: could not serialize access` (SQLSTATE `40001`) under `REPEATABLE READ` or `SERIALIZABLE`.
- **Fix:** these are expected. Wrap the whole transaction in a retry loop (re-run every statement, not only the last one), with a cap and backoff. Keep serializable transactions short and declare read-only ones `READ ONLY` (`SERIALIZABLE READ ONLY DEFERRABLE` for long reports avoids failures). On replicas, `canceling statement due to conflict with recovery` is a different problem; see `replication-backup-and-recovery.md`.

## 6. Lost updates and race conditions

- **Symptoms:** counters off, double bookings, overselling, two workers processing the same job, balances that don't add up.
- **Causes:** read-modify-write in application code under `READ COMMITTED`:
  ```python
  row = select("SELECT stock FROM items WHERE id = %s")
  update("UPDATE items SET stock = %s WHERE id = %s", row.stock - 1)  # race
  ```
- **Fix**, in order of preference:
  1. Do it atomically in one statement: `UPDATE items SET stock = stock - 1 WHERE id = $1 AND stock > 0 RETURNING stock;` and check the row count.
  2. Enforce the rule with a constraint: `CHECK (stock >= 0)`, a `UNIQUE` constraint, or an exclusion constraint for overlapping bookings (`EXCLUDE USING gist (room_id WITH =, during WITH &&)`).
  3. Lock the row: `SELECT ... FOR UPDATE` inside the transaction, then update.
  4. Optimistic concurrency: a `version` column, `UPDATE ... WHERE id = $1 AND version = $2`, retry when 0 rows change.
  5. `SERIALIZABLE` with retries for complex invariants.
  Use `INSERT ... ON CONFLICT DO UPDATE/NOTHING` for upserts instead of select-then-insert.

## 7. Queue tables and hot rows

- **Symptoms:** workers block each other polling a jobs table; one counter row is the bottleneck; heavy bloat on a small table.
- **Fix:** claim jobs with `SKIP LOCKED`:
  ```sql
  WITH next AS (
    SELECT id FROM jobs WHERE status = 'pending'
    ORDER BY id FOR UPDATE SKIP LOCKED LIMIT 10)
  UPDATE jobs SET status = 'running', locked_at = now()
  FROM next WHERE jobs.id = next.id RETURNING jobs.*;
  ```
  Index the pending set with a partial index; delete or archive finished jobs; make autovacuum aggressive on that table. Spread hot counters across N rows and sum them, or aggregate asynchronously.

## 8. Advisory locks

Use `pg_advisory_xact_lock(key)` for application-level mutual exclusion (one cron run at a time, one migration runner). Prefer the transaction-scoped form; session-scoped `pg_advisory_lock` leaks through connection poolers in transaction mode and stays held if you forget to unlock. Find holders in `pg_locks WHERE locktype = 'advisory'`.

## 9. Transaction rules for application code

- One business operation, one short transaction. No network calls, file I/O or sleeps inside.
- Always end the transaction on every path, including exceptions.
- Retry on `40001` and `40P01`, the whole transaction, with backoff and a cap; make the operation idempotent so a retry after an unknown commit result is safe.
- Bulk changes run in batches (1,000–10,000 rows per transaction) so they don't hold locks or bloat for minutes.
- Read-only endpoints use autocommit or `READ ONLY` transactions.
- Set per-role timeouts:
  ```sql
  ALTER ROLE app SET statement_timeout = '30s';
  ALTER ROLE app SET lock_timeout = '5s';
  ALTER ROLE app SET idle_in_transaction_session_timeout = '60s';
  ```
