# Replication, backup and recovery

A replica set keeps copies in sync through the oplog. Trouble shows up as lag, members falling off the oplog, stale reads, unexpected elections, and backups that can't be restored.

## Contents

1. Replica set basics to check
2. Replication lag
3. Oplog window too short
4. Stale reads from secondaries
5. Elections and failover
6. Rollbacks
7. Backups
8. Restore and point-in-time recovery
9. Disaster recovery checks

## 1. Replica set basics to check

```js
rs.status().members.map(m => ({ name: m.name, state: m.stateStr, health: m.health,
  optime: m.optimeDate, lag_s: m.optimeDate ? (rs.status().members.find(x => x.stateStr === "PRIMARY").optimeDate - m.optimeDate) / 1000 : null }))
rs.conf().members.map(m => ({ host: m.host, priority: m.priority, votes: m.votes, hidden: m.hidden, arbiterOnly: m.arbiterOnly }))
rs.printReplicationInfo()            // oplog size and window on this member
rs.printSecondaryReplicationInfo()   // lag per secondary
```

Healthy: an odd number of voting members (usually three data-bearing), all `PRIMARY` or `SECONDARY`, lag of a few seconds at most, an oplog window of days rather than hours.

## 2. Replication lag

**Symptoms.** Growing lag in `rs.printSecondaryReplicationInfo()`; majority writes slow (they wait for a secondary); flow control throttling the primary (`db.serverStatus().flowControl`); stale data from secondaries.

**Causes.**
- Secondary hardware weaker than the primary, or slower disks.
- Big write bursts: `updateMany` on millions of documents, bulk imports, index builds.
- Missing indexes on secondaries' replication path (for example updates by a non-`_id` field are applied by `_id` in the oplog, so usually fine, but TTL deletes and large multi-document deletes still cost).
- Network between data centres.
- Long-running reads or analytics on the secondary competing for cache and I/O.
- Cache pressure on the secondary (see `scaling-config-and-memory.md`).

**Fix.** Match secondary hardware to the primary; batch bulk writes with pauses (by `_id` range); run analytics on a dedicated hidden or analytics-tagged member; check network latency. Flow control (on by default since 4.2) slows the primary to keep majority commit point lag bounded, which shows as slower writes rather than unbounded lag.

## 3. Oplog window too short

**Symptoms.** A secondary that was down for maintenance can't catch up (`RS102 too stale to catch up`) and needs a full initial sync; `rs.printReplicationInfo()` shows a window of hours.

**Causes.** Oplog sized too small for the write volume; write bursts (each document change is one oplog entry, so `updateMany` on a million documents adds a million entries).

**Fix.** Size the oplog for at least the longest planned maintenance plus margin (often 24 to 72 hours). Resize online, one member at a time, after asking:

```js
db.adminCommand({ replSetResizeOplog: 1, size: 51200 })      // MB
db.adminCommand({ replSetResizeOplog: 1, minRetentionHours: 48 })
```

`oplogMinRetentionHours` (4.4+) keeps entries for a minimum time even if the size is exceeded, at the cost of disk. On Atlas, set the oplog size or minimum window in the cluster settings. Monitor the window as a metric with an alert.

## 4. Stale reads from secondaries

**Symptoms.** Users don't see their changes; reports disagree with the app; counts differ between requests.

**Cause.** `readPreference: secondary` or `secondaryPreferred` on data that must be fresh. Secondaries can be seconds or minutes behind.

**Fix.** Use `primary` (or `primaryPreferred`) for read-after-write paths; use causal consistency sessions where reads from secondaries are needed; set `maxStalenessSeconds` (minimum 90) on reads that can tolerate some lag so badly lagging members are skipped. Remember that reading from secondaries doesn't add write capacity and only adds read capacity if the secondaries have spare resources; it also leaves no headroom when a member fails.

## 5. Elections and failover

**Symptoms.** Short bursts of `NotWritablePrimary` errors, primary changing unexpectedly, election log lines.

**Causes.** Primary overloaded and missing heartbeats; network partitions; maintenance or restarts; priority settings that move the primary back and forth; an even number of voting members.

**Diagnose.** Server logs around the time (`"msg":"Election succeeded"`, `"Starting an election"`), `rs.status().electionCandidateMetrics`, CPU and disk on the old primary, network between members.

**Fix.** Fix the overload or network issue; keep three or five voting members spread across failure domains; avoid arbiters where possible; let drivers retry. Plan maintenance with `rs.stepDown()` after asking, during low traffic.

## 6. Rollbacks

**Symptoms.** A `rollback` directory with BSON files on a former primary; data the app wrote missing after a failover.

**Cause.** Writes acknowledged with `w: 1` that didn't reach a majority before the primary failed.

**Fix.** Use `w: "majority"` for important writes. Inspect rollback files with `bsondump` and decide with the data owner whether to re-apply them. Never re-apply blindly.

## 7. Backups

| Method | Notes |
| --- | --- |
| Atlas Cloud Backups | Snapshots plus continuous backup for point-in-time restore; test restores to a new cluster |
| Percona Backup for MongoDB (PBM) | Logical or physical backups, point-in-time restore with oplog slicing, consistent across shards; agents on each member |
| Ops Manager / Cloud Manager | MongoDB's managed backups for self-managed clusters |
| Filesystem or cloud volume snapshots | Fast; need journaling on the same volume, or `fsyncLock`; for sharded clusters coordinate with the balancer stopped |
| `mongodump` / `mongorestore` | Fine for small databases and copies; slow for large ones; use `--oplog` on a replica set for a consistent point; not consistent across shards on its own |

Common backup problems:

- **No restore test.** A backup that has never been restored is a hope. Restore on a schedule, time it, and compare document counts and a few checksums.
- **`mongodump` without `--oplog`** on a busy replica set gives an inconsistent copy.
- **Sharded cluster dumps taken shard by shard** without coordination aren't consistent; use PBM, Atlas or Ops Manager.
- **Backups on the same host or account** as the database. Keep a copy elsewhere, with retention and access controls (and encryption).
- **Index definitions and users missing** from the restore; check that indexes, users and roles come back.

## 8. Restore and point-in-time recovery

- Restore into a new cluster or a separate namespace first, never over production, and compare.
- For accidental deletes or bad updates, point-in-time recovery to just before the event (Atlas continuous backup, PBM PITR, or a snapshot plus oplog replay with `mongorestore --oplogReplay --oplogLimit`).
- Find the bad operation's time in the oplog: `db.getSiblingDB("local").oplog.rs.find({ ns: "app.orders", op: "d" }).sort({ $natural: -1 }).limit(5)`.
- After restore, rebuild or verify indexes, users and roles, and point the app back only after checks pass.

## 9. Disaster recovery checks

- [ ] Recovery point objective and recovery time objective are written and backups meet them.
- [ ] Last successful restore test date is recent.
- [ ] Oplog window alert exists.
- [ ] Backups stored outside the primary account or region.
- [ ] Members spread across zones or data centres; majority survives losing one site where required.
- [ ] Runbook for failover, restore and re-sync exists and has been rehearsed.
