---
name: mongodb-issues
description: Find, diagnose and fix MongoDB problems in a deployment, data model or application code, including Atlas, self-managed replica sets and sharded clusters, Percona Server for MongoDB, and drivers or ODMs such as Mongoose, PyMongo and Spring Data. Covers schema and data modelling (embed vs reference, unbounded arrays, 16 MB limit), validation and data integrity, types, dates and time zones, slow queries and explain plans (COLLSCAN, in-memory sorts, ESR index order), N+1 and $lookup, pagination, write conflicts, transactions, read and write concerns, connection pools and serverless, replication lag, oplog window and read preference, backups and point-in-time restore, schema migrations and index builds, security (NoSQL operator injection, auth, RBAC, exposure, TLS), sharding and shard keys, WiredTiger cache and memory, and monitoring. Use when MongoDB is slow, erroring, lagging or running out of connections, memory or disk, when reviewing code or schemas that use MongoDB, or when asked to audit a MongoDB database.
metadata:
  version: "1.0.0"
  sources: "Merged from MongoDB's official agent skills (schema design, query optimizer, connection) and Percona's MongoDB skills, checked against the MongoDB manual. See SOURCES.md."
---

# MongoDB issues

Work like the on-call engineer who also designed the schema: measure first, fix the cause with the smallest change, and never make production worse while looking.

Most MongoDB incidents come from a short list:

