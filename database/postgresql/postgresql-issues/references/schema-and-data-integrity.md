# Schema design and data integrity

## Contents

1. Keys and identifiers
2. Types that cause bugs
3. Time and time zones
4. Constraints: let the database say no
5. NULL traps
6. JSONB
7. Encoding and collation
8. Soft deletes, multi-tenancy and enums
9. Data integrity checks

Each issue: **Symptoms → Diagnose → Causes → Fix.** Table design rules come first because most integrity bugs are design bugs.

## 1. Keys and identifiers

- Every table has a primary key. Default to `bigint GENERATED ALWAYS AS IDENTITY`. Prefer identity columns to `serial` (better permissions and dump behavior).
- **`int` key overflow.** *Symptoms:* `nextval: reached maximum value of sequence` or `integer out of range` on insert. *Diagnose:*
  ```sql
  SELECT schemaname, sequencename, data_type, last_value, max_value,
         round(100.0 * last_value / max_value, 2) AS pct_used
  FROM pg_sequences
  ORDER BY pct_used DESC NULLS LAST;
  ```
  An `integer` column fed by a `bigint` sequence still overflows at 2,147,483,647, so also check `int` FK columns that point at a `bigint` key. *Fix:* migrate to `bigint` early (see `migrations-and-schema-changes.md`).
- **UUIDs.** Random UUIDv4 keys scatter inserts across the index (more page splits, bigger WAL, worse cache use). Use time-ordered UUIDv7 (`uuidv7()` built in from 18, or generate in the app) when you need globally unique ids, or keep a `bigint` PK and a separate unique public id. Store as `uuid`, never `text`.
- Use `snake_case`, unquoted, lowercase identifiers. Quoted mixed-case names (`"UserId"`) must be quoted forever and break tools.
- Sequences have gaps (rollbacks, cache). Never use ids for "count" or invoice numbering that must be gapless.

## 2. Types that cause bugs

| Instead of | Use | Why |
| --- | --- | --- |
| `float`, `real`, `double precision` for money | `numeric(12,2)` or `bigint` cents | binary floats can't represent 0.10 exactly |
| `money` | `numeric` + a currency column | locale-dependent formatting and parsing |
| `timestamp` for events | `timestamptz` | see section 3 |
| `varchar(n)` everywhere | `text` + `CHECK (length(col) <= n)` when a limit matters | same storage; changing a CHECK is cheaper than a type change |
| `char(n)` | `text` | pads with spaces, surprising comparisons |
| `text` for ids, dates, booleans, IPs | `uuid`, `date`, `boolean`, `inet` | validation, size, correct sorting |
| `serial` / `int` for big tables | `bigint` identity | overflow |
| `json` | `jsonb` | indexable, deduplicated keys; `json` only to keep exact input text |
| arrays for relationships | a join table | FKs, indexes, concurrency |

## 3. Time and time zones

- **Symptoms:** times off by hours, events on the wrong day in reports, DST-hour bugs, different results on servers in different zones.
- **Diagnose:** columns of type `timestamp without time zone` holding real-world moments; `SHOW timezone;` differs between servers or sessions; app sends local times without offsets; `now()::date` used for "today" for users in other zones.
- **Causes:** `timestamp` stores wall-clock values with no zone, so meaning depends on whoever wrote it. `timestamptz` stores an absolute instant (UTC internally) and converts on display using the session `TimeZone`.
- **Fix:** use `timestamptz` for events; keep server and app sessions on UTC; convert at the edge for display (`created_at AT TIME ZONE 'Asia/Kolkata'`); store the user's IANA zone name separately when you need local calendar logic; use `date` for birthdays and calendar days; for future local events (a meeting at 9:00 in Berlin next year) store local time plus zone name, because offset rules change. Migrate `timestamp` columns with an explicit zone: `ALTER COLUMN c TYPE timestamptz USING c AT TIME ZONE 'UTC'` (rewrite; plan it).
- `now()`/`current_timestamp` return the transaction start time; use `clock_timestamp()` when you need wall time inside a long transaction.

## 4. Constraints: let the database say no

Application validation misses race conditions, scripts, other services and bugs. Put invariants in the schema:

- `NOT NULL` by default; nullable only when "unknown" is a real state.
- `UNIQUE` for natural keys (email per tenant: `UNIQUE (tenant_id, lower(email))` via a unique expression index).
- `FOREIGN KEY` with a deliberate `ON DELETE` (`RESTRICT` by default; `CASCADE` only for owned children). Index the referencing column.
- `CHECK` for ranges and states (`CHECK (quantity > 0)`, `CHECK (status IN ('draft', 'sent'))`, `CHECK (ends_at > starts_at)`).
- Exclusion constraints for "no overlaps" (bookings, schedules): `EXCLUDE USING gist (room_id WITH =, tstzrange(starts_at, ends_at) WITH &&)` (needs `btree_gist`).
- Partial unique indexes for "one active row": `CREATE UNIQUE INDEX ON subscriptions (user_id) WHERE status = 'active';`.

