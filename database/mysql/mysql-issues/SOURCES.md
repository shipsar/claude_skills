# Sources and credits

`mysql-issues` merges ideas from the MySQL skills published by PlanetScale and Percona, plus general SQL practices from Postgres-focused skills where they apply to any database, ranked below by how much they shaped this skill. Every claim is checked against the MySQL Reference Manual. All text in this skill is written fresh; no source file was copied.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Skill | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | mysql | PlanetScale | [github.com/planetscale/database-skills](https://github.com/planetscale/database-skills/tree/main/skills/mysql) | MIT | f6ed002 |
| 2 | mysql-query-optimization | Percona | [github.com/Percona-Lab/skills](https://github.com/Percona-Lab/skills/tree/main/mysql-query-optimization) | MIT | a4e969f |
| 3 | mysql-replication-ha, pxc-galera-operations | Percona | [github.com/Percona-Lab/skills](https://github.com/Percona-Lab/skills/tree/main/mysql-replication-ha) | MIT | a4e969f |
| 4 | percona-toolkit-recipes, xtrabackup-recipes | Percona | [github.com/Percona-Lab/skills](https://github.com/Percona-Lab/skills/tree/main/percona-toolkit-recipes) | MIT | a4e969f |
| 5 | vitess | PlanetScale | [github.com/planetscale/database-skills](https://github.com/planetscale/database-skills/tree/main/skills/vitess) | MIT | f6ed002 |
| 6 | mysql-encryption, mysql-audit-logging, pmm-operations | Percona | [github.com/Percona-Lab/skills](https://github.com/Percona-Lab/skills) | MIT | a4e969f |
| 7 | supabase-postgres-best-practices, pg-aiguide, postgres-best-practices (general SQL ideas only) | Supabase, Timescale, Neon | [supabase/agent-skills](https://github.com/supabase/agent-skills), [timescale/pg-aiguide](https://github.com/timescale/pg-aiguide), [neondatabase/postgres-skills](https://github.com/neondatabase/postgres-skills) | MIT, Apache-2.0, Apache-2.0 | c9be0e9, 973ba41, 54e8f8d |

Foundation referenced throughout: the [MySQL 8.4 Reference Manual](https://dev.mysql.com/doc/refman/8.4/en/) (InnoDB locking and transaction model, online DDL, performance_schema and sys schema, replication and GTIDs, server SQL modes, character sets, error codes) and MySQL release notes for version-specific behavior.

## What came from each

1. **PlanetScale, mysql:** the diagnose-first workflow, reading `EXPLAIN` and `EXPLAIN ANALYZE`, InnoDB's clustered primary key and what it means for key choice, composite index order, online schema change thinking (instant and in-place DDL, metadata locks, shadow-table tools), connection limits, and the focus on N+1 and unbounded queries.
2. **Percona, mysql-query-optimization:** slow query log and `pt-query-digest` workflows, `performance_schema` digest queries, `sys` schema views for unused and redundant indexes, filesort and temporary table diagnosis, and optimizer hints and histograms.
3. **Percona, mysql-replication-ha and pxc-galera-operations:** replication lag diagnosis, GTID and binlog checks, parallel replication settings, replica consistency checks, and Galera flow control and certification conflicts.
4. **Percona, percona-toolkit-recipes and xtrabackup-recipes:** `pt-online-schema-change`, `pt-table-checksum`, `pt-duplicate-key-checker`, `pt-kill` and `pt-stalk` usage patterns, and physical hot backups with point-in-time recovery from binlogs, including restore testing.
5. **PlanetScale, vitess:** sharding and keyspace concepts used in the scaling reference (shard key choice, cross-shard queries, and online migrations in sharded setups).
6. **Percona, mysql-encryption, mysql-audit-logging and pmm-operations:** encryption at rest and in transit checks, audit logging, and what to monitor and alert on.
7. **Supabase, Timescale and Neon (general SQL only):** keyset pagination, batching writes, least-privilege roles, constraints in the database, and the measure-change-measure habit, adapted to MySQL.

## Where the sources disagreed

- **Online schema change tool.** Some sources prefer `gh-ost` (triggerless, binlog-based), others `pt-online-schema-change` (trigger-based, handles foreign keys). This skill tries native `INSTANT` and `INPLACE` DDL first, then `gh-ost` for tables without foreign keys and `pt-osc` where foreign keys exist, and names the trade-offs.
- **Foreign keys.** Sharded and Vitess-oriented advice avoids database foreign keys; single-server advice keeps them for integrity. This skill keeps them on a single primary and explains the cost when sharding or using online schema change tools.
- **Isolation level.** Some sources suggest switching to `READ COMMITTED` to reduce gap-lock deadlocks; others keep the default `REPEATABLE READ`. This skill keeps the default unless deadlock analysis points to gap locks, and then lists what changes.
- **Vendor-specific advice.** Hosting recommendations in the sources were left out; only engine-level behavior is kept, with notes where managed services differ.

## Licenses

- MIT sources: PlanetScale `database-skills`, Percona `Percona-Lab/skills`, Supabase `agent-skills`.
- Apache-2.0 sources: Timescale `pg-aiguide`, Neon `postgres-skills`.
- The MySQL Reference Manual is used as a reference for facts only; nothing from it is reproduced.

This skill has no license of its own yet; the repository owner decides that. All trademarks belong to their owners; their mention here is for credit only and does not imply endorsement.
