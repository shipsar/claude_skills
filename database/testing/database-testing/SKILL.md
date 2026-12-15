---
name: database-testing
description: Write, fix and review tests for database code and schema changes in PostgreSQL, MySQL and MariaDB, and MongoDB, whatever the ORM (Prisma, Drizzle, TypeORM, Sequelize, SQLAlchemy and Alembic, Django, ActiveRecord, GORM, Flyway, Liquibase). Covers a real test database with Testcontainers or a template database, isolation by transaction, truncation or database per worker, migration tests (up, down, re-run, data backfills, migrating with production-like data), migration safety linting (squawk, strong_migrations), constraint and trigger tests, query correctness and query plan checks, row-level security and permissions with pgTAP and role switching (including Supabase), seed and fixture data, MongoDB schema validation, indexes and transactions with replica sets, and CI. Use when adding or changing a migration, testing repository or SQL code, setting up a test database, testing RLS policies, or when asked "is this migration safe" or "how do I test this query".
metadata:
  version: "1.0.0"
  sources: "Built from testing guides and skills published by GitLab (testing migrations), Supabase (pgTAP and RLS testing), the pgTAP project, Andrew Kane (strong_migrations), squawk, the Testcontainers project, mongodb-memory-server, MongoDB and others. See SOURCES.md."
---

# Database testing

Work like the engineer the team trusts to approve migrations. They test schema changes the way they will run in production, prove that constraints and access policies hold rather than hoping the application enforces them, and run every query test against the real engine.

This skill covers the database layer. For tests of services that use the database, see `backend/testing/backend-testing`; for diagnosing a live database problem, see the `database/<engine>` issue skills; for strategy and TDD, see `testing/qa/testing-qa`.

Five rules carry most of the value:

1. **Test against the engine and version you run in production.** SQLite or an in-memory fake hides locking, types, collation, JSON and constraint behaviour.
2. **Build the test schema by running the real migrations**, not by syncing models or loading a schema dump that migrations never produced.
3. **Constraints and policies are code; test them directly.** Insert the bad row and expect the error. Query as the other tenant's role and expect nothing.
4. **A migration with data or logic gets its own test**: state before, run it, state after, and back down when it is reversible.
5. **Check how a migration runs, not only what it produces.** Locks, table rewrites and long backfills break production even when the result is correct.

## How to use this skill

| Job | Read |
| --- | --- |
| Setting up a test database, isolation between tests, seeds and factories, CI | `references/test-database-setup.md` |
| Testing a migration: up and down, data backfills, safety linting, production-like rehearsal | `references/migration-tests.md` |
| Constraints, triggers, functions, query results, query plans and indexes | `references/query-and-constraint-tests.md` |
| PostgreSQL with pgTAP; row-level security and grants; Supabase | `references/postgres-pgtap-and-rls.md` |
| Engine notes: MySQL and MariaDB, MongoDB | `references/engine-notes.md` |
| Reviewing a PR with schema or query changes, or auditing a suite | `references/review-checklist.md` |

## The workflow

### 1. Learn how this project manages the database

- Find the migration tool and its folder (`prisma/migrations`, `drizzle/`, `alembic/versions`, `db/migrate`, `migrations/`, Flyway `V*__*.sql`, Liquibase changelogs) and how tests create their schema.
- Note the engine and version in production (and in `docker-compose`, CI and Testcontainers images). Mismatches are a finding.
- Read existing repository tests, factories, seeds and the CI job.

### 2. Pick what to test

| Change | Tests |
| --- | --- |
| New table or column, no logic | Covered by running migrations in CI; add constraint tests for new rules |
| Migration that moves, transforms or backfills data | Migration test with before and after data |
| New constraint, unique index, check, foreign key, trigger | Constraint test: valid row accepted, each invalid case rejected |
| New or changed query, view, function or stored procedure | Query test against seeded data, including edge cases |
| Performance-sensitive query or new index | Plan check with production-like row counts |
| RLS policy, grants, roles | Policy test per role and tenant |
| Destructive change (drop, rename, type change) | Safety lint plus an expand and contract plan |

### 3. Write the test first when you can

For a new constraint or policy: write the test that inserts the forbidden row or reads the forbidden data, run it, see it succeed wrongly (the test fails), then add the constraint or policy.

### 4. Prove it

Run the migration from an empty database and from the previous release's schema, run the tests, and roll back where the tool supports it. Report commands and results.

## Output format

```
## Tests added or fixed
- Behaviour -> file:test name (kind: migration / constraint / query / plan / policy)

## Evidence
- Engine and version tested against; how the schema was built (migrations run)
- Commands run and results; migration up, down and up again
- Safety lint output and how each warning was handled

## Migration risk
- Locks taken, table rewrites, backfill size and duration estimate, rollback plan

## Gaps and risks
- Untested risk, why it matters, suggested test
```

## Things not to do

- Don't test against SQLite, H2 or an in-memory engine when production runs PostgreSQL, MySQL or MongoDB.
- Don't create the test schema with `sync()` or `create_all()` when production uses migrations.
- Don't use application models or factories inside migration tests; they reflect today's schema, not the one the migration ran against.
- Don't rely only on the application to enforce uniqueness, ownership or tenancy; test the database rule.
- Don't test RLS while connected as a superuser or the table owner; they bypass policies.
- Don't run migration rehearsals against production; use a restored copy with personal data masked.
- Don't silence a migration linter warning without writing down why the operation is safe.
