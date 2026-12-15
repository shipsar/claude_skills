# Indexing and query performance

A query is healthy when it examines about as many keys and documents as it returns, uses an index for both filter and sort, and returns only the fields it needs.

## Contents

1. Reading explain output
2. Collection scans and missing indexes
3. Compound index order: the ESR rule
4. Index exists but isn't used
5. In-memory sorts and `Sort exceeded memory limit`
6. Regex, case-insensitive and text search
7. N+1, `populate()` and `$lookup`
8. Pagination
9. Aggregation pipelines
10. Write-heavy collections and index cost
11. Finding unused and duplicate indexes
12. Index types and options

## 1. Reading explain output

```js
db.orders.find({ status: "paid", customerId: 42 }).sort({ createdAt: -1 }).limit(20)
  .maxTimeMS(10000).explain("executionStats")
```

Look at:

| Field | Healthy | Problem |
| --- | --- | --- |
| `winningPlan` stages | `IXSCAN` → `FETCH` (or just `IXSCAN` for covered) | `COLLSCAN`; `SORT` stage (in-memory sort) |
| `totalKeysExamined` / `nReturned` | close to 1 | 100× or more |
| `totalDocsExamined` / `nReturned` | close to 1; 0 when covered | many documents fetched then filtered |
| `executionTimeMillis` | small | large, or close to `maxTimeMS` |
| `rejectedPlans` | few | many similar indexes competing |
| `SHARDING_FILTER`, `SHARD_MERGE` | targeted to one shard | every shard queried (scatter-gather) |

`explain("queryPlanner")` doesn't run the query; `executionStats` does. `allPlansExecution` also shows how rejected plans did during the trial.

The plan cache can keep a poor plan for a query shape. `db.coll.getPlanCache().list()` shows entries; `getPlanCache().clear()` drops them (safe, but the next queries re-plan).

## 2. Collection scans and missing indexes

**Symptoms.** Slow log lines with `planSummary: COLLSCAN`, high `docsExamined`, CPU and disk reads up, Atlas Performance Advisor suggestions.

**Diagnose.** Slow log or profiler (`diagnostics-and-monitoring.md`), then explain the query shape.

**Fix.** Create an index that matches the filter and sort. On a busy production collection, build it during a quiet period; index builds since 4.2 hold an exclusive lock only briefly at start and end, but they use CPU, I/O and cache. Large builds on replica sets can be done one member at a time (rolling build, see `migrations-and-schema-changes.md`).

```js
db.orders.createIndex({ customerId: 1, status: 1, createdAt: -1 })
```

Also check: does the query need `notablescan`-level strictness in tests? Setting `notablescan: true` on a test server makes unindexed queries fail, which catches them before production.

## 3. Compound index order: the ESR rule

Order compound index fields as **Equality, Sort, Range**:

1. fields matched with equality (`status: "paid"`, `customerId: 42`),
2. then the sort fields in the sort's order and direction (or exactly reversed),
3. then range fields (`$gt`, `$lt`, `$in` with many values, `$ne`, regex).

A range field placed before the sort field forces an in-memory sort. `$in` with a few values behaves like equality for filtering but can still need a merge sort.

An index `{a:1, b:1, c:1}` also serves queries on `a` and on `a, b` (prefixes), but not on `b` or `c` alone. Don't create `{a:1}` if `{a:1, b:1}` exists.

## 4. Index exists but isn't used

| Cause | Check | Fix |
| --- | --- | --- |
| Field order doesn't match (filter on a non-prefix) | explain shows `COLLSCAN` or another index | Reorder or add an index following ESR |
| Type mismatch (`"42"` vs `42`, string vs `ObjectId`) | `$type` of the field vs the query value | Cast in code; fix data |
| Different collation from the index | query has no `collation` | Run the query with the index's collation |
| `$ne`, `$nin`, `$not`, `$exists: false` | wide scans | Rework the query; partial indexes; store a positive flag |
| Unanchored or case-insensitive `$regex` | scans the whole index | See section 6 |
| `$or` with a branch that has no index | `COLLSCAN` for the whole query | Index every branch |
| `$expr` or computed values | can't use most indexes | Store the computed value |
| Partial index filter doesn't cover the query | explain ignores it | Query must include the partial filter condition |
| Sparse index with a sort | sparse index skipped to avoid missing documents | Use a partial index or add `hint` knowingly |
| Plan cache chose another index | `rejectedPlans` | Clear plan cache; remove the competing index; `hint()` as a last resort |

## 5. In-memory sorts and `Sort exceeded memory limit`

**Symptoms.** `SORT` stage in explain; error `Sort exceeded memory limit of 104857600 bytes` (100 MB) on older versions; high memory and spilling to disk.

**Fix.** An index whose order matches the sort (ESR). Since 6.0, `allowDiskUseByDefault` is on, so large sorts spill to disk instead of failing; that avoids the error but stays slow. Adding `limit` reduces a sort to a top-k, which is cheaper. For aggregations, put `$match` and `$sort` first so they can use indexes.

