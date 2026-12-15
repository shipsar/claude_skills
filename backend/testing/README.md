# Testing skills for backends

| Skill | What it does |
| --- | --- |
| [`backend-testing`](backend-testing/SKILL.md) | Write, fix and review tests for services, APIs, workers and jobs in any language: a test plan by risk, unit tests for domain logic, integration tests against real dependencies with Testcontainers, API tests (auth matrix, validation, pagination, idempotency), Pact contract tests and can-i-deploy, queues, jobs, webhooks, retries and fault injection, and k6 performance tests with thresholds. Built from testing guides and skills published by Microsoft, PactFlow, Grafana Labs, Docker and Testcontainers and others ([sources](backend-testing/SOURCES.md)). |

## Install

```bash
# for every project on this machine
cp -r backend/testing/backend-testing ~/.claude/skills/

# or for one project
cp -r backend/testing/backend-testing <your-service>/.claude/skills/
```

Then ask Claude, for example "Add tests for the invoices API", "Set up Testcontainers for our repository tests", "Add Pact contract tests between the web app and orders API" or "Write a k6 load test for checkout at 200 requests a second".

For test strategy, TDD and flaky test policy across stacks, pair it with [`testing/qa/testing-qa`](../../testing/qa/testing-qa/SKILL.md). For migrations, constraints and row-level security, add [`database/testing/database-testing`](../../database/testing/database-testing/SKILL.md).

## Layout

```
backend-testing/
  SKILL.md                          workflow, levels, rules, output format
  SOURCES.md                        ranked sources, links, licenses, what came from each
  references/
    test-plan-and-levels.md         levels, risk-based test plan, choosing a level, CI pipeline
    unit-and-domain.md              test doubles, time and randomness, table and property tests
    integration-real-deps.md        Testcontainers rules and examples, isolation, speed, queues, third parties
    api-tests.md                    per-endpoint checklist, auth matrix, pagination, idempotency, gRPC
    contract-tests.md               Pact consumer and provider, can-i-deploy, message contracts
    async-jobs-and-resilience.md    polling for outcomes, queues, jobs, webhooks, retries, fault injection
    performance-tests.md            k6 scripts, thresholds, workload models, validation, CI
    review-checklist.md             PR and suite review checklist, grep checks
```
