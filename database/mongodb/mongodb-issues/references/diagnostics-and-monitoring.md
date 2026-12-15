# Diagnostics and monitoring

Read-only commands for `mongosh`. Run them first in any incident. Most need the `clusterMonitor` role. On Atlas shared tiers many are unavailable; use the Atlas UI and Performance Advisor (M10+).

## Contents

1. Session setup
2. The five-minute triage
3. Slow operations: logs and profiler
4. Collection and index health
5. Server status counters
6. What to alert on
7. Tools

## 1. Session setup

```js
db.version()
db.hello()                       // primary? secondary? setName, hosts
db.serverStatus().uptime
db.adminCommand({ getParameter: 1, featureCompatibilityVersion: 1 })
db.adminCommand({ getCmdLineOpts: 1 }).parsed   // config the server started with
```

Add `maxTimeMS` to anything heavier than a status command, e.g. `db.coll.find(q).maxTimeMS(30000)`.

## 2. The five-minute triage

**What is running, longest first:**

```js
db.getSiblingDB("admin").aggregate([
  { $currentOp: { allUsers: true, idleSessions: false } },
  { $match: { active: true, secs_running: { $gte: 3 } } },
  { $project: { opid: 1, secs_running: 1, op: 1, ns: 1, command: 1, planSummary: 1,
                waitingForLock: 1, client: 1, appName: 1, desc: 1 } },
  { $sort: { secs_running: -1 } }
])
```

Look for `planSummary: "COLLSCAN"`, `waitingForLock: true`, index builds, long `getMore`s, and `$lookup`-heavy aggregations. Idle transactions: `{ $currentOp: { allUsers: true, idleSessions: true } }` and match on `transaction`.

**Connections:**

```js
db.serverStatus().connections     // current, available, totalCreated, active
db.getSiblingDB("admin").aggregate([
  { $currentOp: { allUsers: true, idleConnections: true } },
  { $group: { _id: { app: "$appName", client: { $arrayElemAt: [ { $split: ["$client", ":"] }, 0 ] } },
              count: { $sum: 1 } } },
  { $sort: { count: -1 } }, { $limit: 20 }
])
```

`totalCreated` rising fast means connection churn (clients created per request or pools recycling too often).

**WiredTiger cache pressure:**

```js
const c = db.serverStatus().wiredTiger.cache;
({ maxGB: c["maximum bytes configured"] / 1e9,
   usedGB: c["bytes currently in the cache"] / 1e9,
   dirtyGB: c["tracked dirty bytes in the cache"] / 1e9,
   readIntoCache: c["pages read into cache"],
   appThreadEviction: c["pages evicted by application threads"] })
```

Used near 95% of max or dirty above about 20% means application threads are forced to help with eviction, and every operation slows down. See `scaling-config-and-memory.md`.

**Queues and admission:**

```js
db.serverStatus().globalLock.currentQueue      // readers / writers waiting
db.serverStatus().queues                       // 7.0+: execution admission (tickets)
db.serverStatus().wiredTiger.concurrentTransactions   // before 7.0: read/write tickets
```

**Replication** (replica set):

```js
rs.status().members.map(m => ({ name: m.name, state: m.stateStr, health: m.health,
  optime: m.optimeDate, lastHeartbeatMessage: m.lastHeartbeatMessage }))
rs.printSecondaryReplicationInfo()   // lag per secondary
rs.printReplicationInfo()            // oplog size and window ("log length start to end")
```

**Sharded cluster:**

```js
sh.status()                                   // shards, balancer, chunk distribution
db.coll.getShardDistribution()                // data and docs per shard
sh.getBalancerState(); sh.isBalancerRunning()
```

**Disk:**

```js
db.stats(1024 * 1024 * 1024)                 // dataSize, storageSize, indexSize, fsUsedSize, fsTotalSize (GB)
db.getCollectionNames().map(n => ({ n, s: db.getCollection(n).stats({ scale: 1024 * 1024 }) }))
  .map(x => ({ coll: x.n, sizeMB: x.s.size, storageMB: x.s.storageSize,
               indexMB: x.s.totalIndexSize, count: x.s.count, avgObjSize: x.s.avgObjSize }))
  .sort((a, b) => b.storageMB - a.storageMB).slice(0, 20)
```

(Run against one database; skip views and time series buckets where `stats()` errors.)

## 3. Slow operations: logs and profiler

