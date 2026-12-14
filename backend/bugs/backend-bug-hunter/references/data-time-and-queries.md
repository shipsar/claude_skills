# Data, time, money, validation and queries

Each entry: **Symptoms**, **Detect**, **Cause**, **Fix**. Database-engine specifics (Postgres, MySQL, MongoDB tuning) live in the database skills; this file covers the application-side bugs.

---

## Time zones and naive datetimes

- **Symptoms:** events an hour or a day off; reports that change with the server's location; bugs that appear after moving to the cloud or at DST change.
- **Detect:** datetimes without a zone (`datetime.now()`, `new Date()` serialized without offset, `TIMESTAMP WITHOUT TIME ZONE` holding local time); `today` computed on the server for a user elsewhere; comparing naive and aware values.
- **Fix:** store instants in UTC with a zone-aware type; store the user's IANA zone (`Asia/Kolkata`, not `+05:30`) separately; convert at the edges only; compute calendar concepts ("today", "end of month", "9 am daily") in the user's or business's zone.

## DST and calendar arithmetic

- **Symptoms:** a daily job runs twice or not at all once a year; "add 1 day" gives 23 or 25 hours; recurring meetings drift.
- **Detect:** adding 86,400 seconds for "tomorrow"; schedules in local time without a zone library; month arithmetic on day 31.
- **Fix:** do calendar arithmetic with a zone-aware library in the target zone; define what happens on non-existent and repeated local times; test across a DST boundary, month ends, Feb 29 and year end.

## Clocks you can't trust

- **Symptoms:** negative durations; ordering by timestamp gives the wrong order; tokens "not yet valid".
- **Detect:** wall-clock time used to measure durations; ordering events from different machines by their own timestamps; `now()` called several times in one operation.
- **Fix:** use a monotonic clock for durations and timeouts; use database-generated sequence ids or a single source of time for ordering; read `now` once per operation and pass it down (this also makes code testable); allow small clock skew in token validation.

## Money as floating point

- **Symptoms:** totals off by a cent; `0.1 + 0.2 != 0.3`; refunds that don't net to zero.
- **Detect:** `float`/`double`/JS `number` for currency amounts; rounding at each line item; mixing currencies in one sum.
- **Fix:** integer minor units (cents, paise) or a decimal type with explicit scale; one rounding rule applied at a defined step; store the currency with every amount; never add amounts in different currencies.

## Numeric edge cases

- **Symptoms:** negative stock; huge or negative totals; crashes on division.
- **Detect:** quantities and prices accepted without range checks; 32-bit counters; division by user-provided values; JS numbers above 2^53 (large ids) parsed as numbers.
- **Fix:** validate ranges at the boundary; use 64-bit or arbitrary precision where values can grow; treat large ids as strings in JSON; check for zero before dividing.

## Null, missing and empty

- **Symptoms:** `NullPointerException`/`TypeError` in production only; filters that silently match nothing; PATCH that wipes fields.
- **Detect:** code that doesn't distinguish "field absent", "field null" and "field empty"; `WHERE col = NULL` (always false in SQL); `NOT IN` with a NULL in the list; optional fields from external APIs treated as required.
- **Fix:** define semantics per field (especially for PATCH); validate and normalize at the boundary; use `IS NULL`; prefer `NOT EXISTS` over `NOT IN`; use the type system (optional types, strict null checks).

## Missing or partial validation

- **Symptoms:** bad data in the database that later crashes a job; one client can send values others can't.
- **Detect:** handlers that read fields straight from the body; validation only in the frontend; validation in one endpoint but not another that writes the same table; mass assignment of the whole body onto a model.
- **Fix:** a schema (Zod, Pydantic, JSON Schema, Bean Validation, etc.) at every entry point, including queue consumers and webhooks; allowlist the fields a client may set; back it with database constraints.

## Encoding and text

- **Symptoms:** mangled names (`JosÃ©`); emoji truncated; duplicate accounts that look identical; sort order wrong.
- **Detect:** non-UTF-8 connections or columns (MySQL `utf8` instead of `utf8mb4`); length limits in bytes versus characters; case-insensitive comparisons that ignore Unicode; unnormalized strings used as keys.
- **Fix:** UTF-8 everywhere; normalize (NFC) and case-fold identifiers like emails and usernames before storing and comparing; validate length in the unit the storage uses.

## Serialization and API contract drift

- **Symptoms:** a field silently missing for one client; enum value unknown to an older consumer; dates parsed differently.
- **Detect:** different date formats across endpoints; enums without an "unknown" path; renamed or removed fields with clients still using them.
- **Fix:** ISO 8601 with offset for times; tolerate unknown enum values and fields when reading; additive changes only, with versioning for breaking ones; contract tests between services.

## N+1 queries

- **Symptoms:** endpoint latency grows with result size; hundreds of near-identical queries per request in traces or query logs.
- **Detect:** a query inside a loop over results; lazy-loaded relations accessed in templates or serializers; GraphQL resolvers that query per field.
- **Fix:** eager load (`JOIN`, `include`, `select_related`/`prefetch_related`, `$lookup`), batch by ids (`WHERE id IN (...)`), DataLoader-style batching for GraphQL. Add a test or middleware that fails when a request exceeds a query budget.

## Unbounded queries and payloads

- **Symptoms:** fine in dev, out-of-memory or timeouts in production as data grows.
- **Detect:** list endpoints without a limit; `findAll()`; export endpoints that build the whole file in memory; reading whole request bodies with no size cap.
- **Fix:** enforce a maximum page size; stream large exports; cap request body sizes; paginate background jobs.

## Pagination bugs

- **Symptoms:** items skipped or repeated across pages; deep pages very slow.
- **Detect:** `OFFSET` pagination on data that changes while paging; ordering by a non-unique column; very large offsets.
- **Fix:** keyset (cursor) pagination ordered by a unique, indexed key (for example, `created_at, id`); always include a unique tiebreaker in `ORDER BY`.

## Missing indexes for new access paths

- **Symptoms:** a new filter or sort is slow only in production; table scans in the query plan.
- **Detect:** new `WHERE`, `JOIN` or `ORDER BY` columns in the diff with no matching index or migration; functions on indexed columns (`WHERE lower(email) = ?`).
- **Fix:** add the index (online/concurrently on big tables) or an expression index; check the plan with `EXPLAIN` on production-like data.

## ORM surprises

- **Symptoms:** full-object saves overwriting concurrent changes; huge memory use; unexpected queries.
- **Detect:** `save()` of a whole entity after partial changes; loading entire entities to read one field; implicit transactions or autocommit assumptions; cascades that delete more than expected.
- **Fix:** update only changed columns; select only needed columns; make transaction boundaries explicit; review cascade settings on relations.

## Business-logic edge cases

- **Symptoms:** discounts stacking beyond 100%; refunds larger than charges; state transitions that skip steps.
- **Detect:** status fields changed from many places; no allowed-transition table; arithmetic on prices without bounds.
- **Fix:** an explicit state machine (allowed transitions in one place, enforced on write); invariants checked in the domain layer and, where possible, by constraints.
