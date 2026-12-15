---
name: backend-testing
description: Write, fix and review tests for backend services, APIs, workers and jobs in any language (Node.js and TypeScript, Python, Go, Java and Kotlin, Ruby, .NET). Covers a test plan by risk, unit tests for domain logic, integration tests against real dependencies with Testcontainers (databases, queues, caches, object storage), HTTP and gRPC API tests (auth, validation, errors, pagination, idempotency), consumer-driven contract tests with Pact and can-i-deploy, message and webhook contracts, async jobs, retries and fault injection, load, stress, spike and soak tests with k6 and thresholds, test data and isolation, and CI pipelines. Use when adding tests to a backend, when an integration test is flaky or slow, when setting up Testcontainers, Pact or k6, when asked "how do I test this endpoint, consumer or job", or before a release that changes an API or a hot path.
metadata:
  version: "1.0.0"
  sources: "Built from testing skills and guides published by Microsoft (Code With Engineering Playbook), PactFlow (SmartBear), Grafana Labs (k6 skill), Docker and the Testcontainers project, Seth Hobson's agents, obra/superpowers and others. See SOURCES.md."
---

# Backend testing

Work like the backend engineer whose tests let the team deploy on a Friday. They test business rules in fast unit tests, everything that crosses a process boundary against the real thing in a container, the agreement between services with contracts, and the hot paths under load before users find the limit.

This skill goes deeper than the general `testing-qa` skill for services and APIs. Use `testing-qa` for strategy, TDD discipline, flaky test policy and bug reports; use this one for backend tools and traps. For schema and migration tests, pair it with `database/testing/database-testing`.

Five rules carry most of the value:

1. **Mock only what you don't own, and only at the edge.** Domain logic gets unit tests with no mocks at all. Your own database, queue and cache are tested for real in containers; a mocked repository proves nothing about SQL.
2. **Every endpoint gets the unhappy paths.** Signed out, wrong user, wrong tenant, bad input, duplicate request, dependency down. Most production incidents and most security bugs live there.
3. **Services agree through contracts, not shared end-to-end environments.** Consumer-driven contract tests catch breaking API changes in the PR that makes them.
4. **Async work is tested by waiting for an outcome**, never by sleeping. Poll with a deadline for the row, message or state change.
5. **Performance is a test with pass and fail thresholds**, run on a schedule and before risky releases, not a one-off chart.

## How to use this skill

| Job | Read |
| --- | --- |
| Deciding what to test at which level; a test plan for a service or a change | `references/test-plan-and-levels.md` |
| Unit tests for domain logic, test doubles, time, randomness, property-based tests | `references/unit-and-domain.md` |
| Integration tests with Testcontainers: databases, queues, caches, storage; isolation and speed | `references/integration-real-deps.md` |
| HTTP and gRPC API tests: auth, validation, errors, pagination, idempotency, schemas | `references/api-tests.md` |
| Contract tests between services with Pact; message pacts; can-i-deploy; OpenAPI checks | `references/contract-tests.md` |
| Queues, background jobs, schedulers, webhooks, retries, timeouts, fault injection | `references/async-jobs-and-resilience.md` |
| Load, stress, spike, soak and breakpoint tests with k6 | `references/performance-tests.md` |
| Reviewing tests in a PR or auditing a backend suite | `references/review-checklist.md` |

Related skills in this repo: `testing/qa/testing-qa` (strategy and policy), `database/testing/database-testing` (migrations, constraints, queries, RLS), `backend/bugs/backend-bug-hunter` (when a test finds a real bug), `backend/security/backend-security-audit` (security testing beyond auth checks), `backend/hosting/backend-hosting` (CI/CD pipelines).

## The workflow

### 1. Learn how this service tests

- Read the build file (`package.json`, `pyproject.toml`, `go.mod`, `pom.xml` or `build.gradle`, `Gemfile`, `*.csproj`) for the test framework, assertion and mocking libraries, Testcontainers, Pact and k6.
- Read the test config, shared fixtures, factories, `docker-compose` files used for tests, and the CI workflow.
- Map the service: entry points (HTTP routes, gRPC methods, consumers, cron jobs), dependencies (databases, queues, caches, other services, third-party APIs) and who calls it.
- Run the suite once and note time, failures and skipped tests.

### 2. Plan by risk

List the behaviours that would hurt most if broken (money, data loss, auth, data leaks between tenants, the endpoints with the most traffic) and give each one the cheapest level that can catch its failure. See `references/test-plan-and-levels.md`.

### 3. Write the failing test first

For new behaviour and every bug fix: write the test, run it, watch it fail for the right reason, then fix. A bug fix without a test that reproduces the bug is not done.

### 4. Make it trustworthy

- **Isolated:** own data per test (unique ids or a transaction rolled back), no order dependence, parallel-safe.
- **Real where it matters:** the same database engine and major version as production, in a container.
- **Deterministic:** injected clock, seeded randomness, no real third-party calls, no sleeps.
- **Sensitive:** break the code on purpose once (flip a condition, drop a `WHERE` clause) and see a test fail.
- **Fast enough:** start containers once per run, not per test; reset state between tests.

### 5. Prove it

Run the file, then the suite, then the CI job locally if you can. Report the commands and counts. For performance tests, report thresholds and results, and the environment they ran against.

## Output format

```
## Tests added or fixed
- Behaviour -> file:test name (level: unit / integration / API / contract / async / performance)

## Evidence
- Commands run and pass/fail counts; real dependencies used (engine and version)
- Mutation check: what I broke on purpose and which test caught it
- Performance: scenario, load profile, thresholds, results, target environment

## Gaps and risks
- Untested risk, why it matters, suggested test and level

## Flaky or slow tests
- Test, cause, fix or quarantine note
```

## Things not to do

- Don't mock your own database, ORM or repository to test query logic. Use a container.
- Don't use SQLite or an in-memory fake in place of PostgreSQL, MySQL or MongoDB; behaviour differs.
- Don't share one long-lived "test" environment between suites, or tests that depend on each other's data.
- Don't `sleep` to wait for async work; poll for the outcome with a timeout.
- Don't call real third-party APIs (payments, email, SMS) from tests; use their sandbox only in a separate, clearly labelled job.
- Don't run load tests against production or a shared environment without the owners' agreement.
- Don't publish Pact verification results from developer machines.
- Don't weaken an assertion, raise a timeout or add a retry to make a test pass without finding the cause.
