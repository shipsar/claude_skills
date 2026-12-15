# Review checklist

Use this to review code, schemas, migrations or a live MongoDB deployment. Report findings as `file:line - problem → fix` (or `db.collection - problem → fix` for a live database), grouped by file, most severe first, with the issue class named.

## Contents

1. Severity order
2. Code and ODM review
3. Schema review
4. Migration review
5. Live deployment audit
6. Grep checks
7. Output format

## 1. Severity order

1. **Data loss or exposure:** operator injection, `$where` with input, database reachable without auth, over-privileged app user, `w: 0`/`w: 1` on critical data, no tested backups.
2. **Outage risk:** client per request, pool sizes that exceed limits, unbounded arrays near 16 MB, unbatched backfills, short oplog window, hot shard.
3. **Correctness:** read-modify-write races, uniqueness only in code, missing `session` inside transactions, stale secondary reads, mixed types, dates as strings, money as doubles.
4. **Performance:** collection scans, wrong compound order, in-memory sorts, N+1 and heavy `populate()`, `skip()` pagination, missing projections, unanchored regex.
5. **Hygiene:** unused or duplicate indexes, no validators, no `appName`, inconsistent naming.

## 2. Code and ODM review

- [ ] Input reaching filters and updates is validated for type; `$` keys rejected; Mongoose `sanitizeFilter` on.
- [ ] No `$where`, `$function`, `$accumulator`.
- [ ] Updates use operators (`$set`, `$inc`) on allow-listed fields, not whole-document saves from input.
- [ ] Counters and stock use atomic or conditional updates; optimistic concurrency for document edits.
- [ ] Unique business keys backed by unique indexes; `E11000` handled.
- [ ] No queries in loops; `populate()` limited and selected; `.lean()` for read-only lists.
- [ ] Range pagination instead of deep `skip()`.
- [ ] Projections on hot queries; `maxTimeMS` or `timeoutMS` set.
- [ ] Transactions use `withTransaction`, pass `session` to every call, stay short.
- [ ] One `MongoClient` per process; serverless clients created outside the handler with a small pool.
- [ ] Write concern majority for important data; read preference deliberate.
- [ ] IDs cast to `ObjectId`; dates stored as `Date` in UTC; money as `Decimal128` or integer cents.
- [ ] Cursors closed; sessions ended.
- [ ] No connection strings or credentials in code, logs or client bundles.

## 3. Schema review

- [ ] Access patterns listed; embedding and references match them.
- [ ] Every array has a bound; growing lists live in their own collection or buckets.
- [ ] Largest documents well under 16 MB; cold large fields split out.
- [ ] `$jsonSchema` validators on important collections.
- [ ] Indexes match real queries (ESR order) and nothing obviously redundant.
- [ ] TTL indexes on expiring data (sessions, tokens, logs) on `Date` fields.
- [ ] Case-insensitive fields normalized or collation-indexed.
- [ ] For sharded collections: shard key with high cardinality, low frequency, not monotonic, used by main queries.

## 4. Migration review

See `migrations-and-schema-changes.md` section 8. The short version: dual-read code first, batched and resumable backfills with majority writes, lag and oplog watched, validators in warn mode first, old fields removed last, restore available.

## 5. Live deployment audit

Run read-only, in this order:

1. Version, topology, FCV, members and their health (`rs.status()`, `sh.status()`).
2. Connections current vs available, grouped by app (`connections-and-pooling.md`).
3. WiredTiger cache used and dirty %, eviction by app threads (`scaling-config-and-memory.md`).
4. Replication lag and oplog window (`replication-backup-and-recovery.md`).
5. Slow operations from logs or profiler: top shapes by count and time, `COLLSCAN` and `SORT` stages (`diagnostics-and-monitoring.md`).
6. Index usage via `$indexStats` on every member; index sizes vs RAM.
7. Document sizes and array lengths on the biggest collections; type drift on key fields.
8. Security: auth on, bindIp, users and roles, TLS, access list (`security.md`).
9. Backups: last successful backup and last restore test.
10. OS and config: THP per version, ulimits, filesystem, cache size in containers.

## 6. Grep checks

Run from the repository root. Each hit is a lead to read, not automatically a bug.

```bash
# operator injection: request data straight into queries or updates
rg -n "(find|findOne|updateOne|updateMany|deleteOne|deleteMany|countDocuments|aggregate)\(\s*(req|ctx\.request|request)\.(body|query|params)" .
rg -n "\\\$set:\s*(req|ctx\.request|request)\.body" .
# server-side JavaScript
rg -n "\\\$where|\\\$function|\\\$accumulator|mapReduce\(" .
# client created per request or inside handlers
rg -n "new MongoClient\(|mongoose\.connect\(|MongoClient\.connect\(" .
# deep skip pagination
rg -n "\.skip\(" .
# weak write concern or disabled retries
rg -n "w:\s*0|w:\s*1\b|retryWrites=false|retryWrites:\s*false" .
# TLS verification disabled
rg -n "tlsAllowInvalidCertificates|tlsInsecure|sslValidate:\s*false" .
# unanchored or case-insensitive regex from input
rg -n "\\\$regex|new RegExp\((req|ctx|request)" .
# connection strings with inline credentials
rg -n "mongodb(\+srv)?://[^/\s:@]+:[^@\s]+@" .
```

## 7. Output format

For each finding:

```
path/to/file.js:42 - [Security: operator injection] req.body.password passed into findOne; {"$ne":null} bypasses login.
  Fix: validate password is a string, look up by email only, compare the bcrypt hash in code.
```

End with a short summary: counts by severity, the top three fixes to do first, and what you couldn't check (for example, no access to the live deployment).
