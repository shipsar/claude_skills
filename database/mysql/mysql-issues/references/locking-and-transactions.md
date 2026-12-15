# Locking and transactions

## Contents

1. How InnoDB locks, in one screen
2. Lock wait timeout (1205)
3. Deadlocks (1213)
4. Gap locks and next-key locks
5. Metadata locks: DDL that freezes the table
6. Long transactions and purge lag
7. Isolation levels
8. Lost updates and race conditions
9. Queue tables and hot rows
10. Transaction rules for application code

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. How InnoDB locks, in one screen

- Plain `SELECT` is a consistent (non-locking) read from a snapshot. `SELECT ... FOR UPDATE` / `FOR SHARE`, `UPDATE` and `DELETE` take row locks on **every index record they scan**, not only the rows they change. Without a good index, an `UPDATE ... WHERE` can lock most of the table.
- Default isolation is `REPEATABLE READ`, which adds gap and next-key locks on ranges to stop phantoms. Inserts into a locked gap wait.
- Locks are held until commit or rollback.
- DDL takes a metadata lock (MDL) on the table. Any open transaction that touched the table holds a shared MDL until it ends, so DDL waits for it, and every new query queues behind the waiting DDL.
- DDL causes an implicit commit. You can't roll back an `ALTER TABLE`, and it commits whatever transaction was open.

## 2. Lock wait timeout (1205)

- **Symptoms:** `ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction` after `innodb_lock_wait_timeout` (50 s default); requests pile up.
- **Diagnose:** `sys.innodb_lock_waits` while it happens (blocking pid and query); `information_schema.innodb_trx` for the blocker's age and `trx_rows_locked`. A blocker with `trx_query IS NULL` is idle in a transaction.
- **Causes:** a long transaction holding row locks; an `UPDATE`/`DELETE` without a usable index locking many rows; batch jobs updating rows the app also updates; idle-in-transaction connections from leaked pool connections or autocommit off.
- **Fix:** end the blocker (`KILL <blocking_pid>` only after asking; killing rolls back its work, which can take as long as it ran); index the `WHERE` of locking statements; batch large updates; commit promptly. Lower `innodb_lock_wait_timeout` per session for interactive requests (for example 5–10 s) so they fail fast. Note that by default a 1205 rolls back only the statement, not the transaction (`innodb_rollback_on_timeout = OFF`): the application must roll back or retry the whole transaction itself.

## 3. Deadlocks (1213)

- **Symptoms:** `ERROR 1213 (40001): Deadlock found when trying to get lock; try restarting transaction`; `Innodb_deadlocks` rising. InnoDB picks a victim and rolls back its whole transaction.
- **Diagnose:** `SHOW ENGINE INNODB STATUS` → LATEST DETECTED DEADLOCK (turn on `innodb_print_all_deadlocks` to keep history in the error log). Read which index and lock mode each transaction held and wanted (`lock_mode X locks rec but not gap`, `locks gap before rec`, `insert intention`).
- **Common causes:**
  - two code paths update the same rows in different orders;
  - batch `UPDATE ... WHERE id IN (...)` without `ORDER BY` in concurrent workers;
  - gap locks under `REPEATABLE READ` with concurrent `INSERT`s into the same range (classic with "select for update, then insert if missing");
  - `INSERT ... ON DUPLICATE KEY UPDATE` or `REPLACE` on tables with multiple unique indexes;
  - FK checks taking shared locks on parent rows;
  - locking reads through a secondary index plus the PK in different orders.
- **Fix:** access rows in a consistent order (sort ids; `ORDER BY id` in locking statements); keep transactions short; make locking statements use a selective index; prefer one atomic `INSERT ... ON DUPLICATE KEY UPDATE` over select-then-insert; consider `READ COMMITTED` (removes most gap locks); and **always retry** the whole transaction on 1213 with backoff and jitter. Occasional deadlocks are normal under concurrency; frequent ones are a design issue.

## 4. Gap locks and next-key locks

- **Symptoms:** inserts wait on rows that "don't exist"; deadlocks involving `insert intention` locks; locking far more rows than the `WHERE` matches.
- **Causes:** under `REPEATABLE READ`, locking reads and `UPDATE`/`DELETE` lock the gaps between index records they scan. A non-unique or missing index widens the gaps; a `SELECT ... FOR UPDATE` for a missing row locks the gap where it would go, so two sessions doing "check then insert" deadlock.
- **Fix:** use a unique index and `INSERT ... ON DUPLICATE KEY UPDATE` / `INSERT IGNORE` (carefully) instead of check-then-insert; use `READ COMMITTED` for workloads with heavy concurrent inserts (requires `binlog_format = ROW`, the 8.0 default); make range-locking statements as narrow as possible.

## 5. Metadata locks: DDL that freezes the table

