# Schema and data modelling

MongoDB is flexible, not schemaless. The schema lives in how documents are shaped, and a shape that fights the access pattern causes most slow queries, cache pressure and document-size errors. Design for the reads and writes the application actually does.

## Contents

1. Guiding rules
2. Embed or reference
3. Unbounded arrays and the 16 MB limit
4. Bloated documents and the working set
5. Too many collections, too many indexes
6. Data integrity and validation
7. Types: numbers, money, IDs
8. Dates and time zones
9. Strings, encoding and collation
10. Patterns that fix common problems
11. Anti-pattern table

## 1. Guiding rules

- **Data accessed together is stored together.** If two pieces are always read together, embedding them saves a round trip and a join.
- **List the access patterns first.** For each screen or API: which fields, which filter, which sort, how often, and how often each part is written. The model follows from that list, not from an entity diagram.
- **Bound everything that grows.** Every array and every embedded list needs a known upper size.
- **Duplicate on purpose.** Copying a few fields (a name, a price at time of order) to avoid a lookup is normal. Write down who updates the copies and how stale they may be.
- **Measure documents.** Average and maximum size matter for cache use and network.

## 2. Embed or reference

| Situation | Choice |
| --- | --- |
| One-to-one or one-to-few, read together (address in user, line items in order) | Embed |
| Child has no meaning without the parent and is bounded | Embed |
| One-to-many where "many" is large or unbounded (comments, events, logs) | Reference from the child (`postId` on each comment) |
| Many-to-many (students and courses) | Arrays of IDs on one or both sides if bounded, otherwise a link collection |
| Child is updated often and independently by many writers | Reference (avoids write contention on one hot document) |
| Child is read on its own, paged, or searched | Reference |
| Snapshot needed (price or address at the time of the order) | Embed a copy, even if the master lives elsewhere |

**Symptoms of the wrong choice:** every read does a `$lookup` or a second query (should embed); documents keep growing and updates get slower (should reference); one document is updated by hundreds of writers (should split).

## 3. Unbounded arrays and the 16 MB limit

**Symptoms.** `BSONObjectTooLarge`, `object to insert exceeds 16777216 bytes`, updates slowing down as a document grows, large `$push` writes, big oplog entries, high replication lag after updates to a few documents.

**Diagnose.**

```js
// largest documents in a collection (sample, run on a secondary for big collections)
db.posts.aggregate([
  { $sample: { size: 10000 } },
  { $project: { size: { $bsonSize: "$$ROOT" }, n: { $size: { $ifNull: ["$comments", []] } } } },
  { $sort: { size: -1 } }, { $limit: 10 }
])
db.posts.stats().avgObjSize
```

**Causes.** Comments, followers, events, audit logs or chat messages pushed into one parent document; multikey indexes on those arrays multiply index size.

**Fix.**
- Move the growing list to its own collection with a reference and an index on `(parentId, createdAt)`.
- If the parent needs a preview, keep a **subset** (the last 10 comments) embedded with `$push` + `$slice`, and the full list elsewhere.
- For time series, use the **bucket pattern** (one document per hour or per N events) or a time series collection.
- `$push` with `$each` and `$slice: -N` keeps arrays bounded at write time.

## 4. Bloated documents and the working set

**Symptoms.** Cache constantly near full, high disk reads, queries fast in dev but slow in production, large network transfer.

**Diagnose.** Average document size vs fields actually used by the hot queries; `wiredTiger.cache` metrics (see `scaling-config-and-memory.md`); projections in the code.

**Causes.** Rarely used large fields (blobs, HTML, history) stored in hot documents; no projections.

**Fix.** Split rarely used large fields into a second collection (the **subset pattern** in reverse); store files in object storage or GridFS and keep a reference; always project the fields the screen needs.

## 5. Too many collections, too many indexes

**Symptoms.** Slow startup, slow `listCollections`, high memory use per collection, file handle exhaustion, slow writes.

**Causes.** A collection per tenant, per day or per user; dozens of indexes per collection "just in case".

**Fix.** Put tenants in one collection with a `tenantId` field leading every index (or a database per tenant only for a small number of large tenants). Use TTL indexes or time series collections instead of a collection per day. Remove unused indexes after checking `$indexStats` on every member (see `indexing-and-query-performance.md`). Each WiredTiger collection and index is a file; tens of thousands of them strain the server.

## 6. Data integrity and validation

**Symptoms.** Fields with mixed types, missing required fields, typos in field names (`emial`), queries silently returning nothing for some documents.

**Diagnose.**

```js
// type drift on one field
db.users.aggregate([{ $group: { _id: { $type: "$age" }, n: { $sum: 1 } } }])
// documents missing a required field
db.users.countDocuments({ email: { $exists: false } })
// current validator
db.getCollectionInfos({ name: "users" })[0].options.validator
```

**Fix.**
- Add a `$jsonSchema` validator. On an existing collection with dirty data, start with `validationAction: "warn"` (logs violations) or `validationLevel: "moderate"` (applies only to documents that already pass), clean up, then switch to `error` and `strict`.

