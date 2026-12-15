# PostgreSQL skills

| Skill | What it does |
| --- | --- |
| [`postgresql-issues`](postgresql-issues/SKILL.md) | Find, diagnose and fix PostgreSQL problems: slow queries and EXPLAIN, indexes, N+1, locks and deadlocks, isolation, pooling, VACUUM and wraparound, replication and backups, risky migrations, data integrity, time zones, security and RLS, scaling and config. Each issue is written as symptoms, diagnose, causes, fix, with a triage workflow and a review checklist. Merged from Postgres skills published by PlanetScale, Supabase, Timescale, Neon and Percona ([sources](postgresql-issues/SOURCES.md)) |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r database/postgresql/postgresql-issues ~/.claude/skills/

# or for one project
cp -r database/postgresql/postgresql-issues <your-app>/.claude/skills/
```

Then ask Claude about a problem or a review, for example "Postgres is slow since this morning, find out why" or "Review the migrations in db/migrations for locking risks".

## Layout

```
postgresql-issues/
  SKILL.md                                 triage workflow, safety rules, non-negotiables
  SOURCES.md                               ranked sources, links, licenses, what came from each
  references/
    diagnostics-and-monitoring.md          triage queries, pg_stat_statements, logging, alerts
    indexing-and-query-performance.md      EXPLAIN, missing and unused indexes, N+1, pagination
    locking-and-transactions.md            lock queues, deadlocks, isolation, retries, long transactions
    connections-and-pooling.md             max_connections, PgBouncer modes, serverless, timeouts
    mvcc-and-vacuum.md                     autovacuum, bloat, xmin horizon, wraparound
    replication-backup-and-recovery.md     lag, slots, failover, backups, PITR, restore tests
    migrations-and-schema-changes.md       safe DDL, lock_timeout, CONCURRENTLY, NOT VALID, backfills
    schema-and-data-integrity.md           keys, constraints, types, time zones, encoding, sequences
    security.md                            SQL injection, roles, RLS, exposure, TLS, pg_hba
    scaling-config-and-memory.md           memory settings, partitioning, replicas, sharding
    review-checklist.md                    code, migration and live audit checklists, grep checks
```
