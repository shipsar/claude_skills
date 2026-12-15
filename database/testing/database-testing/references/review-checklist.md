# Database testing review checklist

Use this to review a PR with schema, migration or query changes, or to audit a project's database tests. Report findings as severity, file and line, what is wrong, and the fix.

## Setup

- [ ] Tests run on the same engine, version and key settings as production (extensions, collation, `sql_mode`).
- [ ] The test schema is built by the real migrations; drift between models and migrations is checked in CI.
- [ ] One clear isolation strategy; tests pass in any order and in parallel where the suite runs in parallel.

## Migrations

- [ ] New migrations with data or logic have before and after tests (raw SQL or historical models, not current models).
- [ ] Up, down and up again pass where supported; irreversible migrations say so.
- [ ] Linter (squawk, strong_migrations or equivalent) run; warnings fixed or justified in writing.
- [ ] No blocking index builds, full-table validations, type rewrites or giant single-statement backfills on large tables.
- [ ] Renames and drops follow expand and contract across releases.
- [ ] Risky migrations rehearsed on production-sized data, with numbers in the PR.

## Rules and access

- [ ] Every new constraint has a test that triggers it, asserting error code and constraint name.
- [ ] RLS enabled on every exposed table; policies tested per operation and per role, including another tenant and anonymous.
- [ ] Tests for RLS run as the app's role, not a superuser or the table owner.
- [ ] `SECURITY DEFINER` functions and views checked for bypassing policies.
- [ ] Grants follow least privilege.

## Queries

- [ ] New or changed queries tested with excluded rows, nulls, duplicates, time boundaries and ties.
- [ ] Concurrency-sensitive writes tested with two connections.
- [ ] Hot queries have plan checks on production-like volume.
- [ ] MongoDB: indexes created in tests the way the app creates them; replica set for transaction tests.

## Quick greps

```bash
grep -rnE "sqlite|:memory:|h2database|mongodb-memory-server" package.json pyproject.toml requirements*.txt pom.xml build.gradle* 2>/dev/null
grep -rnE "sync\(\{ *force|create_all\(|db push" test/ tests/ spec/ 2>/dev/null       # schema not built by migrations
grep -rnE "postgres:latest|mysql:latest|mariadb:latest|mongo:latest" . 2>/dev/null
grep -rnE "CREATE INDEX [^C]" migrations/ db/migrate/ prisma/migrations/ 2>/dev/null | grep -v CONCURRENTLY
grep -rn "safety_assured\|squawk-ignore" db/ migrations/ 2>/dev/null                     # each needs a reason
```

`mongodb-memory-server` is fine for MongoDB projects; flag it only if the version it downloads doesn't match production or transaction tests run without a replica set.
