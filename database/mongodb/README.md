# MongoDB skills

| Skill | What it does |
| --- | --- |
| [`mongodb-issues`](mongodb-issues/SKILL.md) | Find, diagnose and fix MongoDB problems: schema and data modelling, unbounded arrays and the 16 MB limit, explain plans and the ESR rule, N+1 and `$lookup`, pagination, write conflicts and transactions, read and write concerns, connection pools and serverless, replication lag and oplog window, backups and PITR, migrations and index builds, operator injection and auth, sharding and shard keys, WiredTiger cache. Each issue is written as symptoms, diagnose, causes, fix, with a triage workflow and a review checklist. Merged from MongoDB's official agent skills and Percona's MongoDB skills ([sources](mongodb-issues/SOURCES.md)) |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r database/mongodb/mongodb-issues ~/.claude/skills/

# or for one project
cp -r database/mongodb/mongodb-issues <your-app>/.claude/skills/
```

Then ask Claude about a problem or a review, for example "Our Atlas cluster is running out of connections" or "Review the Mongoose models in src/models".

## Layout

```
mongodb-issues/
  SKILL.md                                 triage workflow, safety rules, non-negotiables
  SOURCES.md                               ranked sources, links, licenses, what came from each
  references/
    diagnostics-and-monitoring.md          currentOp, cache, replication, slow log, profiler, alerts
    schema-and-data-modeling.md            embed vs reference, 16 MB, validation, types, dates, patterns
    indexing-and-query-performance.md      explain, ESR, in-memory sorts, regex, N+1, pagination
    transactions-and-concurrency.md        races, E11000, write and read concerns, transactions, retries
    connections-and-pooling.md             one client, pool sizing, server selection, serverless
    replication-backup-and-recovery.md     lag, oplog window, stale reads, elections, backups, PITR
    migrations-and-schema-changes.md       expand and contract, backfills, index builds, upgrades
    security.md                            operator injection, server-side JS, auth, roles, TLS
    scaling-config-and-memory.md           WiredTiger cache, OS settings, shard keys, sharding issues
    review-checklist.md                    code, schema and live audit checklists, grep checks
```
