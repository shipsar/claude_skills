# Sources and credits

`postgresql-issues` merges ideas from the Postgres skills published by database companies, ranked below by how much they shaped this skill, and checks every claim against the PostgreSQL documentation. All text in this skill is written fresh; no source file was copied. Queries are written for this skill and use standard catalog views.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Skill | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | postgres | PlanetScale | [github.com/planetscale/database-skills](https://github.com/planetscale/database-skills/tree/main/skills/postgres) | MIT | f6ed002 |
| 2 | supabase-postgres-best-practices | Supabase | [github.com/supabase/agent-skills](https://github.com/supabase/agent-skills/tree/main/skills/supabase-postgres-best-practices) | MIT | c9be0e9 |
| 3 | postgres, design-postgres-tables, postgres-database-migration, schema-exploration (pg-aiguide) | Timescale (Tiger Data) | [github.com/timescale/pg-aiguide](https://github.com/timescale/pg-aiguide/tree/main/skills) | Apache-2.0 | 973ba41 |
| 4 | postgres-best-practices (vendored in neon-postgres) | Neon | [github.com/neondatabase/postgres-skills](https://github.com/neondatabase/postgres-skills), via [github.com/neondatabase/agent-skills](https://github.com/neondatabase/agent-skills) | Apache-2.0 | 54e8f8d (vendored at 9748664) |
| 5 | postgres-to-percona-pg, pmm-operations | Percona | [github.com/Percona-Lab/skills](https://github.com/Percona-Lab/skills) | MIT | a4e969f |

Foundation referenced throughout: the [PostgreSQL documentation](https://www.postgresql.org/docs/current/) (monitoring statistics views, routine vacuuming, explicit locking, transaction isolation, client authentication, backup and restore, logical replication, and release notes for version-specific behavior).

## What came from each

1. **PlanetScale, postgres:** the diagnose-first workflow, the triage queries on `pg_stat_activity` and `pg_stat_statements`, the focus on connection limits and pooling modes, safe migration steps (`CREATE INDEX CONCURRENTLY`, `NOT VALID` then `VALIDATE`, `lock_timeout` on DDL), and treating long transactions as the root of many incidents.
2. **Supabase, supabase-postgres-best-practices:** the prioritized categories (query performance, connections, security and RLS, schema, locking, data access, monitoring, advanced) that became this skill's reference layout; RLS performance rules (index policy columns, wrap function calls so they run once per query); partial and covering indexes; keyset pagination; batching; and the "measure, change, measure" habit.
3. **Timescale, pg-aiguide:** table design defaults (`bigint identity` keys, `text` over `varchar(n)`, `timestamptz`, `numeric` for money, constraints in the database), migration planning and expand/contract steps, and the schema-exploration approach of reading the catalog before suggesting changes.
4. **Neon, postgres-best-practices:** connection pooling guidance for serverless, transaction isolation and retry handling for serialization failures, role and privilege hygiene, major version upgrade checks, and backup and restore testing.
5. **Percona, postgres-to-percona-pg and pmm-operations:** monitoring coverage (what to graph and alert on) and operational checks for self-managed servers.

## Where the sources disagreed

- **ORMs and raw SQL.** Some sources lean toward fixing problems in SQL and others in the ORM layer. This skill fixes the access pattern wherever it lives and shows both the SQL and the ORM change.
- **Pooling mode.** Serverless-focused sources default to transaction pooling everywhere; server-focused ones note the features it breaks (session state, some prepared statement setups, advisory locks held across transactions). This skill recommends transaction pooling for app traffic and a direct or session connection for migrations and admin work, and tells you to check driver support for prepared statements in your pooler version.
- **UUID keys.** Some sources prefer `bigint` identity keys and others UUIDs. This skill uses `bigint` by default and time-ordered UUIDs (v7) when IDs must be generated outside the database, and warns against random UUIDs on very large, insert-heavy tables.
- **Vendor-specific advice.** Hosting recommendations in the sources were left out; only engine-level behavior is kept, with notes where managed services differ.

## Licenses

- MIT sources: PlanetScale `database-skills`, Supabase `agent-skills`, Percona `Percona-Lab/skills`.
- Apache-2.0 sources: Timescale `pg-aiguide`, Neon `agent-skills` and `postgres-skills`.
- The PostgreSQL documentation is used as a reference for facts only; nothing from it is reproduced.

This skill has no license of its own yet; the repository owner decides that. All trademarks belong to their owners; their mention here is for credit only and does not imply endorsement.
