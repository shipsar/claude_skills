# Testing skills for databases

| Skill | What it does |
| --- | --- |
| [`database-testing`](database-testing/SKILL.md) | Write, fix and review tests for schema changes and database code in PostgreSQL, MySQL and MariaDB, and MongoDB: a real test database built by your migrations, isolation between tests, migration tests (before and after data, up and down), migration safety linting, constraint and trigger tests, query correctness and plan checks, row-level security and grants with pgTAP (including Supabase), and MongoDB indexes, validation and transactions. Built from guides and tools published by GitLab, Supabase, pgTAP, strong_migrations, squawk, Testcontainers, mongodb-memory-server and MongoDB ([sources](database-testing/SOURCES.md)). |

## Install

```bash
# for every project on this machine
cp -r database/testing/database-testing ~/.claude/skills/

# or for one project
cp -r database/testing/database-testing <your-app>/.claude/skills/
```

Then ask Claude, for example "Write a test for this backfill migration", "Is this migration safe to run on a 50 million row table?", "Test our RLS policies so one tenant can't see another's data" or "Check this query uses the new index".

For service and API tests around the database, pair it with [`backend/testing/backend-testing`](../../backend/testing/backend-testing/SKILL.md). For strategy and TDD, see [`testing/qa/testing-qa`](../../testing/qa/testing-qa/SKILL.md).

## Layout

```
database-testing/
  SKILL.md                          workflow, what to test, rules, output format
  SOURCES.md                        ranked sources, links, licenses, what came from each
  references/
    test-database-setup.md          real engine, schema from migrations, isolation, seeds, speed, CI
    migration-tests.md              before and after tests, reversibility, locks and rewrites, linting, rehearsals
    query-and-constraint-tests.md   constraints, triggers, query edge cases, concurrency, plan checks
    postgres-pgtap-and-rls.md       pgTAP, schema assertions, RLS per role and tenant, grants, Supabase
    engine-notes.md                 MySQL and MariaDB differences, MongoDB indexes, validation, transactions
    review-checklist.md             PR and suite review checklist, grep checks
```