## 6. Regex, case-insensitive and text search

- `^prefix` without `i` can use an index range. Unanchored `/term/` or `/term/i` scans every key.
- Case-insensitive equality: a lowercase copy field, or a collation index (`strength: 2`) with the same collation on the query.
- Full-text search: a `text` index works for simple cases (one per collection, limited ranking). For real search (fuzzy, autocomplete, relevance), use Atlas Search or an external search engine.
- Never build a regex from user input without escaping it; a crafted pattern can run for a long time (ReDoS) and match more than intended.

## 7. N+1, `populate()` and `$lookup`

**Symptoms.** Many small identical queries per request in the logs or APM; request time grows with list size.

**Causes.** Looping over results and querying each child; Mongoose `populate()` on large lists or nested several levels; GraphQL resolvers fetching per item.

**Fix.**
- Batch: collect IDs and run one `find({ _id: { $in: ids } })`, then join in memory. DataLoader does this for GraphQL.
- Embed or copy the fields you always need (extended reference) so no join is needed.
- `$lookup` is fine when the foreign field is indexed and the joined side is small; a `$lookup` on an unindexed field scans the foreign collection for every input document. A `$lookup` in a hot path that returns many documents is a schema smell.
- In Mongoose, use `.lean()` for read-only lists (plain objects, much less overhead) and project fields in `populate({ path, select })`.

## 8. Pagination

`skip(n)` still walks the first `n` keys or documents, so page 1,000 is slow and pages shift when data changes.

Use range (keyset) pagination on an indexed, unique sort key:

```js
// first page
db.posts.find({ forumId }).sort({ createdAt: -1, _id: -1 }).limit(20)
// next page: pass the last item's createdAt and _id
db.posts.find({
  forumId,
  $or: [
    { createdAt: { $lt: lastCreatedAt } },
    { createdAt: lastCreatedAt, _id: { $lt: lastId } }
  ]
}).sort({ createdAt: -1, _id: -1 }).limit(20)
```

Index: `{ forumId: 1, createdAt: -1, _id: -1 }`. Avoid exact total counts on huge collections (`countDocuments` scans); use `estimatedDocumentCount()` for the whole collection or show "more than N".

## 9. Aggregation pipelines

- Put `$match` (and `$sort` + `$limit`) at the start so the pipeline can use indexes; stages after `$group`, `$unwind` or `$project` changes can't.
- `$unwind` on big arrays multiplies documents; filter before unwinding.
- Each stage has a 100 MB memory limit; `allowDiskUse` (default on since 6.0) lets stages spill, at a cost.
- `$facet`, `$group` over a whole collection, and `$lookup` per document are expensive on large inputs. Precompute (computed pattern, `$merge` into a summary collection on a schedule) for dashboards.
- Run heavy analytics on a secondary or analytics node with `readPreference` and tags, not the primary.
- Use `explain()` on aggregations too: `db.coll.explain("executionStats").aggregate([...])`.

## 10. Write-heavy collections and index cost

Every index is updated on every insert and on updates to its fields. Symptoms of too many indexes: slow inserts, high cache use, high `wiredTiger` eviction. Multikey indexes on arrays add one key per element. Remove unused indexes, combine overlapping ones, and avoid indexing fields that change on every write.

Hot documents (a global counter, a single "stats" document) serialize writes; spread them (sharded counters, approximation pattern) or batch updates.

## 11. Finding unused and duplicate indexes

```js
db.orders.aggregate([{ $indexStats: {} }]).forEach(i =>
  print(i.name, i.accesses.ops, i.accesses.since))
```

Counts reset on restart and are per member: check every replica set member (and shard) and cover a full business cycle before dropping. Hide an index first to test the effect safely, then drop it:

```js
db.orders.hideIndex("status_1")   // planner ignores it; still maintained
// watch for a week, then
db.orders.dropIndex("status_1")    // or unhideIndex to roll back
```

Duplicates: an index that is a prefix of another (`{a:1}` vs `{a:1,b:1}`) is usually redundant, unless it's unique, partial, has a different collation, or is needed for a shard key.

## 12. Index types and options

| Type or option | Use for |
| --- | --- |
| Single field / compound | Most queries; follow ESR |
| Multikey | Arrays (automatic); only one array field per compound index |
| Unique | Business rules (email, slug); with `partialFilterExpression` for "unique when present" |
| Partial | Index only matching documents (`{ status: "active" }`); smaller and faster |
| Sparse | Older alternative to partial; prefer partial |
| TTL | Expire documents on a `Date` field (`expireAfterSeconds`); deletion runs about every 60 seconds and is not instant |
| Hashed | Even distribution for shard keys; no range queries |
| Wildcard | Unknown or user-defined field names; not a replacement for planned indexes |
| Text | Basic text search; one per collection |
| 2dsphere | Geospatial queries |
| Clustered collection | Collections queried mainly by `_id` range (time-ordered IDs) |
| Collation | Case- or accent-insensitive matching; the query must use the same collation |
| Hidden | Test the effect of dropping an index |
