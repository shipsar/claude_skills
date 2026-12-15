# Sources and credits

`mongodb-issues` merges ideas from MongoDB's official agent skills and Percona's MongoDB skills, ranked below by how much they shaped this skill, and checks every claim against the MongoDB manual. All text in this skill is written fresh; no source file was copied.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Skill | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | mongodb-schema-design | MongoDB | [github.com/mongodb/agent-skills](https://github.com/mongodb/agent-skills/tree/main/skills/mongodb-schema-design) | Apache-2.0 | 967cbea |
| 2 | mongodb-query-optimizer | MongoDB | [github.com/mongodb/agent-skills](https://github.com/mongodb/agent-skills/tree/main/skills/mongodb-query-optimizer) | Apache-2.0 | 967cbea |
| 3 | mongodb-connection | MongoDB | [github.com/mongodb/agent-skills](https://github.com/mongodb/agent-skills/tree/main/skills/mongodb-connection) | Apache-2.0 | 967cbea |
| 4 | pbm-recipes | Percona | [github.com/Percona-Lab/skills](https://github.com/Percona-Lab/skills/tree/main/pbm-recipes) | MIT | a4e969f |
| 5 | psmdb-features, mongodb-to-psmdb, pmm-operations | Percona | [github.com/Percona-Lab/skills](https://github.com/Percona-Lab/skills/tree/main/psmdb-features) | MIT | a4e969f |
| 6 | mongodb (MCP tool usage) | MongoDB | [github.com/mongodb/agent-skills](https://github.com/mongodb/agent-skills/tree/main/skills/mongodb) | Apache-2.0 | 967cbea |

Foundation referenced throughout: the [MongoDB manual](https://www.mongodb.com/docs/manual/) (data modeling, indexes and the ESR guideline, explain results, transactions, read and write concerns, replication and the oplog, sharding and shard keys, WiredTiger, security checklist, production notes) and release notes for version-specific behavior.

## What came from each

1. **MongoDB, mongodb-schema-design:** "data accessed together is stored together", designing from access patterns, embed versus reference rules, bounded arrays and the 16 MB limit, the named schema patterns (subset, extended reference, bucket, outlier, computed, schema versioning, polymorphic, archive, approximation), schema anti-patterns, and `$jsonSchema` validation rolled out in warn mode first.
2. **MongoDB, mongodb-query-optimizer:** reading explain output (`COLLSCAN`, `IXSCAN`, in-memory `SORT`, keys and documents examined against returned), the ESR rule, covered queries, aggregation stage order (filter and sort early), and query anti-patterns with their rewrites. `$indexStats`, hidden indexes and range pagination come from the MongoDB manual.
3. **MongoDB, mongodb-connection:** one client per process, pool sizing from instances and concurrency, serverless client reuse, timeouts and what each bounds, and diagnosing server selection errors.
4. **Percona, pbm-recipes:** consistent backups for replica sets and sharded clusters, point-in-time restore with oplog slices, and restore testing.
5. **Percona, psmdb-features, mongodb-to-psmdb and pmm-operations:** encryption at rest, audit logging and log redaction on self-managed servers, upgrade order and feature compatibility version, and what to monitor and alert on.
6. **MongoDB, mongodb:** using the MongoDB MCP server's explain, index and Atlas performance tools during diagnosis.

## Where the sources disagreed

- **Transactions.** Schema-focused guidance treats multi-document transactions as a last resort; application-focused guidance uses them freely. This skill prefers a model where what changes together lives in one document, and uses `withTransaction` when that isn't possible, kept short.
- **Reads from secondaries.** Some guidance uses secondaries to scale reads; operational guidance warns about staleness and lost headroom during failures. This skill keeps read-after-write paths on the primary and sends only tolerant reads (analytics, reports) to secondaries or analytics nodes.
- **Transparent Huge Pages.** Older guidance says to disable THP; guidance for 8.0 says to enable it. This skill gives both with the version boundary.
- **Vendor-specific advice.** Hosting recommendations were left out; Atlas and self-managed differences are noted where they change the diagnosis.

## Licenses

- Apache-2.0 sources: MongoDB `agent-skills`.
- MIT sources: Percona `Percona-Lab/skills`.
- The MongoDB manual is used as a reference for facts only; nothing from it is reproduced.

This skill has no license of its own yet; the repository owner decides that. All trademarks belong to their owners; their mention here is for credit only and does not imply endorsement.