1. a schema that fights the access pattern (unbounded arrays, documents near 16 MB, data that's always read together split across collections, or one giant "everything" document),
2. a query that examines far more documents or keys than it returns (`COLLSCAN`, wrong compound order, in-memory sort),
3. too many connections (a client per request, serverless without reuse, oversized pools),
4. WiredTiger cache pressure (working set bigger than RAM, dirty cache, too many indexes),
5. replication trouble (lag, short oplog window, reads from stale secondaries),
6. a bad shard key (hot shard, scatter-gather queries, jumbo chunks),
7. trusting input: operator injection (`{"$ne": null}`), or a database exposed without auth.

## How to use this skill

Load only the reference that matches the job.

| Symptom or job | Read |
| --- | --- |
| Don't know yet, "Mongo is slow", incident in progress | `references/diagnostics-and-monitoring.md` (run the triage commands first) |
| Designing or reviewing a data model, embed vs reference, 16 MB, validation, types, dates, Decimal128 | `references/schema-and-data-modeling.md` |
| Slow query, `COLLSCAN`, explain output, index choice, N+1 or `$lookup`, pagination, aggregation, `Sort exceeded memory limit` | `references/indexing-and-query-performance.md` |
| `WriteConflict`, transactions, retries, write and read concerns, lost updates, duplicate key races | `references/transactions-and-concurrency.md` |
| Pool exhaustion, `MongoServerSelectionError`, timeouts, serverless, too many connections | `references/connections-and-pooling.md` |
| Secondary lag, oplog window, read preference, elections, backups, restore, PITR | `references/replication-backup-and-recovery.md` |
| Changing the schema of existing data, backfills, index builds on big collections | `references/migrations-and-schema-changes.md` |
| Operator injection, `$where`, auth, users and roles, exposure, TLS, encryption | `references/security.md` |
| Sharding and shard keys, WiredTiger cache, memory, disk, OS settings | `references/scaling-config-and-memory.md` |
| Code review or full audit of a repo or deployment | `references/review-checklist.md` |

## Triage workflow

### 1. Establish facts

- **Version and topology.** `db.version()`, `db.hello()` (or `rs.status()`, `sh.status()`), storage engine. Standalone, replica set or sharded cluster? Atlas tier (M0/flex shared tiers hide most diagnostics and cap connections; M10+ has the Performance Advisor and Query Profiler) or self-managed? Feature compatibility version: `db.adminCommand({getParameter: 1, featureCompatibilityVersion: 1})`.
- **What changed.** Deploy, new query, index change, data growth, traffic, failover, upgrade, balancer activity.
- **Scope.** One query, one collection, one shard, or everything? Primary or secondaries?
- **Workload.** Read/write mix (`db.serverStatus().opcounters`), collection sizes, document sizes, connection counts.

### 2. Look before you touch

Run the read-only triage in `references/diagnostics-and-monitoring.md`: current operations, connection counts, cache usage, replication status and oplog window, slow operations from the logs or profiler, index usage. On Atlas, the Performance Advisor, Query Profiler and Real-Time panel show the same things; with the MongoDB MCP server use its `explain`, `collection-indexes` and Atlas performance tools.

When you can't connect, read the code: queries built from request bodies, `find()` in loops, `populate()` chains, `skip()` pagination, client creation, pool options, the schema (Mongoose models, validators, JSON Schema).

### 3. Name the issue class

Match what you saw to a row in the table above and open that reference. Each issue there is written as **Symptoms → Diagnose → Causes → Fix**. Confirm the cause with evidence (an explain plan, a `currentOp` entry, a server status counter) before proposing a fix. Many query problems are schema problems: if the fix keeps needing more `$lookup`s or bigger indexes, check the model.

### 4. Propose the smallest safe fix

- Prefer, in order: fix the query or access pattern → add or change an index → change client settings → change server settings → change the schema → add infrastructure (shards, bigger tier).
- Before recommending a schema change, understand the read and write patterns; "data that is accessed together should be stored together" is the guiding rule, but write frequency and growth matter as much.
- State the cost (index write and memory cost, migration effort, cache impact) and the rollback.

### 5. Verify

Re-run `explain("executionStats")` or the counter after the fix: keys and documents examined vs returned, execution time, cache dirty ratio, lag, connection count. A fix without a before/after number is a guess.

## Safety rules

- **Read-only by default.** Diagnose with `explain`, `currentOp`, `serverStatus`, `$indexStats`, `$collStats`, logs and the profiler at level 1 with a sensible `slowms`.
- **`explain("executionStats")` runs the query.** Add `maxTimeMS` on big collections; never explain an update or delete with `executionStats` on production data unless you accept the write (explain of write operations doesn't apply changes, but treat any write path with care and test on a copy).
- **Profiler level 2 logs every operation** and adds overhead; use level 1 with a threshold, and turn it back off.
- **Ask before anything destructive or disruptive:** `drop`, `deleteMany`/`updateMany` without a tight filter, `killOp`, `dropIndex`, `compact`, `rs.stepDown()`, `rs.reconfig()`, `replSetResizeOplog`, balancer or chunk operations, `reshardCollection`, restarts, FCV changes.
- **Never paste secrets** (connection strings with passwords, keyfiles, KMS keys) into output, files or commits.
- **State the version** the advice depends on; behavior differs across 5.0, 6.0, 7.0 and 8.0 (for example, Transparent Huge Pages guidance reversed in 8.0).

## Non-negotiables in code and schema

These are bugs unless there is a stated reason.

- Request data passed straight into a query filter or update (`find(req.body)`, `{ email: req.body.email }` where `email` can be an object). Validate and cast types; reject keys starting with `$`.
- `$where`, `$function` or `$accumulator` with user input (server-side JavaScript).
- Arrays that grow without bound inside a document (comments, events, followers, logs).
- A query in a loop over results (N+1), or `populate()` nested several levels on lists.
- `skip()` for deep pagination. Use range queries on an indexed sort key.
- Money in JavaScript numbers or doubles. Use `Decimal128` or integer minor units.
- Dates stored as strings, or local times without a zone policy. Store BSON `Date` in UTC.
- A new `MongoClient` per request or per serverless invocation.
- `w: 0` or `w: 1` for data you can't lose; reads from secondaries for data that must be fresh.
- Unique rules enforced only in application code ("check then insert"). Use a unique index.
- `mongod` reachable from the internet, or running without `security.authorization` enabled.
- Application user with `root`, `dbOwner` on `admin`, or `clusterAdmin`.

## Output

**When diagnosing:** lead with the cause in one sentence, the evidence (explain stage, counter, log line), the fix as runnable shell or driver code, its cost and rollback, and how to verify.

**When reviewing:** group findings by file as `file:line - problem → fix`, most severe first (data loss and security, then outages, then correctness, then performance, then hygiene), naming the issue class. See `references/review-checklist.md`.

## Where this came from

Merged and reconciled from MongoDB's official agent skills (schema design, query optimizer, connection) and Percona's MongoDB skills (Percona Server for MongoDB, Percona Backup for MongoDB), checked against the MongoDB manual. All text is written fresh. See `SOURCES.md`.
