# Schema design and data integrity

## Contents

1. Primary keys
2. Types that cause bugs
3. TIMESTAMP, DATETIME and time zones
4. sql_mode: silent data damage
5. Character sets and collations
6. Constraints and foreign keys
7. NULL traps
8. JSON columns
9. ENUM, soft deletes and multi-tenancy
10. Data integrity checks

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. Primary keys

- Every InnoDB table needs an explicit PK. Without one, InnoDB adds a hidden 6-byte row id, row-based replication can't find rows efficiently (replica lag), and tools like gh-ost and Group Replication refuse the table (`sql_require_primary_key = ON` enforces this on 8.0.13+).
- Default: `id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY`.
- Random UUIDs as the clustered PK scatter inserts, split pages and bloat every secondary index (which stores the PK). If you need UUIDs, store `BINARY(16)` using a time-ordered layout (`UUID_TO_BIN(uuid, 1)` or UUIDv7), or keep a `BIGINT` PK with a unique UUID column for public ids. Never `CHAR(36)` as the PK.
- `INT` (signed) overflows at 2,147,483,647: error `1062 Duplicate entry '2147483647' for key 'PRIMARY'` or `1467 Failed to read auto-increment value`. Check headroom (query in `migrations-and-schema-changes.md`) and migrate early.
- `AUTO_INCREMENT` has gaps (rollbacks, bulk inserts, `innodb_autoinc_lock_mode = 2`). Don't use it for gapless invoice numbers.

## 2. Types that cause bugs

| Instead of | Use | Why |
| --- | --- | --- |
| `FLOAT`/`DOUBLE` for money | `DECIMAL(13,2)` or `BIGINT` cents | binary rounding errors |
| `utf8` / `utf8mb3` | `utf8mb4` | 3-byte utf8 can't store emoji or many CJK characters |
| `VARCHAR(255)` everywhere | the real limit | length counts toward index limits and memory temp tables |
| `TEXT` for short strings | `VARCHAR(n)` | `TEXT` can force on-disk temporary tables and can't have a default before 8.0.13 |
| `INT(11)` display widths | `INT` | display width is deprecated and means nothing |
| `TINYINT(1)` as "boolean" without care | `BOOLEAN` (alias) with `CHECK (col IN (0,1))` | anything 0–255 fits otherwise |
| `CHAR(36)` UUID | `BINARY(16)` | size, index width |
| storing IPs as strings | `VARBINARY(16)` with `INET6_ATON()` | size and range queries |
| `ENUM` for changing lists | lookup table with FK, or `VARCHAR` + `CHECK` | changing an `ENUM` can rebuild the table |
| `YEAR(2)`, zero dates | `DATE` with real values | removed or invalid in strict mode |

## 3. TIMESTAMP, DATETIME and time zones

