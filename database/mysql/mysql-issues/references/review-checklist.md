# Review checklist

Use this to review code, migrations or a live MySQL database. Report findings as `file:line - problem → fix` (or `schema.table - problem → fix` for a live database), grouped by file, most severe first, with the issue class named.

## Contents

1. Severity order
2. Code and ORM review
3. Migration review
4. Live database audit
5. Grep checks
6. Output format

## 1. Severity order

1. **Data loss or exposure:** SQL injection, public exposure, root/`ALL ON *.*` app user, `FILE`/`LOCAL INFILE` enabled, destructive migration without backup, no working backups or binlog retention.
2. **Outage risk:** blocking DDL on a big table, metadata lock risks, connection exhaustion, huge transactions, binlogs or undo filling disk, replication broken.
3. **Correctness:** non-strict `sql_mode`, `utf8mb3`, `TIMESTAMP` past 2038 or mixed time zones, float money, read-modify-write races, missing unique keys, `NOT IN` with NULLs.
4. **Performance:** N+1, full scans, filesort/temporary on hot paths, OFFSET pagination, `SELECT *`, unbatched writes, tables without PKs.
5. **Hygiene:** unused or duplicate indexes, inconsistent collations, display widths, naming.

## 2. Code and ORM review

- [ ] Every value is a bound parameter; identifiers and sort orders come from an allow-list; `multipleStatements` off.
- [ ] No queries in loops over results; eager loading where relations are rendered.
- [ ] Transactions are short, end on every path, contain no network calls; autocommit behavior of the driver is understood.
- [ ] Whole-transaction retries on 1213 (deadlock) and 1205 (lock wait timeout), with backoff and idempotency.
- [ ] Counters, stock and balances use atomic updates or locking, not read-modify-write.
- [ ] Upserts use `INSERT ... ON DUPLICATE KEY UPDATE` on a real unique key.
- [ ] Keyset pagination for large lists; bounded `IN (...)` lists.
- [ ] Bulk writes batched (multi-row inserts, PK-range updates).
- [ ] Pool size × instances fits `max_connections`; max lifetime below `wait_timeout`; connections created after fork.
- [ ] DSN sets `charset=utf8mb4` and an explicit time zone; TLS verification on.
- [ ] Reads that need fresh data don't go to replicas.
- [ ] No secrets in code, committed config, logs or client bundles.

## 3. Migration review

See `migrations-and-schema-changes.md` section 7. The short version:

- [ ] `lock_wait_timeout` set; explicit `ALGORITHM`/`LOCK`.
- [ ] Rebuilds of large tables (type change, charset, PK change) go through gh-ost, pt-osc or the platform's online DDL.
- [ ] Indexes dropped after being made invisible first.
- [ ] Backfills batched and separate from DDL.
- [ ] No rename or drop of something running code uses.
- [ ] New tables: explicit `BIGINT` PK, `utf8mb4`, InnoDB, `DECIMAL` money, deliberate `DATETIME`/`TIMESTAMP` choice, `NOT NULL` where possible.

## 4. Live database audit

Run the queries in `diagnostics-and-monitoring.md`, `schema-and-data-integrity.md` section 10 and `security.md` section 8, then check:

- [ ] `performance_schema` on; slow log on with a sensible `long_query_time`; top 10 digests by total latency reviewed.
- [ ] No transactions open longer than the longest expected job; history list length low.
- [ ] Connections below 70% of `max_connections` at peak; `Threads_running` near core count.
- [ ] Every table InnoDB with an explicit PK; no `utf8mb3`/`latin1` text columns in new data paths.
- [ ] `sql_mode` strict; time zone policy consistent; time zone tables loaded if named zones are used.
- [ ] `AUTO_INCREMENT` columns far from their type's maximum.
- [ ] Unused and redundant indexes listed (`sys` views, checked on every replica).
- [ ] Replication running with GTIDs; lag measured by heartbeat; replicas `super_read_only`.
- [ ] Backups (physical for big data) tested by restore; binlog retention covers PITR; copies off-host.
- [ ] No app account with global privileges, `FILE` or `SUPER`; no `mysql_native_password` accounts left before an 8.4 move; TLS required.
- [ ] `local_infile = OFF`, `secure_file_priv` set, not reachable from the internet.
- [ ] Version supported (8.0 reached end of life in April 2026) and on a recent minor release.

## 5. Grep checks

Each hit is a lead to read, not a finding by itself.

```bash
# string-built SQL
rg -n --pcre2 '(query|execute|exec|raw|whereRaw|selectRaw|createNativeQuery)\s*\(\s*[`"\x27].*(\$\{|\+\s*\w|\{\w+\}|%s.*%\s*\()' -g '!node_modules'
rg -n -i 'f"(SELECT|INSERT|UPDATE|DELETE)|f\x27(SELECT|INSERT|UPDATE|DELETE)'
rg -n 'DB::raw\(|Sequelize\.literal|multipleStatements:\s*true|fmt\.Sprintf\("(SELECT|INSERT|UPDATE|DELETE)'

# schema smells
rg -n -i 'charset\s*=\s*utf8\b|utf8mb3|latin1|ENGINE\s*=\s*MyISAM' -g '*.sql'
rg -n -i '\b(float|double)\b' -g '*.sql'
rg -n -i '\btimestamp\b' -g '*.sql'
rg -n -i 'char\(36\)' -g '*.sql'

# migrations
rg -n -i 'alter table' -g '*.sql' | rg -v -i 'algorithm='
rg -n -i '\boffset\b' -g '*.{sql,ts,js,py,rb,go,php,java}'

# connection settings
rg -n -i 'sql_mode|time_zone|charset=utf8\b|allowMultiQueries=true|local_infile|LOCAL INFILE'

# secrets
rg -n 'mysql://[^:/\s]+:[^@\s]+@'
```

## 6. Output format

```
app/Models/Order.php:57 - [injection] whereRaw with interpolated $status → where('status', $status)
migrations/2026_12_01_widen_id.sql:2 - [online DDL] INT→BIGINT on orders (300M rows) needs COPY → run with gh-ost, throttle on replica lag
src/db.js:12 - [encoding] connection charset not set → add charset: 'utf8mb4'
appdb.events - [schema] no primary key; row-based replication scans per change → add BIGINT AUTO_INCREMENT PK via online tool
```

End with what you could not check (no database access, version or flavor unknown, no production stats).
