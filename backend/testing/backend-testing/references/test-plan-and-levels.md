# Test plan and levels for a backend

## Contents

1. Levels and what each one catches
2. Writing a test plan for a service or a change
3. Choosing the level: quick table
4. Suite shape and budgets
5. CI pipeline

## 1. Levels

| Level | Scope | Real | Faked | Catches |
| --- | --- | --- | --- | --- |
| Unit | A function, class or module of domain logic | Everything in-process | Nothing, or a clock and id generator | Wrong rules, edge cases, maths, state machines |
| Integration | Your code plus one real dependency (database, queue, cache, storage) | That dependency, in a container | Other services and third parties | SQL, transactions, serialisation, migrations applied, driver config |
| API (component) | The whole service through its public interface | The service and its own dependencies in containers | Other services (stub servers) and third parties | Routing, auth, validation, error mapping, wiring |
| Contract | The agreement between a consumer and a provider | Each side's own code | The other side, replaced by the contract | Breaking changes between services before deploy |
| End-to-end | Several services together in an environment | Everything | Little | Deployment and configuration problems; keep very few |
| Performance | The service under load | A production-like environment | Third parties (stubbed with realistic latency) | Latency, throughput limits, leaks, saturation |
| Fault injection | The service while dependencies fail or slow down | Service plus injected faults | n/a | Missing timeouts, retry storms, bad fallbacks |

The Microsoft Code With Engineering Playbook frames this as: unit tests prove each piece, integration tests prove the pieces work together, contract tests replace most of the cross-service e2e tests, and e2e tests check a few complete journeys.

## 2. Writing a test plan

For a new service or a large change, write a short plan before writing tests:

```
## Scope
What is changing; entry points and dependencies touched.

## Risks (highest first)
1. Charging a customer twice on retry  -> API test with repeated idempotency key; integration test of the unique constraint
2. Tenant A can read tenant B's invoices -> API tests for every invoice route with a second tenant's token
3. Event schema change breaks billing-worker -> message contract test

## Levels
Unit: pricing rules, proration, currency rounding
Integration: InvoiceRepository against PostgreSQL 16 container; outbox publisher against RabbitMQ container
API: /invoices routes, auth matrix, validation, pagination
Contract: web-app -> invoices API (Pact consumer in web-app; verification here)
Performance: GET /invoices p95 < 300 ms at 200 req/s, error rate < 1%

## Out of scope and why
## Test data and environments
## Exit criteria
```

## 3. Choosing the level

| Code | Level |
| --- | --- |
| Pricing, permissions logic, validation rules, state machines, parsers | Unit |
| Repository or DAO, raw SQL, ORM queries with filters, transactions, locking | Integration with the real engine |
| Message publishing and consuming, outbox, serialisation | Integration with a real broker, plus message contract |
| Cache-aside logic, TTLs, invalidation | Integration with real Redis or Memcached |
| HTTP or gRPC handlers, middleware, auth, error mapping | API tests against the running service |
| Calls to another team's service | Contract test (consumer side), plus a stub server in API tests |
| Calls to third-party APIs | Stub server (WireMock, MSW, `responses`, `nock`, `httptest`) with recorded realistic responses; a separate sandbox job if needed |
| Scheduled jobs | Unit test the job body; integration test with a controllable clock |
| Throughput, latency, memory under load | k6 performance tests |
| Timeouts, retries, circuit breakers, fallbacks | Fault injection in integration or API tests |

## 4. Suite shape and budgets

- Most tests are unit and integration. API tests cover every route's main cases. Contract tests cover every consumer relationship. E2E: a handful of journeys.
- Budgets that keep a suite useful: unit suite in seconds; whole PR pipeline in under about 15 minutes; any test over a few seconds gets a reason.
- Track flaky tests as bugs with owners; see `testing-qa`.

## 5. CI pipeline

| Stage | Runs | When |
| --- | --- | --- |
| Lint, type check, unit | Every push | Fails fast |
| Integration and API (containers) | Every PR | Docker available on the runner |
| Contract: consumer publishes pacts; provider verifies | Every PR and main build | Publishing only from CI |
| can-i-deploy | Before each deploy | Blocks deploys that would break a consumer |
| Smoke after deploy | Each environment | A few read-only checks with a real token |
| Performance | Nightly and before risky releases | Against a production-like environment |
| Soak and fault injection | Scheduled | With alerts on regressions |
