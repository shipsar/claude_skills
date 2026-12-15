# Scaling, configuration and memory

Scale in this order: fix queries and schema, add the right indexes, size the hardware and cache, use read replicas for suitable reads, and shard only when one replica set can't hold the data or the write load.

## Contents

1. WiredTiger cache and memory
2. Disk and storage
3. OS and host settings
4. Containers and Kubernetes
5. When to shard
6. Choosing a shard key
7. Sharding problems: hot shards, scatter-gather, jumbo chunks
8. Changing a shard key
9. Config review table

## 1. WiredTiger cache and memory

**How it works.** WiredTiger's internal cache defaults to the larger of 50% of (RAM − 1 GB) or 256 MB. The rest of memory is used by the filesystem cache (compressed data), connections and other overhead. The working set (hot data and indexes) should fit in the cache.

**Symptoms of pressure.** Cache "bytes currently in the cache" near the maximum; dirty bytes above about 5% (eviction kicks in) and near 20% (application threads are made to help with eviction and latency stalls); high `pages read into cache`; read and write tickets exhausted; disk read I/O up.

**Diagnose.**

```js
const c = db.serverStatus().wiredTiger.cache
const max = c["maximum bytes configured"]
print("used %", (100 * c["bytes currently in the cache"] / max).toFixed(1))
print("dirty %", (100 * c["tracked dirty bytes in the cache"] / max).toFixed(1))
print("read into cache", c["pages read into cache"])
print("app threads evicting", c["pages evicted by application threads"])
// index sizes vs RAM
db.getCollectionNames().forEach(n => print(n, (db[n].stats().totalIndexSize / 1048576).toFixed(0), "MB idx"))
```

**Causes.** Working set larger than cache; too many or oversized indexes; large documents with fields the hot queries don't need; collection scans pulling cold data in; big write bursts filling dirty cache; analytics on the same member.

**Fix.** Fix scans and unused indexes first; project fields; split cold large fields out of hot documents; batch writes; move analytics to another member; then add RAM. Don't raise `cacheSizeGB` past the default share without a reason: the filesystem cache and connections need memory too, and an out-of-memory kill is worse than slower reads.

## 2. Disk and storage

- Use XFS for WiredTiger on Linux (recommended by MongoDB).
- Fast SSD or provisioned IOPS; watch disk queue length and latency.
- Free space: compaction doesn't return space to the OS automatically. After large deletes, space is reused by the collection but not released; `compact` (run with care and approval, it's resource-heavy) or an initial sync of a member reclaims it.
- Journal and data on durable storage; snapshots need the journal on the same volume.
- Alert on disk usage well before full; a full disk stops writes.

## 3. OS and host settings

| Setting | Guidance |
| --- | --- |
| Transparent Huge Pages | Disable for versions before 8.0. From 8.0 (which uses a new TCMalloc), MongoDB recommends enabling THP. Check the docs for the exact version |
| `ulimit -n` (open files) and `-u` (processes) | High (64000 or more), because each connection, collection and index uses handles |
| NUMA | Disable zone reclaim and run with `numactl --interleave=all` on NUMA hosts, or configure per the docs |
| Swappiness | Low (for example 1), not zero, to avoid OOM kills |
| Readahead | Small (8 to 32 sectors) on data volumes |
| Clock | NTP or chrony in sync across members |
| `vm.max_map_count` | Raise for many collections and indexes |

Atlas manages these for you.

## 4. Containers and Kubernetes

- WiredTiger sizes its cache from the memory it detects. In containers, set `storage.wiredTiger.engineConfig.cacheSizeGB` explicitly to about half the container memory limit minus overhead, or the process may size for the host and be OOM-killed.
- Use the official operators (MongoDB Kubernetes Operator, Percona Operator for MongoDB) rather than hand-made StatefulSets.
- Persistent volumes on fast storage; pod anti-affinity so members don't share a node or zone.

## 5. When to shard

Shard when one replica set can't keep up after the earlier steps: data or working set too big for the largest practical machine, or write throughput beyond one primary. Sharding adds operational cost and constrains queries, transactions and unique indexes (a unique index must include the shard key as a prefix). Read-heavy load can often be solved with indexes, caching and secondaries first.

## 6. Choosing a shard key

A good shard key has:

- **High cardinality** (many distinct values) so data can split into many chunks.
- **Low frequency** (no single value owns a large share of documents).
- **Non-monotonic writes**, or writes would always go to the last chunk (a hot shard). `ObjectId`, timestamps and auto-increment values are monotonic.
- **Query targeting:** most queries include the shard key (or its prefix) so they go to one shard.

Common choices: a compound key such as `{ tenantId: 1, _id: 1 }` (targeted queries per tenant, good spread when there are many tenants); a hashed key such as `{ userId: "hashed" }` (even writes, but range queries become scatter-gather). Since 4.4, hashed compound keys allow one hashed field in a compound key.

## 7. Sharding problems: hot shards, scatter-gather, jumbo chunks

**Hot shard.** One shard takes most writes or reads.
- Diagnose: `db.coll.getShardDistribution()`, per-shard opcounters, `sh.status()`.
- Causes: monotonic shard key; low-cardinality key; one huge tenant.
- Fix: change the key (section 8), add a suffix to spread a dominant value, or move a big tenant to dedicated zones.

**Scatter-gather queries.** Queries without the shard key go to every shard.
- Diagnose: explain shows `SHARD_MERGE` and all shards; `mongos` logs; `nShards` in the slow log.
- Fix: include the shard key in hot queries; choose a key that matches the main access pattern; denormalize lookups by another field into a second collection keyed by that field.

**Jumbo chunks.** Chunks that can't be split because too many documents share a shard key value.
- Diagnose: `sh.status(true)` shows `jumbo`; `config.chunks.find({ jumbo: true })`.
- Fix: refine the shard key with a suffix (`refineCollectionShardKey`, 4.4+), then clear the flag (`clearJumboFlag`). Ask before chunk operations.

**Balancer issues.** Migrations competing with traffic; uneven distribution.
- Check: `sh.getBalancerState()`, `sh.isBalancerRunning()`, the balancer window in `config.settings`.
- Fix: set a balancer window for quiet hours; in 6.0+ the balancer works on data size, and chunk sizes default to 128 MB.

**Orphaned documents and wrong counts.** `count()` without a filter on sharded collections could include orphans in older versions; use `countDocuments()`.

## 8. Changing a shard key

- `refineCollectionShardKey` (4.4+) adds suffix fields to an existing key; cheap.
- `reshardCollection` (5.0+) changes the key entirely by copying the data in the background; it needs free disk space (roughly the collection size on each shard), extra I/O, and a short write block at the end. Plan, test on a copy, and ask first.
- Before 5.0, changing the key meant dumping and reloading into a new collection.

## 9. Config review table

| Area | Check |
| --- | --- |
| Version | Supported release; driver compatible; FCV matches the plan |
| Topology | Three or more data-bearing voting members; no PSA unless understood |
| Cache | Working set fits; explicit `cacheSizeGB` in containers |
| Write concern | Majority default not overridden for important data |
| Oplog | Window of days; alert configured |
| Profiler and slow log | `slowms` set (default 100 ms); profiler off or level 1 |
| Security | Auth, TLS, bindIp, least-privilege users (see `security.md`) |
| OS | XFS, THP per version, ulimits, NUMA, swappiness |
| Backups | Tested restore; PITR where needed |
| Monitoring | Cache, connections, lag, oplog window, disk, slow ops, tickets |
