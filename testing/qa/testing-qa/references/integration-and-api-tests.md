# Integration, API and contract tests

## Contents

1. Use real dependencies where the bugs live
2. Databases in tests
3. Test data: factories, seeds and cleanup
4. HTTP API tests
5. External services
6. Contract tests between services
7. Queues, jobs and events
8. Checklist

## 1. Use real dependencies where the bugs live

Most backend bugs live at the seams: SQL that works on SQLite but not Postgres, a JSON field that serializes differently, a transaction that doesn't roll back, a migration that fails on real data. Test those seams with the real thing.

- Run the same database engine and major version as production.
- Start services with Testcontainers, Docker Compose or the CI system's service containers.
- Point the app at them through configuration, the same way production does.

## 2. Databases in tests

Isolation options, fastest first:

1. **Transaction per test, rolled back at the end.** Fast and clean. Doesn't work when the code under test commits itself, uses several connections, or needs to see committed data from another process.
2. **Unique data per test** (random tenant, user or prefix) on a shared database. Works with parallel tests and code that commits. Clean up by tenant, or drop the database at the end of the run.
3. **Truncate tables between tests.** Simple, slower; serialize the tests that share tables.
4. **Template database or snapshot** cloned per worker. Good for heavy seed data.

Also:

- Run migrations in tests the same way production does, from an empty database. A test suite that builds the schema from models hides broken migrations.
- Test migrations against a copy of realistic data volume when they rewrite tables.
- Test constraint violations, unique conflicts and concurrent writes on purpose: two transactions racing for the same row is a test you can write.
- Never point tests at a shared developer or production database.

## 3. Test data: factories, seeds and cleanup

- Factories build valid objects with sensible defaults and accept overrides: `makeUser({ role: 'admin' })`. Each test states only the fields it cares about.
- Avoid one giant shared fixture file; tests start depending on its accidental details.
- Seed only reference data that every test needs (countries, plans) and keep it versioned.
- Generate unique emails, slugs and IDs so parallel runs don't collide.
- Never copy production personal data into test fixtures. Use synthetic data.

## 4. HTTP API tests

Drive the API through its real HTTP layer (in-process app server or a running instance) and check:

- status codes, headers (content type, cache, CORS, security headers) and the response body against the schema;
- validation errors: missing, wrong type, too long, extra fields (mass assignment), and that the error format is consistent;
- authentication: no token, expired token, wrong signature;
- **authorization: user A cannot read or change user B's resource** (test every endpoint that takes an ID; this catches IDOR, the most common API vulnerability);
- pagination: first, middle, last and empty pages; stable ordering; limits enforced;
- idempotency: retrying a create with the same key does not create twice;
- rate limits and payload size limits;
- behaviour when a downstream dependency fails or is slow.

Validate responses against the OpenAPI or JSON Schema document so the spec and the code can't drift.

## 5. External services

- Don't call real third-party APIs in the normal test run: they are slow, flaky, rate-limited and may cost money.
- Stub them at the HTTP layer (MSW for JS, `responses`/`respx` for Python, WireMock, nock) using recorded real responses, including error responses.
- Keep a small, separately scheduled suite that calls the real sandbox APIs to detect when they change.
- Use the provider's official test mode and test cards for payments; never real cards.

## 6. Contract tests between services

When services are deployed separately, a breaking change in one can pass all its own tests and still break a consumer.

- **Consumer-driven contracts** (Pact): each consumer records the requests it makes and the responses it relies on; the provider's CI verifies it still satisfies every consumer's contract before deploy.
- **Schema-based**: the provider publishes an OpenAPI, GraphQL or Protobuf schema; CI checks every change for breaking differences (removed fields, changed types, new required inputs) with tools such as `oasdiff`, GraphQL Inspector or `buf breaking`.
- Events and messages need the same: version event schemas and check compatibility in CI.

## 7. Queues, jobs and events

- Run the worker in the test against a real or in-memory broker and wait for the effect, not for a fixed time.
- Test that handlers are idempotent: deliver the same message twice; the effect happens once.
- Test retries and the dead-letter path: a handler that always fails ends up in the dead-letter queue after the configured attempts.
- Test ordering assumptions explicitly, or remove them.
- For scheduled jobs, inject the clock and test runs at boundaries (midnight, month end, daylight saving).

## 8. Checklist

- [ ] Same database engine and version as production; schema built from migrations.
- [ ] Each test owns its data; parallel runs don't collide.
- [ ] Every endpoint taking an ID has a cross-user access test.
- [ ] Error responses and dependency failures are tested, not only success.
- [ ] Third-party calls are stubbed from recorded responses; a separate suite checks the real sandbox.
- [ ] Breaking API or event schema changes fail CI.
- [ ] Message handlers tested for duplicate delivery and failure.
