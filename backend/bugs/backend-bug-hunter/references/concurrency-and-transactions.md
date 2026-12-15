# Concurrency, transactions and idempotency

Each entry: **Symptoms** you see, how to **Detect** it in code or data, the **Cause**, and the **Fix**.

These bugs pass every single-user test. Assume any handler can run twice at the same time, any message can arrive twice, and any step can fail halfway.

---

## Contents

1. Lost update (read-modify-write race)
2. Check-then-act (TOCTOU)
3. Double submit and duplicate requests
4. Non-idempotent consumers (queues, webhooks, cron)
5. Work outside the transaction
6. External side effects inside a transaction
7. Dual write
8. Wrong isolation level assumptions
9. Deadlocks
10. Long-running transactions and migrations
11. Shared mutable state in the process
12. Async pitfalls
13. Event-loop or thread-pool starvation
14. Distributed locks that aren't
15. Ordering assumptions

## Lost update (read-modify-write race)

- **Symptoms:** counters, balances, stock or JSON blobs end up wrong by a little; "my change disappeared"; wrong only under load.
- **Detect:** code that reads a row, changes a value in application memory, and writes it back (`x = get(); x.n += 1; save(x)`), with no lock, version check or atomic update. ORMs that save the whole object make this easy to miss.
- **Cause:** two requests read the same old value; the second write overwrites the first.
- **Fix:** do the change in the database atomically (`UPDATE ... SET n = n + 1`), or use optimistic locking (a `version` column, `UPDATE ... WHERE id = ? AND version = ?`, retry on 0 rows), or take a row lock (`SELECT ... FOR UPDATE`) inside a transaction. For documents, use the store's atomic operators or compare-and-set.

## Check-then-act (TOCTOU)

- **Symptoms:** duplicate usernames or emails, double bookings, coupons used twice, overdrafts, two "first" records.
- **Detect:** `if not exists(...): create(...)`, `if balance >= amount: debit(...)`, `if slot.free: book(slot)` without a constraint or lock between the check and the act.
- **Cause:** another request acts between your check and your act.
- **Fix:** let the database enforce it: a unique constraint or exclusion constraint, then handle the conflict error. Or a conditional write (`UPDATE ... WHERE balance >= :amount`, check rows affected). Application-level checks are fine for friendly error messages, never for correctness.

## Double submit and duplicate requests

- **Symptoms:** two orders, two charges, two emails from one click; duplicates cluster around slow responses or network blips.
- **Detect:** state-changing endpoints with no idempotency key and no natural unique key; clients or proxies that retry on timeout; mobile apps that resend on reconnect.
- **Cause:** the client never got the first response, so it sent again, and the server treated it as new.
- **Fix:** idempotency keys for create and payment-like operations: the client sends a unique key; the server stores key + request fingerprint + result in the same transaction as the effect; a repeat with the same key returns the stored result; the same key with a different body is rejected. Keep keys for at least as long as clients may retry. (This is the pattern Stripe documents publicly.)

## Non-idempotent consumers (queues, webhooks, cron)

- **Symptoms:** duplicated side effects after a deploy, a crash or a broker hiccup; double-processed webhooks.
- **Detect:** message handlers that assume exactly-once; webhook handlers without dedupe on the provider's event id; cron jobs that can overlap with their previous run.
- **Cause:** nearly every queue and webhook provider delivers at least once. Redelivery after a timeout or crash is normal.
- **Fix:** make the handler idempotent: record processed message or event ids (unique constraint) in the same transaction as the effect; make the effect itself idempotent (upsert, set-to-value instead of increment); use a lock or "skip if running" for cron.

## Work outside the transaction

- **Symptoms:** half-created records (order without items, user without profile) after an error.
- **Detect:** several writes that must succeed together, not wrapped in one transaction; transaction opened in one function and writes done through a different connection; ORM autocommit.
- **Fix:** one transaction per unit of work, on one connection. Make the transaction boundary visible in the code (one function, one `with`/`using` block).

## External side effects inside a transaction

