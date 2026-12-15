# Sources and credits

`backend-testing` merges the testing skills and guides below, ranked by how much they shaped it. All text is written fresh in our own words; no source file was copied. Code examples are our own, written against the documented APIs.

Read on 15 December 2026 from the published repositories and pages. "How read" says whether the full source or only a listing was available.

## Ranked sources

| # | Source | Publisher | Link | License | How read |
| --- | --- | --- | --- | --- | --- |
| 1 | Code With Engineering Playbook, automated testing: unit, integration, consumer-driven contracts, e2e, performance, fault injection, synthetic monitoring | Microsoft | [github.com/microsoft/code-with-engineering-playbook](https://github.com/microsoft/code-with-engineering-playbook) (`docs/automated-testing`) | CC BY 4.0 | Full pages |
| 2 | PactFlow agent skills (`swagger-contract-testing`: PactFlow, pact-generator, pact-reviewer and related agents) | PactFlow, SmartBear | [github.com/pactflow/pactflow-agent-skills](https://github.com/pactflow/pactflow-agent-skills) | MIT | README and skill listing in full; Pact practices re-checked against [docs.pact.io](https://docs.pact.io/) |
| 3 | `k6` agent skill | Grafana Labs | [github.com/grafana/skills](https://github.com/grafana/skills) (`skills/grafana-k6/k6`) | Apache-2.0 | Full SKILL.md |
| 4 | Testcontainers best practices; Testcontainers for Node.js and Java docs | Docker (blog by Siva Katamreddy) and the Testcontainers project | [docker.com/blog/testcontainers-best-practices](https://www.docker.com/blog/testcontainers-best-practices/), [testcontainers.com](https://testcontainers.com/), [github.com/testcontainers/testcontainers-node](https://github.com/testcontainers/testcontainers-node) | Blog: ideas only; libraries MIT | Full blog post; READMEs and docs pages |
| 5 | `python-testing-patterns` and `javascript-testing-patterns` | Seth Hobson, wshobson/agents | [github.com/wshobson/agents](https://github.com/wshobson/agents) | MIT | Full SKILL.md files |
| 6 | `test-driven-development` and its testing anti-patterns | obra/superpowers | [github.com/obra/superpowers](https://github.com/obra/superpowers) | MIT | Full files |
| 7 | OWASP API Security Top 10:2023 (broken object-level authorisation) | OWASP | [owasp.org/API-Security](https://owasp.org/API-Security/) | CC BY-SA 4.0; ideas only | Already used by `backend-security-audit`; re-checked |
| 8 | Consumer-Driven Contracts | Ian Robinson, on martinfowler.com | [martinfowler.com/articles/consumerDrivenContracts.html](https://martinfowler.com/articles/consumerDrivenContracts.html) | Ideas only | Linked from source 1 |

## What came from each

1. **Microsoft playbook:** the levels and what each one is for; contract tests replacing most cross-service e2e tests; integration tests that use real dependencies; performance testing goals (validate a target, find limits, compare changes) and the need for a production-like environment; fault injection as steady state, hypothesis, injected fault and observed deviation, with blast-radius limits and the difference from chaos engineering.
2. **PactFlow:** test the real client code; matchers over exact values; no random data in pacts; provider states named as facts with set-up and tear-down; consumer version selectors for main branch, deployed or released and matching branch; pending pacts; publish verification results only from CI with version and branch; can-i-deploy and recorded deployments; message pacts through the domain-level handler; bi-directional contracts and Drift for OpenAPI providers.
3. **Grafana k6 skill:** the adapt, save, validate, review loop with a limit on fix attempts; `k6 inspect` for scenario scripts and a one-iteration run for simple ones; treating a threshold breach (exit code 99) in validation as acceptable; not over-building the script beyond the request; executors and thresholds.
4. **Docker and Testcontainers:** no fixed ports or container names; use the reported host and mapped port; copy files instead of bind mounts; pin images to the production version; wait strategies instead of sleeps; prefer modules; share containers across tests.
5. **wshobson:** pytest fixtures and parametrisation, property-based testing with Hypothesis, async tests, mocking at the boundary, and JavaScript test runners and supertest patterns.
6. **obra/superpowers:** watch the test fail first; don't test mock behaviour; no test-only methods in production code.
7. **OWASP:** object-level authorisation as the first thing to test on every route with an id.
8. **Robinson:** consumers state what they use, so providers know what they can change.

## Where the sources disagreed

- **In-memory fakes.** Some testing guides, including parts of the wshobson patterns, use SQLite or in-memory databases for speed. The Testcontainers guidance and our own experience favour the real engine. We allow in-memory fakes of a repository interface only for orchestration unit tests, never for tests of queries.
- **Where to run performance tests.** Microsoft's playbook encourages testing where it matters, including production with safe methods; most other guides say staging. We default to a production-like staging environment and allow production only with the owners' agreement, limits and a way to stop.
- **Contract tests or schema tests.** PactFlow offers both consumer-driven Pact and bi-directional contracts against an OpenAPI spec. We recommend consumer-driven contracts where teams can run them, and bi-directional contracts where a provider has many consumers and a trustworthy spec.
