# Transactions and concurrency

Single-document writes in MongoDB are atomic. Most concurrency bugs come from reading a value into the application, changing it there, and writing it back, or from multi-document changes without a transaction.

## Contents

1. Lost updates and read-modify-write races
2. Duplicate inserts and `E11000`
3. Write concern and lost acknowledged writes
4. Read concern and reading your own writes
5. Multi-document transactions
6. `WriteConflict` and retries
7. Retryable writes and reads
8. Long-running operations and `maxTimeMS`
9. Hot documents and contention

## 1. Lost updates and read-modify-write races

**Symptoms.** Counters too low, stock going negative, two users both "winning" the last seat, balance mismatches.

**Cause.** `doc = find(); doc.count += 1; save(doc)` from two requests at once. Mongoose `doc.save()` writes the whole changed path set, and it doesn't detect a concurrent change unless you enable optimistic concurrency.

**Fix.**

```js
// atomic increment
db.counters.updateOne({ _id: "orders" }, { $inc: { seq: 1 } })

// conditional update: only succeed if stock is still available
const r = db.products.updateOne(
  { _id: pid, stock: { $gte: qty } },
  { $inc: { stock: -qty } }
)
if (r.modifiedCount === 0) { /* out of stock or lost the race */ }

// read the new value atomically
db.counters.findOneAndUpdate({ _id: "orders" }, { $inc: { seq: 1 } },
  { returnDocument: "after", upsert: true })
```

For whole-document edits, use optimistic concurrency: a `version` field in the filter (`{ _id, version: 7 }`) and `$inc: { version: 1 }` in the update; retry or report a conflict when nothing matched. Mongoose has `optimisticConcurrency: true`.

## 2. Duplicate inserts and `E11000`

**Symptoms.** Duplicate users, orders or payments; `E11000 duplicate key error` in logs; upserts creating two documents.

**Causes.** Uniqueness checked in code before insert; an upsert whose filter isn't backed by a unique index (two concurrent upserts both insert); retries of non-idempotent requests.

**Fix.** A unique index on the business key (use a partial index when the field is optional). Treat `E11000` as a normal outcome: catch it and return the existing record. For external requests, store an idempotency key with a unique index. Upserts on a uniquely indexed filter retry automatically on duplicate key in recent versions, but write the code to handle the error anyway.

## 3. Write concern and lost acknowledged writes

**Symptoms.** Data acknowledged to the user disappears after a failover; rollback files appear in the `rollback` directory of a former primary.

**Cause.** Writes acknowledged by the primary only (`w: 1`) and lost when the primary failed before replicating. `w: 0` doesn't even wait for the primary.

**Fix.** Use `w: "majority"` for data you can't lose. It is the default since 5.0 for most topologies, but check for an explicit `w: 1` in connection strings, ODM options or older cluster-wide defaults (`db.adminCommand({getDefaultRWConcern: 1})`). Add `wtimeout` only to bound waiting; a timeout doesn't undo the write. Journaling (`j: true`) is implied by majority on default settings.

Arbiters in a replica set can make majority writes impossible when a data-bearing member is down (primary-secondary-arbiter). Prefer three data-bearing members.

## 4. Read concern and reading your own writes

**Symptoms.** A user saves something and doesn't see it on the next page; reports show data that was later rolled back.

**Causes.** Reads go to secondaries (lag); `readConcern: "local"` can return data that is later rolled back.

**Fix.**
- Reads that must see the latest data go to the primary.
- Use **causal consistency** (a client session with `causalConsistency: true`, plus `readConcern: "majority"` and `w: "majority"`) to read your own writes even from secondaries.
- `readConcern: "majority"` returns only data that won't be rolled back; `"linearizable"` for single-document reads that must reflect all prior majority writes (slow, primary only); `"snapshot"` inside transactions.

## 5. Multi-document transactions

Use them when several documents must change together (transfer between two accounts, order plus stock). Prefer a schema where one document holds what must change together; transactions cost more than single-document writes.

Rules:
- Requires a replica set or sharded cluster (a single-node replica set works for development).
- Default maximum lifetime is 60 seconds (`transactionLifetimeLimitSeconds`); longer transactions are aborted.
- Keep them short: no network calls or user waits inside. Large transactions hold cache and create big oplog entries.
- Every operation inside must pass the `session`. A forgotten `session` argument runs outside the transaction silently, which is a common bug.
- Creating collections and indexes inside transactions is allowed since 4.4 with limits; prefer doing DDL outside.
- Use `readConcern: "snapshot"` and `writeConcern: { w: "majority" }` for the transaction.

Use the driver's callback API, which retries on transient errors:

```js
const session = client.startSession()
try {
  await session.withTransaction(async () => {
    await accounts.updateOne({ _id: from, balance: { $gte: amt } }, { $inc: { balance: -amt } }, { session })
    await accounts.updateOne({ _id: to }, { $inc: { balance: amt } }, { session })
  }, { readConcern: { level: "snapshot" }, writeConcern: { w: "majority" } })
} finally {
  await session.endSession()
}
```

Check the result of conditional updates inside the transaction and throw to abort when a precondition failed.

## 6. `WriteConflict` and retries

**Symptoms.** `WriteConflict` errors, transactions aborting under load, errors labelled `TransientTransactionError` or `UnknownTransactionCommitResult`.

**Causes.** Two transactions (or a transaction and a plain write) changing the same document; hot documents; long transactions increasing the window.

**Fix.**
- Retry the whole transaction on `TransientTransactionError`; retry only the commit on `UnknownTransactionCommitResult`. `withTransaction` does both.
- Shorten transactions and touch hot documents last.
- Reduce contention (section 9).
- Outside transactions, single-document `WriteConflict`s are retried internally by the server; frequent ones in logs still point to hot documents.

## 7. Retryable writes and reads

Drivers retry a single write or read once after a network error or failover when `retryWrites=true` and `retryReads=true` (the defaults in modern drivers). They don't retry `updateMany`/`deleteMany` writes, and they don't make your own application-level retries safe: make those idempotent. If a connection string sets `retryWrites=false` (some old tooling did), find out why.

## 8. Long-running operations and `maxTimeMS`

**Symptoms.** Requests time out in the app but the query keeps running on the server; `currentOp` shows operations running for minutes.

**Cause.** Client-side timeouts don't stop server work.

**Fix.** Set `maxTimeMS` on queries and aggregations (or the driver's `timeoutMS` in newer drivers, which covers the whole operation). Find and, with approval, kill runaway operations:

```js
db.currentOp({ active: true, secs_running: { $gt: 60 } })
// db.killOp(opid)  // ask first
```

Cluster-wide defaults for read operations can be set with `defaultMaxTimeMS` in 8.0 and later.

## 9. Hot documents and contention

**Symptoms.** One document updated by many writers (global counter, inventory of a popular item, a "stats" document), high `WriteConflict` counts, queues on writes.

**Fix.**
- Split counters into N shards (`{ _id: "views:3" }`) and sum on read.
- Batch increments in the application and flush periodically when exact real-time values aren't required.
- Move per-user or per-item state into separate documents.
- For queues, use `findOneAndUpdate` with a status filter and sort to claim work atomically (`{ status: "ready" } → { status: "taken", owner, takenAt }`), with an index on the filter and sort, and a TTL or sweeper for stuck jobs.
