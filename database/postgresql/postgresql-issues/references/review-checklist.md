# Review checklist

Use this to review code, migrations or a live database. Report findings as `file:line - problem → fix` (or `object - problem → fix` for a live database), grouped by file, most severe first, with the issue class named.

## Contents

1. Severity order
2. Code and ORM review
3. Migration review
4. Live database audit
5. Grep checks
6. Output format

## 1. Severity order

1. **Data loss or exposure:** SQL injection, public exposure, superuser app role, missing RLS where clients query directly, destructive migration without backup, no working backups.
2. **Outage risk:** blocking migration, connection exhaustion, wraparound age high, slot filling disk, long transactions, disk near full.
3. **Correctness:** races (read-modify-write), missing constraints, float money, `timestamp` for events, `NOT IN` with NULLs, gapless-id assumptions.
4. **Performance:** N+1, missing indexes, OFFSET pagination, `SELECT *`, unbatched writes.
5. **Hygiene:** naming, unused indexes, missing comments, inconsistent types.

## 2. Code and ORM review

- [ ] Every value goes through bind parameters; identifiers come from an allow-list.
- [ ] No queries inside loops over query results; eager loading where relations are rendered.
- [ ] Transactions are short, end on every path, and contain no network calls.
- [ ] Retries wrap the whole transaction on `40001` / `40P01`, with backoff, and the operation is idempotent.
- [ ] Counters, balances and stock change with atomic `UPDATE ... SET x = x - 1 WHERE ...` or constraints, not read-modify-write.
- [ ] Upserts use `ON CONFLICT`, not select-then-insert.
- [ ] Pagination is keyset-based for large or growing lists.
- [ ] Bulk inserts use multi-row `INSERT` or `COPY`.
- [ ] The client/pool is created once; pool size × instances fits the limit; connections are released in `finally`.
- [ ] No session state (`SET`, session advisory locks, `LISTEN`) behind a transaction-mode pooler.
- [ ] Timeouts set: statement, lock, idle in transaction, pool acquire.
- [ ] Writes go to the primary; reads that need fresh data don't go to replicas.
- [ ] Times are `timestamptz`, sent and compared in UTC; money is `numeric` or integer cents.
- [ ] No secrets in code, config committed to git, logs or client bundles.

## 3. Migration review

See `migrations-and-schema-changes.md` section 6 for the full list. The short version:

- [ ] `lock_timeout` set; retries on timeout.
- [ ] Indexes created and dropped `CONCURRENTLY`, outside a transaction.
- [ ] Constraints added `NOT VALID`, then validated.
- [ ] No table rewrite on a large table (type change, volatile default) without an expand/contract plan.
- [ ] Backfills batched and separate from schema changes.
- [ ] No rename or drop of something the running code uses.
- [ ] New FK columns indexed; new tables have a PK, `NOT NULL` where possible, `bigint` ids.

## 4. Live database audit

Run the queries in `diagnostics-and-monitoring.md`, `mvcc-and-vacuum.md`, `schema-and-data-integrity.md` section 9 and `security.md` section 8, then check:

- [ ] `pg_stat_statements` installed; top 10 statements by total time reviewed.
- [ ] No sessions idle in transaction for more than a minute; no transactions older than the longest expected job.
- [ ] Connections below 70% of the limit at peak; a pooler in place.
- [ ] `age(datfrozenxid)` well under 500 M; autovacuum running on the biggest tables.
- [ ] No inactive replication slots; replica lag within target; `max_slot_wal_keep_size` set.
- [ ] Backups run, are stored off-site, and a restore has been tested recently; WAL archiving healthy.
- [ ] No invalid indexes; unused and duplicate indexes listed for removal.
- [ ] Sequences and `int` keys far from overflow.
- [ ] Every table has a PK; FKs indexed; no unvalidated constraints left behind.
- [ ] App role is not superuser, owner, or `BYPASSRLS`; `PUBLIC` can't create in `public`.
- [ ] TLS enforced; SCRAM passwords; database not reachable from the internet.
- [ ] Slow query, lock wait, temp file and autovacuum logging on.
- [ ] Version is supported (each major version gets 5 years of fixes) and on the latest minor release.

## 5. Grep checks

Run from the repository root; each hit is a lead to read, not a finding by itself.

```bash
# string-built SQL (JS/TS, Python, Ruby, Go, Java)
rg -n --pcre2 '(query|execute|raw|exec)\s*\(\s*[`"\x27].*(\$\{|\+\s*\w|%s.*%\s*\(|\{\w+\})' -g '!node_modules'
rg -n 'f"(SELECT|INSERT|UPDATE|DELETE)|f\x27(SELECT|INSERT|UPDATE|DELETE)' -i
rg -n '\$queryRawUnsafe|\$executeRawUnsafe|Sequelize\.literal|\.extra\(|RawSQL\(|knex\.raw\(`'

# queries in loops (rough)
rg -n -A3 'for .* (in|of) ' | rg -n '(\.find|\.query|\.execute|\.get|await .*\.(findOne|findUnique))'

# risky types and patterns in schema/migrations
rg -n -i --pcre2 'timestamp without time zone|\btimestamp\b(?! *with)|\b(real|float|double precision)\b' -g '*.sql'
rg -n -i 'create index (?!concurrently)' -g '*.sql' --pcre2
rg -n -i 'alter table .* alter column .* type' -g '*.sql'
rg -n -i '\boffset\b' -g '*.{sql,ts,js,py,rb,go}'
rg -n -i 'select \*'

# secrets
rg -n 'postgres(ql)?://[^:/\s]+:[^@\s]+@'
```

## 6. Output format

```
src/orders/repository.ts:42 - [injection] status filter concatenated into SQL → use $1 bind parameter
db/migrations/20261201_add_idx.sql:3 - [migration lock] CREATE INDEX without CONCURRENTLY on orders (40M rows) → CREATE INDEX CONCURRENTLY, outside transaction
src/api/posts.py:88 - [N+1] author loaded per post in loop → select_related("author")
public.events - [vacuum] 210M dead tuples, last autovacuum 9 days ago → per-table autovacuum_vacuum_scale_factor = 0.01
```

End with what you could not check (no database access, no production stats, version unknown) so the reader knows the limits of the review.