- **Symptoms:** a simple `ALTER TABLE` (even an instant one) hangs; processlist shows `Waiting for table metadata lock` on the `ALTER` and on every query after it; app outage on that table.
- **Diagnose:** `sys.schema_table_lock_waits` (8.0) or `performance_schema.metadata_locks`; look for an old transaction in `information_schema.innodb_trx`, often idle, that read the table.
- **Fix:** set `lock_wait_timeout` low (2–10 s) for DDL sessions so the `ALTER` gives up instead of blocking everyone, and retry; find and end the long transaction (ask first); run migrations when no long reports or backups that hold MDLs are running (`mysqldump --single-transaction` holds MDLs on each table it has read). gh-ost and pt-online-schema-change still need a brief MDL at cut-over; they retry with short timeouts.

## 6. Long transactions and purge lag

- **Symptoms:** history list length in the millions; reads getting slower; undo tablespace growing; replicas lagging on one huge transaction; slow shutdown or crash recovery.
- **Diagnose:** oldest rows in `information_schema.innodb_trx`; `trx_rseg_history_len` metric; also long-running `SELECT`s under `REPEATABLE READ` (their snapshot pins old row versions).
- **Causes:** idle transactions from the app; giant batch updates or deletes in one transaction; long analytics queries on the primary; `mysqldump` without `--single-transaction` on InnoDB (locks) or very long dumps with it (old snapshot).
- **Fix:** end or fix the long transaction; batch writes (1,000–10,000 rows per transaction); move analytics to a replica; set `MAX_EXECUTION_TIME` for read endpoints. Big deletes: use `pt-archiver` or a loop of `DELETE ... WHERE id BETWEEN ? AND ? LIMIT n` with commits.

## 7. Isolation levels

| Level | Behavior in InnoDB | Use when |
| --- | --- | --- |
| `READ UNCOMMITTED` | dirty reads | never for application data |
| `READ COMMITTED` | each statement sees latest committed data; no gap locks (except FK and duplicate checks) | high-concurrency OLTP; fewer deadlocks; needs row-based binlog |
| `REPEATABLE READ` (default) | snapshot per transaction for plain reads; gap/next-key locks for locking reads | default; reports needing a stable view |
| `SERIALIZABLE` | plain `SELECT`s become `FOR SHARE` (with autocommit off) | rarely; heavy locking |

Trap: under `REPEATABLE READ` a plain `SELECT` sees the snapshot, but `UPDATE`/`SELECT ... FOR UPDATE` see the latest committed row. Mixing the two in one transaction can act on data the transaction "can't see". Set per session when needed: `SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;`.

## 8. Lost updates and race conditions

- **Symptoms:** stock oversold, balances off, duplicate rows, two workers doing the same job.
- **Cause:** read-modify-write in the application without locking.
- **Fix**, in order:
  1. Atomic single statement: `UPDATE items SET stock = stock - 1 WHERE id = ? AND stock > 0;` then check affected rows.
  2. Constraints: unique keys for "only one"; `CHECK` constraints are enforced from 8.0.16 (ignored before, and in some MariaDB versions behave differently).
  3. `SELECT ... FOR UPDATE` on the row inside the transaction, then write.
  4. Optimistic locking with a `version` column (`UPDATE ... WHERE id = ? AND version = ?`; retry when 0 rows affected).
  5. Upserts with `INSERT ... ON DUPLICATE KEY UPDATE` instead of select-then-insert.
  Note that `affected rows` for `ON DUPLICATE KEY UPDATE` is 1 for insert, 2 for update, 0 for no change (unless `CLIENT_FOUND_ROWS`).

## 9. Queue tables and hot rows

- Claim jobs with `SELECT ... FOR UPDATE SKIP LOCKED` (8.0+), on an index over the pending rows, in a short transaction; delete or archive finished jobs.
- A single counter row updated by every request serializes everything: shard it into N rows and sum, or aggregate asynchronously.
- `AUTO_INCREMENT` contention is rare with `innodb_autoinc_lock_mode = 2` (8.0 default, requires row-based binlog).

## 10. Transaction rules for application code

- Keep transactions short; no network calls, file I/O or user waits inside.
- Commit or roll back on every path. Check the ORM and driver autocommit setting (Python DB-API drivers start a transaction implicitly; with autocommit off, a read-only request leaves a transaction open until the connection is reused).
- Retry the whole transaction on 1213 and 1205 (after a rollback), with backoff, a cap, and idempotent operations.
- Batch bulk writes by primary key range.
- Don't mix DDL into transactional code (implicit commit).
- Set `MAX_EXECUTION_TIME` (or the optimizer hint `/*+ MAX_EXECUTION_TIME(5000) */`) for user-facing reads, and a lower `innodb_lock_wait_timeout` per session for interactive writes.
