# Backend review checklist

Walk every section for every file. Skip what doesn't apply.

## Correctness

- [ ] Does the code do what the description says? Every branch?
- [ ] Edge cases: empty, null/missing, zero, negative, very large, duplicates, unicode, time zone boundaries.
- [ ] Off-by-one, wrong comparison, inverted condition, wrong default.
- [ ] Return values and errors from every call are checked.
- [ ] State transitions are valid; no way to skip a required step.
- [ ] Behaviour unchanged for existing callers unless intended.

## Error handling

- [ ] No swallowed exceptions; catches are narrow and purposeful.
- [ ] Errors wrapped with context and cause; logged once at the boundary.
- [ ] Correct status codes / error types for callers; no internal details leaked to clients.
- [ ] Cleanup (connections, files, locks) runs on error paths.
- [ ] Partial failure leaves consistent state, or is recoverable.

## Concurrency and consistency

- [ ] Read-modify-write protected (atomic update, version check, lock or constraint).
- [ ] Transactions wrap exactly the work that must be atomic; no network calls inside.
- [ ] Handlers, consumers and webhooks idempotent; duplicates harmless.
- [ ] No shared mutable state across requests; async work awaited or tracked.

## Data and migrations

- [ ] Migrations backwards compatible with the currently deployed code (expand and contract).
- [ ] Large-table changes online/concurrent; backfills batched and separate.
- [ ] Constraints (unique, foreign key, not null, check) back up application rules.
- [ ] Indexes exist for new query patterns.
- [ ] Money and time types correct (integer minor units or decimal; zone-aware instants).
- [ ] No accidental data deletion or overwrite (cascades, full-object saves).

## API and contract

- [ ] Breaking changes to APIs, events, config or shared libraries are versioned or coordinated.
- [ ] Input validated with a schema at the boundary; only allowlisted fields accepted.
- [ ] Pagination with max limit on list endpoints.
- [ ] Consistent naming, errors and status codes with the rest of the API.
- [ ] Spec (OpenAPI, protobuf, schema) updated with the code.

## Performance

- [ ] No queries or remote calls inside loops (N+1); batching where possible.
- [ ] No unbounded reads, loops or memory growth on user-controlled sizes.
- [ ] Expensive work off the request path if it isn't needed for the response.
- [ ] Caching correct: keys include all inputs, invalidated on writes.
- [ ] Timeouts on outbound calls; retries bounded and only for idempotent operations.

## Security (flag, then deep-dive with `backend-security-audit`)

- [ ] Authentication on new endpoints; authorization checks the caller may act on this specific object.
- [ ] No string-built SQL, shell commands, templates or paths from user input.
- [ ] Outbound requests to user-supplied URLs restricted (SSRF).
- [ ] No secrets in code, logs, errors or tests; sensitive data minimized.
- [ ] Removed or weakened checks justified.

## Observability

- [ ] Meaningful logs at key decisions and failures, with ids, without secrets or full personal data.
- [ ] Metrics or traces for new endpoints, jobs and dependencies.
- [ ] Errors reach error tracking with enough context to debug.
- [ ] New failure modes have an alert or appear on a dashboard if they matter.

## Design

- [ ] The code is in the right module/layer; business rules not in controllers or SQL.
- [ ] Dependencies point the right way; no new cycles.
- [ ] Abstractions earn their keep; no speculative generality.
- [ ] Follows existing patterns in the codebase, or explains why it diverges.
- [ ] Configuration over hardcoding where values vary by environment.

## Tests

- [ ] New behaviour and the bug being fixed have tests that would fail without the change.
- [ ] Failure paths and edge cases tested, not just the happy path.
- [ ] Integration tests for database queries, transactions and external contracts (real DB in a container where possible).
- [ ] Tests are deterministic: no sleeps, real clocks, network or order dependence.
- [ ] See `testing-standards.md` for quality of the tests themselves.

## Dependencies

- [ ] New dependency justified (not a few lines of code); maintained; license compatible; not a typosquat.
- [ ] Lockfile updated consistently; no unexpected transitive changes.
- [ ] Version upgrades: changelog read for breaking changes.

## Readability and documentation

- [ ] Names say what things are and do, in the domain's language.
- [ ] Functions do one thing at one level of abstraction; nesting shallow.
- [ ] Comments explain why, not what; no stale or misleading comments.
- [ ] Public interfaces, configs and runbooks documented where users of them need it.
- [ ] Dead code, debug prints and commented-out code removed.
