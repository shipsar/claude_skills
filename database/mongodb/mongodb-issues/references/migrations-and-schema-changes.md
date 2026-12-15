# Migrations and schema changes

There's no `ALTER TABLE`, so schema changes happen in data and code. The risk moves from locks to long backfills, mixed document shapes, replication lag and index builds.

## Contents

1. Plan: expand, migrate, contract
2. Schema versioning
3. Backfills without hurting production
4. Renames and type changes
5. Index builds on large collections
6. Validators during migrations
7. Upgrades and feature compatibility version
8. Migration review checklist

## 1. Plan: expand, migrate, contract

1. **Expand:** deploy code that reads both the old and new shape and writes the new one (or both).
2. **Migrate:** backfill existing documents in batches.
3. **Contract:** once no old-shape documents remain and all code is updated, remove the old field and the compatibility code.

Never deploy code that only understands the new shape while old documents still exist, and never remove a field that old app versions still read during a rolling deploy.

## 2. Schema versioning

Add a `schemaVersion` field. Code upgrades documents lazily on read or write (`if (doc.schemaVersion < 3) upgrade(doc)`), and a background job upgrades the rest. Query progress with `db.coll.countDocuments({ schemaVersion: { $lt: 3 } })` (index the field during the migration if the collection is large).

## 3. Backfills without hurting production

**Symptoms of a bad backfill.** Replication lag, cache full of dirty data, oplog window shrinking, app latency spikes, a single huge `updateMany` that can't be stopped cleanly.

**Do it this way.**

```js
// batch by _id range, with a pause between batches
let last = MinKey()
while (true) {
  const ids = db.users.find({ _id: { $gt: last }, schemaVersion: { $lt: 3 } }, { _id: 1 })
    .sort({ _id: 1 }).limit(1000).toArray().map(d => d._id)
  if (ids.length === 0) break
  db.users.updateMany({ _id: { $in: ids } }, [
    { $set: { fullName: { $concat: ["$first", " ", "$last"] }, schemaVersion: 3 } }
  ], { writeConcern: { w: "majority" } })
  last = ids[ids.length - 1]
  sleep(200)
}
```

- Use `w: "majority"` so the job naturally slows to replication speed.
- Watch lag, cache dirty ratio and oplog window while it runs; stop if they degrade.
- Make it idempotent and resumable (filter on the version, track the last `_id`).
- Run outside peak hours; test on a restored copy first and time it.
- Each changed document is one oplog entry: estimate oplog growth before starting.

## 4. Renames and type changes

- `$rename` on all documents is a full rewrite; do it as a batched backfill with dual reads in code.
- Changing a type (string to `Date`, string to `ObjectId`, double to `Decimal128`) needs conversion in batches (`$toDate`, `$toObjectId`, `$toDecimal` in an update pipeline) and code that handles both types until done. Check for values that fail conversion first (`$convert` with `onError`).
- Indexes on the field must be recreated or will hold mixed types during the change; queries must match both types during the transition.
- Renaming a collection (`renameCollection`) is quick but breaks code and isn't allowed for sharded collections in older versions; prefer code that reads from a configurable name.

## 5. Index builds on large collections

- Since 4.2, builds hold exclusive locks only at the start and end, but they consume CPU, I/O and cache, and on replica sets every data-bearing member builds at the same time by default (with a commit quorum).
- Check progress: `db.currentOp({ "command.createIndexes": { $exists: true } })` or the `msg` field.
- `commitQuorum` (4.4+) controls how many members must finish before the index is committed.
- For very large collections or weak members, use a **rolling build**: take one secondary out, build there as a standalone, rejoin, repeat, then step down the primary and do it last. It needs care and approval.
- Unique index builds fail if duplicates exist; find them first:

```js
db.users.aggregate([
  { $group: { _id: { $toLower: "$email" }, n: { $sum: 1 }, ids: { $push: "$_id" } } },
  { $match: { n: { $gt: 1 } } }
], { allowDiskUse: true })
```

- Dropping an index is instant but can make queries collection-scan immediately. Hide it first (`hideIndex`) and watch.
- Atlas offers rolling index builds as an option in the UI.

## 6. Validators during migrations

Add or tighten a `$jsonSchema` validator with `validationLevel: "moderate"` or `validationAction: "warn"` while old documents remain, then switch to `strict`/`error` after the backfill. A strict validator added too early breaks updates to old documents.

## 7. Upgrades and feature compatibility version

- Upgrade one major version at a time (for example 6.0 → 7.0 → 8.0), reading each release's compatibility notes.
- Upgrade secondaries first, then step down and upgrade the primary.
- Leave `featureCompatibilityVersion` at the old version until the new binaries are stable; raising FCV enables new on-disk features and makes downgrade harder. Ask before changing FCV.
- Check driver compatibility with the server version before upgrading.
- Review removed or changed behaviour (for example, Transparent Huge Pages guidance changed in 8.0; some commands and parameters were removed in 6.0 and later).

## 8. Migration review checklist

- [ ] Code reads both shapes before the backfill starts.
- [ ] Backfill is batched, resumable, idempotent and uses majority writes.
- [ ] Oplog growth estimated; window and lag monitored during the run.
- [ ] Conversions handle bad values; counts checked before and after.
- [ ] New indexes built before the code that needs them is deployed; duplicates checked for unique indexes.
- [ ] Validators start in `warn`/`moderate`.
- [ ] Old fields removed only after all code stops reading them.
- [ ] Backup or point-in-time restore available and tested before destructive steps.
