# Migrations and schema changes

Most migration outages are a lock problem, not a data problem: a statement waits for `ACCESS EXCLUSIVE` behind one long query, and every query behind it queues up. The rest are long table rewrites and unbatched backfills.

## Contents

1. Rules for every migration
2. Lock and rewrite reference
3. Safe recipes
4. Backfills
5. Expand and contract (renames and type changes)
6. Reviewing a migration
7. Rollback

## 1. Rules for every migration

- Set `lock_timeout` (2–5 s) at the top and retry on timeout. A migration that fails fast is safe; one that waits is an outage.
  ```sql
  SET lock_timeout = '3s';
  SET statement_timeout = '15min';
  ```
- One risky change per migration, so a retry or rollback is clean.
- `CREATE/DROP INDEX CONCURRENTLY` and `REINDEX CONCURRENTLY` must run **outside** a transaction block. Tell the migration tool (Rails `disable_ddl_transaction!`, Django `atomic = False`, Alembic autocommit block, Prisma and Flyway/Liquibase settings).
- Test against a production-sized copy or branch (Neon/Supabase/PlanetScale branches, a restored snapshot) and time it.
- Deploy code that works with both the old and new schema before and after the migration.
- Check for long-running transactions before you start (`pg_stat_activity` by `xact_start`).

## 2. Lock and rewrite reference

| Change | Lock | Rewrites or scans table? | Safe? |
| --- | --- | --- | --- |
| `ADD COLUMN` nullable, no default | ACCESS EXCLUSIVE (brief) | no | yes with `lock_timeout` |
| `ADD COLUMN ... DEFAULT const` | brief | no on 11+ (metadata only) | yes |
| `ADD COLUMN ... DEFAULT volatile()` (e.g. `gen_random_uuid()`, `clock_timestamp()`) | ACCESS EXCLUSIVE | **full rewrite** | no; add nullable, backfill, then default |
| `DROP COLUMN` | brief | no (space reclaimed later) | yes; remove code usage first |
| `ALTER COLUMN TYPE` | ACCESS EXCLUSIVE | usually **rewrite + index rebuild** | no, except binary-compatible changes (e.g. `varchar(n)` → `text`, increasing `varchar` length) |
| `SET NOT NULL` | ACCESS EXCLUSIVE | **full scan** | use a `CHECK ... NOT VALID` first (12+ then skips the scan) |
| `ADD CONSTRAINT FOREIGN KEY` | SHARE ROW EXCLUSIVE on both tables | scans | use `NOT VALID` then `VALIDATE` |
| `ADD CONSTRAINT CHECK` | ACCESS EXCLUSIVE | scans | use `NOT VALID` then `VALIDATE` |
| `ADD UNIQUE` / `PRIMARY KEY` | ACCESS EXCLUSIVE | builds index | build index `CONCURRENTLY`, then `USING INDEX` |
| `CREATE INDEX` | SHARE (blocks writes) | builds | use `CONCURRENTLY` |
| `RENAME COLUMN` / `RENAME TABLE` | brief | no | breaks running code; expand/contract |
| `ALTER TYPE ... ADD VALUE` (enum) | light | no | fine; the new value is usable only after commit, and before 12 it can't run in a transaction block |
| `SET DEFAULT` / `DROP DEFAULT` | brief | no | yes |
| `VACUUM FULL`, `CLUSTER` | ACCESS EXCLUSIVE | rewrite | no; use `pg_repack` |

## 3. Safe recipes

**Add an index**

```sql
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_orders_status ON orders (status);
-- on failure: DROP INDEX CONCURRENTLY IF EXISTS idx_orders_status; then retry
```

**Add NOT NULL to an existing column (12+)**

```sql
ALTER TABLE users ADD CONSTRAINT users_email_not_null CHECK (email IS NOT NULL) NOT VALID;
ALTER TABLE users VALIDATE CONSTRAINT users_email_not_null;   -- scans, but allows reads and writes
ALTER TABLE users ALTER COLUMN email SET NOT NULL;              -- uses the valid check, no scan
ALTER TABLE users DROP CONSTRAINT users_email_not_null;
```

**Add a foreign key**

```sql
ALTER TABLE orders ADD CONSTRAINT orders_customer_fk
  FOREIGN KEY (customer_id) REFERENCES customers (id) NOT VALID;
ALTER TABLE orders VALIDATE CONSTRAINT orders_customer_fk;
CREATE INDEX CONCURRENTLY idx_orders_customer_id ON orders (customer_id);
```

**Add a unique constraint**

```sql
CREATE UNIQUE INDEX CONCURRENTLY users_email_key ON users (email);
ALTER TABLE users ADD CONSTRAINT users_email_key UNIQUE USING INDEX users_email_key;
```

Find duplicates first or the index build fails and leaves an invalid index.

**Add a column with a computed or volatile default**

Add it nullable; set the default for new rows (`ALTER ... SET DEFAULT`); backfill old rows in batches; then add `NOT NULL` with the recipe above.

**Convert `int` primary key to `bigint`**

Add a new `bigint` column, keep it in sync with a trigger, backfill in batches, build a unique index concurrently, then in one short transaction swap the PK constraint (`USING INDEX`), rename columns, move the sequence/identity and FKs. Plan it long before ids approach 2.1 billion; check headroom with `SELECT max(id) FROM t` vs `2147483647`.

## 4. Backfills

- Never `UPDATE big_table SET col = ...` in one statement: it holds row locks for its whole duration, doubles the table with dead rows, floods WAL and replicas.
- Batch by primary key range, commit each batch, sleep between batches, and make it resumable:
  ```sql
  UPDATE orders SET total_cents = round(total * 100)
  WHERE id >= $1 AND id < $1 + 5000 AND total_cents IS NULL;
  ```
- Watch replica lag and autovacuum while it runs; pause when lag grows.
- Run `ANALYZE` afterwards.

## 5. Expand and contract (renames and type changes)

For anything running code depends on (rename, type change, splitting a column, moving a table):

1. **Expand:** add the new column or table; write to both (application dual-write or a trigger).
2. **Backfill** old rows in batches.
3. **Switch reads** to the new column; verify.
4. **Stop writing** the old one.
5. **Contract:** drop the old column in a later deploy.

A view can bridge a rename for readers. Each step is a separate, reversible deploy.

## 6. Reviewing a migration

Flag these:

- no `lock_timeout`;
- `CREATE INDEX` or `DROP INDEX` without `CONCURRENTLY` on a non-empty table;
- `CONCURRENTLY` inside a transaction (will error);
- `ALTER COLUMN TYPE`, `SET NOT NULL`, new FK or CHECK without `NOT VALID` on a large table;
- `ADD COLUMN` with a volatile default;
- `RENAME` of anything the currently deployed code reads;
- data backfill in the same migration as schema change, or unbatched;
- `DROP` of a column or table the deployed code still references;
- irreversible change with no backup or plan (dropping data, narrowing a type);
- ORM auto-generated migration that silently drops and recreates (Prisma and Django sometimes do this for renames).

Tools that lint migrations: `squawk` (Postgres migration linter), `strong_migrations` (Rails), `django-pg-zero-downtime-migrations`, `pgroll` (expand/contract automation), `Reshape`.

## 7. Rollback

Write the down migration, and know which changes can't be undone without data loss (`DROP COLUMN`, narrowing types, deleting rows). For those, take a backup or snapshot first, or keep the old column until the new one has been in production long enough to trust.