- **`TIMESTAMP`** stores UTC and converts from and to the session `time_zone`. Range ends at `2038-01-19 03:14:07` UTC: any date after that fails or becomes zero.
- **`DATETIME`** stores the literal value with no zone (range to year 9999). Its meaning depends on whoever wrote it.
- **Symptoms:** times shifted by hours between services; values change when a server's `time_zone` changes; DST duplicates or gaps; `Incorrect datetime value` for 2038+ dates; `0000-00-00` values breaking drivers.
- **Diagnose:** `SELECT @@global.time_zone, @@session.time_zone, @@system_time_zone;`; compare how each service connects (some drivers set the session zone, some don't); check whether named zones work: `SELECT CONVERT_TZ(NOW(), 'UTC', 'Asia/Kolkata');` returns NULL if the time zone tables aren't loaded.
- **Fix:** pick one policy and enforce it:
  - store `DATETIME(3)` or `DATETIME(6)` in **UTC**, set `time_zone = '+00:00'` on server and every connection, convert at the edges; or
  - use `TIMESTAMP` only for record-keeping times that will never pass 2038 (and plan migration).
  Load time zone tables (`mysql_tzinfo_to_sql /usr/share/zoneinfo | mysql -u root mysql`) if you use named zones. Store users' IANA zone names separately for local calendar logic. Use `DATE` for birthdays and calendar days. Set the driver's time zone option explicitly (`serverTimezone`/`connectionTimeZone` in Connector/J, `timezone` in mysql2/Knex, `time_zone` init command elsewhere).
- `NOW()` is statement start time; `SYSDATE()` is call time and is unsafe with statement-based replication.

## 4. sql_mode: silent data damage

- **Symptoms:** strings truncated without error; `0000-00-00` dates; out-of-range numbers clipped to max; `GROUP BY` returning arbitrary values; an insert "succeeds" with warnings nobody reads.
- **Diagnose:** `SELECT @@GLOBAL.sql_mode, @@SESSION.sql_mode;`. Watch for apps or frameworks that set their own `sql_mode` per connection (some ORMs disable strict mode).
- **Fix:** keep 8.0 defaults: `ONLY_FULL_GROUP_BY, STRICT_TRANS_TABLES, NO_ZERO_IN_DATE, NO_ZERO_DATE, ERROR_FOR_DIVISION_BY_ZERO, NO_ENGINE_SUBSTITUTION`. Before turning strict mode on for an old app, find existing bad data (zero dates, truncated values) and the code paths that rely on silent coercion; test in staging with strict mode on and warnings logged (`SHOW WARNINGS`).

## 5. Character sets and collations

- **Symptoms:** `ERROR 1366: Incorrect string value: '\xF0\x9F...'` (emoji into `utf8mb3`); mojibake (`Ã©`); `Illegal mix of collations` errors; joins not using indexes; unique keys rejecting "different" values (`'a'` vs `'A'` vs `'á'`) or accepting duplicates you didn't expect; trailing-space comparisons.
- **Diagnose:**
  ```sql
  SHOW VARIABLES LIKE 'character_set_%'; SHOW VARIABLES LIKE 'collation_%';
  SELECT table_name, column_name, character_set_name, collation_name
  FROM information_schema.columns
  WHERE table_schema = DATABASE() AND character_set_name IS NOT NULL
    AND character_set_name <> 'utf8mb4';
  ```
- **Causes:** legacy tables in `latin1` or `utf8mb3`; client connection charset not `utf8mb4` (double-encoding: UTF-8 bytes stored as latin1 characters); mixed collations across tables; `_ci` (case-insensitive) collations behind unique keys that should be case-sensitive.
- **Fix:** `utf8mb4` everywhere: server default, database, tables, columns and the connection (`charset=utf8mb4` in the DSN, `SET NAMES utf8mb4`). Convert tables with an online tool (`ALTER TABLE ... CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci` is a `COPY` rebuild). Double-encoded data needs a careful fix (convert to `BINARY` then to the right charset) on a copy first. Use one collation across joined columns; use `utf8mb4_0900_as_cs` or `utf8mb4_bin` where case or accents must differ (tokens, codes). Note `utf8mb4_0900_*` collations are `NO PAD` (trailing spaces matter) while older `utf8mb4_general_ci` is `PAD SPACE`.

## 6. Constraints and foreign keys

- `NOT NULL` by default; `UNIQUE` for natural keys (unique email per tenant: `UNIQUE (tenant_id, email)`); `CHECK` constraints are enforced only from 8.0.16 (parsed and ignored before).
- Foreign keys in InnoDB: they cost a lookup per write and take shared locks on parent rows (deadlock source under high concurrency); cascaded changes don't fire triggers. Many large MySQL deployments (and Vitess/PlanetScale, historically) enforce relationships in the application instead; if you do, add orphan checks (section 10).
- **Duplicates despite "checking first":** select-then-insert race. Add a unique key and use `INSERT ... ON DUPLICATE KEY UPDATE`.

## 7. NULL traps

- `= NULL` is never true: use `IS NULL` or the null-safe `<=>`.
- `NOT IN (subquery)` with a NULL in the subquery returns nothing: use `NOT EXISTS`.
- Unique indexes allow many NULLs.
- `COUNT(col)` skips NULLs; `SUM` over no rows is NULL (`COALESCE(SUM(x), 0)`); `CONCAT` with a NULL is NULL (`CONCAT_WS` skips NULLs).

## 8. JSON columns

- Good for variable attributes you store and return whole. Bad for fields you filter, join, sort or constrain on.
- **Symptoms of misuse:** full scans on `JSON_EXTRACT`/`->>` filters, inconsistent shapes, big rows rewritten on small changes.
- **Fix:** promote hot keys to columns, or index them through a generated column (`sku VARCHAR(64) AS (data->>'$.sku') STORED, INDEX (sku)`) or a functional index; use multi-valued indexes for arrays (8.0.17+, `CAST(data->'$.tags' AS CHAR(32) ARRAY)` with `MEMBER OF`); validate with `JSON_SCHEMA_VALID` in a `CHECK` (8.0.17+). Partial in-place JSON updates (`JSON_SET`) keep binlog size down with `binlog_row_value_options = PARTIAL_JSON`.

## 9. ENUM, soft deletes and multi-tenancy

- **ENUM:** adding values at the end is instant; inserting in the middle, removing or renaming rebuilds the table, and sorting is by index, not alphabetically. Prefer a lookup table or `VARCHAR` + `CHECK` for lists that change.
- **Soft deletes** (`deleted_at`): every query must filter, unique keys must account for deleted rows (MySQL has no partial indexes: use a generated column that is NULL when deleted, and make the unique key include it), and tables grow forever. Prefer archive tables or partitions.
- **Multi-tenant tables:** `tenant_id` first in composite indexes and unique keys; enforce a mandatory tenant scope in the data layer; watch for one giant tenant skewing statistics.

## 10. Data integrity checks

```sql
-- non-utf8mb4 text columns
SELECT table_schema, table_name, column_name, character_set_name
FROM information_schema.columns
WHERE character_set_name IS NOT NULL AND character_set_name <> 'utf8mb4'
  AND table_schema NOT IN ('mysql', 'sys', 'performance_schema', 'information_schema');

-- money-looking float columns
SELECT table_schema, table_name, column_name, data_type
FROM information_schema.columns
WHERE data_type IN ('float', 'double') AND column_name REGEXP 'price|amount|total|cost|balance|fee'
  AND table_schema NOT IN ('mysql', 'sys', 'performance_schema', 'information_schema');

-- TIMESTAMP columns (2038 and time zone review)
SELECT table_schema, table_name, column_name FROM information_schema.columns
WHERE data_type = 'timestamp'
  AND table_schema NOT IN ('mysql', 'sys', 'performance_schema', 'information_schema');

-- orphans where FKs aren't enforced
SELECT c.id FROM child c LEFT JOIN parent p ON p.id = c.parent_id
WHERE c.parent_id IS NOT NULL AND p.id IS NULL LIMIT 100;

-- zero dates left over from non-strict mode
SELECT COUNT(*) FROM t WHERE d = '0000-00-00';   -- may need sql_mode relaxed for this session to run
```

Physical corruption (`CHECK TABLE` errors, crash messages about page checksums): stop writes to the affected table, restore from backup to a new instance and compare; `innodb_force_recovery` is a last resort for extracting data, in read-only mode, at levels 1–3 first (higher levels can permanently damage data). Ask before using it.
