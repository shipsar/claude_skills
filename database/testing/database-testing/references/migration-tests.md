# Migration tests

## Contents

1. Which migrations need a test
2. The pattern: before, migrate, after
3. Examples by tool
4. Reversibility
5. Safety: locks, rewrites and the expand and contract pattern
6. Linting migrations
7. Rehearsing on production-like data
8. Checklist

## 1. Which migrations need a test

GitLab's guidance for its own very large Rails codebase is a good default: running every migration in CI covers plain schema changes, and a dedicated test is required when a migration has logic, conditions or touches data. That includes:

- Backfills and data transforms (splitting a name column, normalising values, moving JSON keys into columns).
- Migrations with conditions (only if a row exists, only for some tenants).
- Deduplication before adding a unique index.
- Anything that deletes or rewrites rows.
- Migrations that must be safe to run twice.

## 2. The pattern

1. Migrate the database to the version **just before** the migration under test.
2. Insert rows as they looked then, **with raw SQL or a lightweight table helper, not the application's models or factories.** Models describe today's schema; a migration written last year ran against last year's columns. GitLab's suite uses a `table(:name)` helper for exactly this reason.
3. Run the migration.
4. Assert the data and schema after.
5. If reversible: migrate down, assert the original state, migrate up again.

Cover edge rows: nulls, empty strings, duplicates, the maximum length, unusual Unicode, rows that should be left alone.

## 3. Examples

**Alembic (Python) with pytest**

```python
from alembic import command
from alembic.config import Config
from sqlalchemy import text

def test_split_full_name(engine, alembic_cfg: Config):
    command.upgrade(alembic_cfg, "a1b2c3_before_split")
    with engine.begin() as conn:
        conn.execute(text("INSERT INTO users (id, full_name) VALUES (1, 'Asha Rao'), (2, 'Prince'), (3, NULL)"))

    command.upgrade(alembic_cfg, "d4e5f6_split_full_name")

    with engine.connect() as conn:
        rows = conn.execute(text("SELECT id, first_name, last_name FROM users ORDER BY id")).all()
    assert rows == [(1, "Asha", "Rao"), (2, "Prince", None), (3, None, None)]

    command.downgrade(alembic_cfg, "a1b2c3_before_split")
    with engine.connect() as conn:
        assert conn.execute(text("SELECT full_name FROM users WHERE id = 1")).scalar() == "Asha Rao"
```

**Django**: use `MigrationExecutor` (or the `django-test-migrations` package) to migrate to the earlier state, get historical models with `apps.get_model` from that state rather than importing current models, then migrate forward.

**Rails (GitLab's approach)**: migration specs that set the schema to the version before the migration, create rows with `table(:users)`, run the migration and assert; `reversible_migration` checks the before, up, after, down, before cycle.

**Prisma, Drizzle, Flyway, Liquibase (SQL migrations)**: script it. Apply migrations up to the one before, insert with SQL, apply the next migration with the tool, assert with SQL. Prisma has no down migrations; test the forward path and document the manual rollback.

## 4. Reversibility

- If the tool supports down migrations, test up, down and up again in CI for every new migration.
- A down migration that can't restore data (a dropped column) should say so explicitly (raise an irreversible error) rather than silently do nothing.
- Don't rely on transactional DDL to clean up: MySQL commits DDL implicitly, so a half-applied migration stays half applied. Make each migration small, and idempotent where possible (`IF NOT EXISTS`).

## 5. Safety

The result can be right while the way it runs takes the site down. For PostgreSQL and MySQL, watch for:

| Operation | Risk | Safer approach |
| --- | --- | --- |
| Adding an index on a big table | Blocks writes while building | PostgreSQL `CREATE INDEX CONCURRENTLY` (outside a transaction); MySQL online DDL `ALGORITHM=INPLACE, LOCK=NONE` where supported |
| Adding a foreign key | Validates every row under a lock | Add `NOT VALID`, then `VALIDATE CONSTRAINT` separately (PostgreSQL) |
| Adding `NOT NULL` to an existing column | Full table scan under lock | Add a `CHECK (col IS NOT NULL) NOT VALID`, validate, then set `NOT NULL` (PostgreSQL 12+ uses the check) |
| Changing a column type | Table rewrite | New column, backfill in batches, switch reads, drop old |
| Renaming or dropping a column or table | Running code still uses the old name | Expand and contract (below) |
| Backfilling millions of rows in one statement | Long locks, replication lag, huge transaction | Batches with a pause, outside the schema migration |
| Any DDL on a busy table | Waits for a lock and blocks everyone behind it | Set `lock_timeout` (PostgreSQL) or `lock_wait_timeout` (MySQL) and retry |

**Expand and contract** for renames and removals: add the new structure, deploy code that writes both, backfill, deploy code that reads the new one, then drop the old one in a later release. Test each step's migration on its own.

## 6. Linting migrations

Run a linter on new migrations in CI and treat warnings as review items:

- **squawk** for PostgreSQL SQL migrations: flags non-concurrent index creation, adding fields with volatile defaults, `NOT NULL` changes, type changes, missing `lock_timeout` and similar.
- **strong_migrations** (Ruby on Rails, PostgreSQL, MySQL and MariaDB): stops dangerous operations in development and explains the safe way. Its catalogue of dangerous operations and safe alternatives is useful reading for any stack.
- Equivalents exist for other ecosystems (for example `django-migration-linter`); use what fits the project.

When a warning is a false positive (the table is tiny or new), write the reason next to the suppression.

## 7. Rehearsing on production-like data

For risky migrations (big tables, backfills, type changes):

1. Restore a recent backup to a separate environment, with personal data masked.
2. Run the migration with timing on; record duration, locks held (`pg_locks`, `performance_schema`), replication lag and table size before and after.
3. Run the application's smoke tests against the migrated copy.
4. Test the rollback path the same way.
5. Write the measured numbers into the PR.

## 8. Checklist

- [ ] Migrations run from empty in CI on the production engine version.
- [ ] Migrations with data or logic have before and after tests using raw SQL or historical models.
- [ ] Up, down and up again pass (where the tool supports down).
- [ ] Linter run; each warning fixed or justified.
- [ ] No long locks or rewrites on large tables without a plan.
- [ ] Renames and drops follow expand and contract.
- [ ] Big backfills batched and separate from schema changes.
- [ ] Risky migrations rehearsed with production-sized data, with numbers recorded.