- **Symptoms:** emails sent or payments made for data that was rolled back; long transactions that hold locks while waiting on HTTP; lock timeouts under load.
- **Detect:** HTTP calls, queue publishes, emails, file uploads between `BEGIN` and `COMMIT`.
- **Cause:** the transaction can still roll back after the side effect, and the side effect can't be rolled back. The network call also keeps locks open for its full latency.
- **Fix:** keep transactions short and local. Use the transactional outbox: write the event to an `outbox` table in the same transaction as the business change, and have a separate relay publish it after commit (and retry). Consumers must be idempotent.

## Dual write

- **Symptoms:** database and search index, cache, queue or another service disagree; the disagreement never heals.
- **Detect:** `db.save(x); queue.publish(x)` or `db.save(x); search.index(x)` with nothing reconciling a failure between the two.
- **Fix:** outbox or change-data-capture from the database as the single source of truth; periodic reconciliation for anything that must agree.

## Wrong isolation level assumptions

- **Symptoms:** invariants across rows broken under concurrency (sum of shifts over a limit, two on-call doctors both going off call).
- **Detect:** logic that reads a set of rows, decides, then writes a different row, under the default isolation (often Read Committed).
- **Cause:** write skew and phantom reads are allowed at lower isolation levels.
- **Fix:** lock the rows the decision depends on (`FOR UPDATE`), materialize the conflict into a row you can lock, use a constraint, or use Serializable isolation and retry on serialization failures.

## Deadlocks

- **Symptoms:** periodic "deadlock detected" errors; requests hang until lock timeout.
- **Detect:** two code paths that lock the same resources in different orders; bulk updates without ordering; lock escalation.
- **Fix:** always lock in a consistent order (for example, by primary key); keep transactions small; retry the whole transaction on deadlock errors with backoff; set lock timeouts.

## Long-running transactions and migrations

- **Symptoms:** table bloat, replication lag, other queries blocked, a deploy that takes the site down.
- **Detect:** batch jobs in one giant transaction; schema changes that rewrite or lock a hot table; transactions left open by an idle connection.
- **Fix:** batch in chunks with a commit per chunk; use online or concurrent index creation and expand-and-contract migrations; set idle-in-transaction timeouts.

## Shared mutable state in the process

- **Symptoms:** one user's data shows up in another user's response; works with one worker, breaks with many threads or async tasks.
- **Detect:** module-level or static variables, singletons with per-request fields, request data cached in a global, closures capturing loop variables, non-thread-safe clients shared across threads.
- **Fix:** pass request state explicitly or use the framework's request context; make shared objects immutable; use thread-safe or per-request clients.

## Async pitfalls

- **Symptoms:** errors that never appear in logs; work that "sometimes" doesn't happen; unhandled rejection crashes.
- **Detect:** promises or tasks not awaited; `forEach` with async callbacks; background work started inside a request handler that the runtime may stop when the response is sent (serverless, edge runtimes).
- **Fix:** await or explicitly track every task; use the platform's background-work API or a real queue; add a global unhandled-rejection handler that logs and alerts.

## Event-loop or thread-pool starvation

- **Symptoms:** latency rises for every endpoint at once; health checks time out; CPU is not maxed.
- **Detect:** synchronous CPU work (hashing, JSON of huge payloads, regex on user input, image work) or blocking I/O on an async event loop; a small thread pool blocked on slow calls.
- **Fix:** move CPU work to a worker pool or queue; use async clients; bound payload sizes; separate pools for slow and fast work (bulkheads).

## Distributed locks that aren't

- **Symptoms:** two workers both believe they hold the lock.
- **Detect:** locks with a TTL shorter than the work; no fencing token; lock released by a process that no longer holds it.
- **Fix:** prefer a database constraint or a single-writer design. If you need a lock, use fencing tokens checked by the resource being protected, renew while working, and make the work safe to repeat anyway.

## Ordering assumptions

- **Symptoms:** "updated" processed before "created"; old state overwrites new state.
- **Detect:** consumers that apply events in arrival order on a queue or topic that doesn't guarantee it; parallel consumers on one key.
- **Fix:** partition by entity key where ordering matters; carry a version or sequence number and ignore stale events; design handlers to be order-independent where possible.