- The server logs every operation slower than `slowms` (100 ms default) as a structured JSON line with `planSummary`, `keysExamined`, `docsExamined`, `nreturned`, `durationMillis`, `writeConflicts`, `queryHash`/`planCacheKey`.
  ```bash
  # self-managed: top slow query shapes from the log
  jq -c 'select(.msg=="Slow query") | {ns: .attr.ns, plan: .attr.planSummary,
         ms: .attr.durationMillis, keys: .attr.keysExamined, docs: .attr.docsExamined,
         ret: .attr.nreturned}' /var/log/mongodb/mongod.log | sort | uniq -c | sort -rn | head
  ```
  `mloginfo`/`mplotqueries` (mtools) summarize logs too.
- Profiler, per database:
  ```js
  db.setProfilingLevel(1, { slowms: 100, sampleRate: 1.0 })   // level 1 only, with care
  db.system.profile.find().sort({ millis: -1 }).limit(10)
  db.system.profile.aggregate([
    { $group: { _id: { ns: "$ns", plan: "$planSummary", shape: "$queryHash" },
                count: { $sum: 1 }, totalMs: { $sum: "$millis" },
                docsExamined: { $sum: "$docsExamined" }, returned: { $sum: "$nreturned" } } },
    { $sort: { totalMs: -1 } }, { $limit: 15 }])
  db.setProfilingLevel(0)                                     // turn off when done
  ```
- `$queryStats` (7.1+ on Atlas M10+) gives aggregated statistics per query shape, including reads that never crossed `slowms`.

Signals: `docsExamined` far above `nreturned` (index doesn't match), `COLLSCAN`, `hasSortStage: true` / `SORT` stage (in-memory sort), many `writeConflicts`, very high counts of the same cheap shape (N+1 from the application).

## 4. Collection and index health

```js
// index usage since last restart (run on every member that serves reads)
db.orders.aggregate([{ $indexStats: {} },
  { $project: { name: 1, key: 1, ops: "$accesses.ops", since: "$accesses.since" } },
  { $sort: { ops: 1 } }])

// indexes per collection and their size
db.orders.stats().indexSizes

// document size outliers (scans the collection: sample on big ones)
db.orders.aggregate([{ $sample: { size: 10000 } },
  { $project: { s: { $bsonSize: "$$ROOT" } } },
  { $group: { _id: null, avg: { $avg: "$s" }, max: { $max: "$s" } } }])

// field type drift (scans a sample)
db.orders.aggregate([{ $sample: { size: 10000 } },
  { $group: { _id: { $type: "$amount" }, n: { $sum: 1 } } }])

// validation rules in place
db.getCollectionInfos({ name: "orders" })[0].options.validator
```

## 5. Server status counters

```js
const s = db.serverStatus();
({ opcounters: s.opcounters, scanAndOrder: s.metrics.operation.scanAndOrder,
   writeConflicts: s.metrics.operation.writeConflicts,
   scannedObjects: s.metrics.queryExecutor.scannedObjects,
   scannedKeys: s.metrics.queryExecutor.scanned,
   cursorsTimedOut: s.metrics.cursor.timedOut, openCursors: s.metrics.cursor.open,
   assertsUser: s.asserts.user, pageFaults: s.extra_info.page_faults })
```

Read as rates (sample twice). Rising `scannedObjects` relative to returned documents means collection scans; rising `scanAndOrder` means in-memory sorts; rising `writeConflicts` means hot documents; `cursor.timedOut` means clients abandon cursors.

## 6. What to alert on

| Signal | Warn | Page |
| --- | --- | --- |
| Connections current / available limit | 70% | 90% |
| Replication lag | 30 s | 5 min |
| Oplog window | < 24 h | < 6 h |
| Cache dirty % | 10% | 20% |
| Cache used % of max | 90% | 95% sustained |
| Queued readers/writers | sustained > 0 | growing |
| Disk free | 25% | 10% |
| Replica set member unhealthy or no primary | — | any |
| p95 latency vs baseline | 2× | 5× |

## 7. Tools

- Built in: `mongostat` (per-second ops, cache, queues), `mongotop` (time per collection), `explain`, profiler, `$currentOp`, `$indexStats`, `$collStats`, FTDC diagnostic data (`diagnostic.data` directory, for MongoDB support).
- Atlas: Performance Advisor (index suggestions, drop suggestions), Query Profiler, Real-Time Performance Panel, Schema Advisor, Query Insights; the MongoDB MCP server exposes `explain`, `collection-indexes` and `atlas-get-performance-advisor` to agents.
- Self-managed: PMM (Percona), Ops Manager / Cloud Manager, `mongodb_exporter` for Prometheus, mtools for log analysis.
