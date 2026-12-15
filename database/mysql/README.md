# MySQL skills

| Skill | What it does |
| --- | --- |
| [`mysql-issues`](mysql-issues/SKILL.md) | Find, diagnose and fix MySQL (InnoDB) problems: slow queries and EXPLAIN, indexes, N+1, row and metadata locks, deadlocks (1213) and lock wait timeouts (1205), too many connections, replication lag and GTID, backups and PITR, online DDL, sql_mode and data integrity, utf8mb4, TIMESTAMP and time zones, security, partitioning, buffer pool and config. Each issue is written as symptoms, diagnose, causes, fix, with a triage workflow and a review checklist. Merged from MySQL skills published by PlanetScale and Percona ([sources](mysql-issues/SOURCES.md)) |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r database/mysql/mysql-issues ~/.claude/skills/

# or for one project
cp -r database/mysql/mysql-issues <your-app>/.claude/skills/
```

Then ask Claude about a problem or a review, for example "We keep getting deadlock errors on the orders table" or "Audit our MySQL database".

## Layout

```
mysql-issues/
  SKILL.md                                 triage workflow, safety rules, non-negotiables
  SOURCES.md                               ranked sources, links, licenses, what came from each
  references/
    diagnostics-and-monitoring.md          processlist, performance_schema, sys, slow log, alerts
    indexing-and-query-performance.md      EXPLAIN, composite indexes, N+1, filesort, pagination
    locking-and-transactions.md            gap locks, deadlocks, lock waits, metadata locks, isolation
    connections-and-pooling.md             1040, pool sizing, timeouts, 2006 and 2013 errors
    replication-backup-and-recovery.md     lag, GTID, broken replication, XtraBackup, PITR
    migrations-and-schema-changes.md       INSTANT, INPLACE and COPY DDL, gh-ost, pt-osc
    schema-and-data-integrity.md           keys, sql_mode, utf8mb4, TIMESTAMP 2038, types
    security.md                            SQL injection, users and grants, exposure, TLS
    scaling-config-and-memory.md           buffer pool, redo, config, partitioning, sharding
    review-checklist.md                    code, migration and live audit checklists, grep checks
```