**Duplicate rows despite "checking first"**: *Cause:* select-then-insert race. *Fix:* unique constraint + `INSERT ... ON CONFLICT`.

**Orphaned rows**: *Diagnose:* `SELECT c.* FROM child c LEFT JOIN parent p ON p.id = c.parent_id WHERE p.id IS NULL AND c.parent_id IS NOT NULL;` *Fix:* clean up, then add the FK (`NOT VALID` + `VALIDATE`).

## 5. NULL traps

- `WHERE col = NULL` is never true: use `IS NULL`. Use `IS DISTINCT FROM` for null-safe comparison.
- `NOT IN (subquery)` returns no rows if the subquery yields any NULL: use `NOT EXISTS`.
- `count(col)` skips NULLs; `count(*)` doesn't. `sum` of no rows is NULL: `coalesce(sum(x), 0)`.
- `UNIQUE` allows many NULLs; on 15+ use `UNIQUE NULLS NOT DISTINCT` when that's wrong.
- String concatenation with `||` and a NULL gives NULL; use `concat()` / `concat_ws()`.

## 6. JSONB

- Good for truly variable attributes, payloads you store and return whole, and sparse settings. Bad as a replacement for columns you filter, join, sort or constrain on.
- *Symptoms of misuse:* slow `->>` filters, no type safety, huge rows rewritten on every small change (each update rewrites the whole value, often TOASTed), missing keys and typos.
- *Fix:* promote hot keys to real columns (or generated columns: `GENERATED ALWAYS AS ((data->>'sku')) STORED`); index with GIN for containment (`@>`) or expression B-tree for one key; validate shape with `CHECK (jsonb_typeof(data->'tags') = 'array')` or the `pg_jsonschema` extension where available.

## 7. Encoding and collation

- **Encoding:** databases should be `UTF8`. *Symptoms of trouble:* `invalid byte sequence for encoding "UTF8"`, mojibake (`Ã©`), `SQL_ASCII` databases with mixed encodings. *Diagnose:* `SELECT datname, pg_encoding_to_char(encoding), datcollate, datctype FROM pg_database;`. *Fix:* new UTF8 database and a dump/restore with `--encoding` and cleanup; make clients send UTF-8 (`client_encoding`). Strip `\u0000` before inserting into `text`/`jsonb` (NUL isn't allowed).
- **Collation:** sorting and `UNIQUE`/indexes on text depend on collation. *Big trap:* an OS upgrade that changes glibc collation rules (glibc 2.28 especially) silently corrupts text indexes: wrong query results and duplicate "unique" values. *Diagnose:* 15+ warns about collation version mismatch; check `pg_database.datcollversion` vs `pg_database_collation_actual_version(oid)`; run `amcheck`. *Fix:* `REINDEX` affected indexes (concurrently), then `ALTER DATABASE ... REFRESH COLLATION VERSION`. Prefer ICU collations or the builtin `C.UTF-8` provider (17+) for stability; use `COLLATE "C"` for ids and codes.
- **Case-insensitive matching:** `lower(col)` with an expression index, `citext`, or a nondeterministic ICU collation. Pick one and use it consistently.

## 8. Soft deletes, multi-tenancy and enums

- **Soft deletes** (`deleted_at`): every query must filter them, unique constraints must ignore them (`UNIQUE ... WHERE deleted_at IS NULL`), and the table grows forever. Prefer an archive table or partition for history.
- **Multi-tenant tables:** put `tenant_id` first in composite indexes and unique constraints; enforce isolation with RLS (see `security.md`) or at least a mandatory query scope; watch for one giant tenant skewing plans.
- **Enums:** Postgres enums can add values cheaply but can't drop or rename easily. For values that change often use a lookup table with an FK, or `text` + `CHECK`.

## 9. Data integrity checks

Run these during an audit:

```sql
-- tables without a primary key
SELECT c.oid::regclass FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relkind = 'r' AND n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = c.oid AND contype = 'p');

-- constraints never validated
SELECT conrelid::regclass, conname FROM pg_constraint WHERE NOT convalidated;

-- timestamp columns without time zone
SELECT table_schema, table_name, column_name FROM information_schema.columns
WHERE data_type = 'timestamp without time zone'
  AND table_schema NOT IN ('pg_catalog', 'information_schema');

-- float columns that look like money
SELECT table_name, column_name FROM information_schema.columns
WHERE data_type IN ('real', 'double precision')
  AND column_name ~* '(price|amount|total|cost|balance|fee)';
```

For physical corruption (checksum failures, `could not read block`, index returning wrong rows): `CREATE EXTENSION amcheck;` then `pg_amcheck` across the database, restore affected tables from backup, and check the storage layer. Never run `zero_damaged_pages` or `pg_resetwal` without understanding that they discard data.