```js
db.runCommand({
  collMod: "users",
  validator: { $jsonSchema: {
    bsonType: "object",
    required: ["email", "createdAt"],
    properties: {
      email: { bsonType: "string" },
      createdAt: { bsonType: "date" },
      age: { bsonType: "int", minimum: 0 }
    }
  }},
  validationLevel: "moderate",
  validationAction: "warn"
})
```

- Enforce uniqueness with a unique index, not code (`check then insert` races). Partial unique indexes handle "unique when present".
- Mongoose `strict` mode drops unknown fields; `strictQuery` drops unknown filter fields. Know which version's default you are on.
- Referential integrity is the application's job: no foreign keys. When deleting a parent, delete or orphan-mark children in the same transaction or with a job, and add a periodic orphan check.

## 7. Types: numbers, money, IDs

- **Money:** never `double` or JavaScript numbers. Use `Decimal128` or integers in minor units (cents). Aggregations on doubles drift.
- **Integers:** the shell and JavaScript drivers store plain numbers as `double`. Use `NumberInt`/`NumberLong` (or the driver's `Int32`/`Long`) when exact integer semantics or range matter. Counters past 2^53 lose precision in JavaScript.
- **Type bracketing:** a query on `{ age: { $gt: 30 } }` matches only numbers; strings like `"40"` are skipped silently. Mixed types make results look random. Fix the drift and add validation.
- **IDs:** `ObjectId` embeds a timestamp and is roughly increasing; that is fine for `_id` but makes a poor shard key on its own (see `scaling-config-and-memory.md`). If an ID arrives as a string from an API, cast it to `ObjectId` before querying, or the query matches nothing. Store IDs in one type everywhere.
- **UUIDs:** store as BSON Binary subtype 4, not 36-character strings, when size matters; set the driver's `uuidRepresentation` explicitly so all languages agree.

## 8. Dates and time zones

- BSON `Date` is milliseconds since the epoch in **UTC**. Store dates as `Date`, never as strings (string sorting and range queries break across formats and zones).
- Keep the user's time zone as a separate field when "local day" matters (bookings, reports).
- Aggregate by local day with the `timezone` option of `$dateTrunc`, `$dateToString` or `$dateToParts`, using IANA names (`"Asia/Kolkata"`), not fixed offsets that break with daylight saving.
- Date-only values (birthdays): store a fixed convention (UTC midnight) or a `YYYY-MM-DD` string used only for display and equality, and document it.
- TTL indexes need a `Date` field; on strings they never expire anything.

## 9. Strings, encoding and collation

- All strings are UTF-8. Invalid UTF-8 from a client fails validation or breaks other drivers; fix it at the edge.
- Case-insensitive lookups (`email`): store a normalized lowercase copy and index it, or create the index **and** run the query with the same collation (`{ locale: "en", strength: 2 }`). A collation index is used only when the query states the same collation.
- `$regex` with `i` or without a `^` anchor can't use an index efficiently; see `indexing-and-query-performance.md`.
- Unicode normalization: two visually equal strings can differ in bytes; normalize (NFC) usernames and emails before storing.

## 10. Patterns that fix common problems

| Pattern | Fixes |
| --- | --- |
| **Subset** | Huge documents: keep the hot part (last N reviews) embedded, the rest in another collection |
| **Extended reference** | Repeated `$lookup` for a few fields: copy those fields into the referencing document |
| **Bucket** | Many tiny documents per time series or per parent: group by time window or count |
| **Outlier** | A few documents with huge arrays: overflow documents for the outliers only, flagged with `hasOverflow` |
| **Computed** | Expensive aggregations on every read: maintain totals on write or on a schedule |
| **Schema versioning** | Mixed document shapes during a migration: a `schemaVersion` field the code branches on |
| **Polymorphic** | Similar entities with some different fields in one collection, with a `type` field and validation per type |
| **Archive** | Old data slowing hot queries: move cold documents to an archive collection or online archive |
| **Approximation** | Hot counters with heavy write contention: increment in batches or sample |

## 11. Anti-pattern table

| Anti-pattern | Symptom | Fix |
| --- | --- | --- |
| Unbounded array | Growing docs, 16 MB error, slow updates | Separate collection, bucket, or `$slice` |
| Relational normalization copied 1:1 | `$lookup` on every read | Embed or extended reference |
| One giant document for everything | Write contention, huge transfer | Split by access pattern |
| Collection per tenant/day/user | File and memory overhead | One collection + leading `tenantId`/TTL |
| Index on every field | Slow writes, cache pressure | Index for real queries; drop unused |
| Case-insensitive search via `$regex /i` | Collection scans | Normalized field or collation index |
| Dates as strings | Wrong ranges and sorts | BSON `Date` in UTC |
| Money as double | Rounding errors | `Decimal128` or integer cents |
| No validation | Type drift, missing fields | `$jsonSchema` validator |
