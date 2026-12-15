# Sources and credits

`backend-architecture` merges ideas from the architecture skills and frameworks below, ranked by how much they shaped it. All text here is written fresh; no source file was copied.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | aws-well-architected-framework-review, wa-guardrails | AWS (aws-samples) | [github.com/aws-samples/sample-well-architected-skills-and-steering](https://github.com/aws-samples/sample-well-architected-skills-and-steering) | MIT-0 | e81835b |
| 2 | architecture-patterns, microservices-patterns, api-design-principles, saga-orchestration, cqrs-implementation, event-store-design | Seth Hobson (wshobson/agents) | [github.com/wshobson/agents](https://github.com/wshobson/agents/tree/main/plugins/backend-development/skills) | MIT | 36715e2 |
| 3 | Cloud design patterns and Azure Well-Architected Framework | Microsoft | [learn.microsoft.com/azure/architecture/patterns](https://learn.microsoft.com/en-us/azure/architecture/patterns) | Microsoft Learn docs; ideas only | n/a |
| 4 | Designing robust and predictable APIs with idempotency; API versioning approach | Stripe | [stripe.com/blog/idempotency](https://stripe.com/blog/idempotency) | Not open-licensed; ideas only | n/a |
| 5 | Site Reliability Engineering (cascading failures, best practices for production services) | Google | [sre.google/sre-book](https://sre.google/sre-book/addressing-cascading-failures/) | CC BY-NC-ND 4.0; ideas only | n/a |
| 6 | Timeouts, retries and backoff with jitter | AWS (Amazon Builders' Library) | [aws.amazon.com/builders-library](https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter) | Not open-licensed; ideas only | n/a |
| 7 | The Twelve-Factor App | Twelve-Factor project (originally Heroku) | [12factor.net](https://12factor.net/) | Open source; ideas only | n/a |
| 8 | workers-best-practices, durable-objects | Cloudflare | [github.com/cloudflare/skills](https://github.com/cloudflare/skills) | Apache-2.0 | a1a43d2 |
| 9 | frontend-design (plan-then-review-against-the-brief method) | Anthropic | [github.com/anthropics/skills](https://github.com/anthropics/skills) | Apache-2.0 | ideas only |
| 10 | RFC 9457 Problem Details for HTTP APIs | IETF | [rfc-editor.org/rfc/rfc9457](https://www.rfc-editor.org/rfc/rfc9457) | IETF Trust; referenced, not copied | n/a |

## What came from each

1. **AWS Well-Architected skills:** reviewing from code and IaC evidence rather than interviews; scoping the workload first; pillar-by-pillar coverage with a coverage audit; "no evidence" as its own verdict; Eisenhower-style prioritization of remediation; turning findings into preventive guardrails.
2. **wshobson/agents backend skills:** clean and hexagonal layering with in-memory adapters for tests; DDD building blocks; decomposition by business capability; saga orchestration versus choreography; when CQRS and event sourcing pay off; REST and GraphQL design rules and common pitfalls.
3. **Microsoft cloud design patterns:** the resilience pattern catalogue (retry, circuit breaker, bulkhead, queue-based load leveling, compensating transaction, strangler fig) and pillar framing.
4. **Stripe:** idempotency keys as part of API design; date-based API versioning; additive change as the default.
5. **Google SRE:** availability arithmetic, load shedding, deadline propagation, and practising failure.
6. **AWS Builders' Library:** timeout and retry discipline as an architectural concern.
7. **Twelve-Factor:** config in the environment, stateless processes, disposability, logs as streams, dev/prod parity.
8. **Cloudflare:** placing compute near the data it talks to; module-level state as a design smell; platform bindings over network calls.
9. **Anthropic, frontend-design:** write a short plan first and check it against the brief before building; call out choices that would look the same for any project.
10. **RFC 9457:** one standard error format for HTTP APIs.

## Where the sources disagreed

- **Microservices as a default.** Several published agent skills start from microservices. AWS, Google and most practitioners recommend starting simple. This skill defaults to a modular monolith and lists the concrete forces that justify a split.
- **Event sourcing.** Some skills present it as a general pattern; this skill treats it as a specialist tool with real long-term costs, and prefers an audit table plus outbox for most systems.
