# Design process: requirements, sizing, options, ADRs

## Quality attributes with numbers

Turn vague goals into testable ones. Ask, or state as assumptions the user can correct:

| Attribute | Question | Example target |
| --- | --- | --- |
| Load | Peak requests per second? Peak concurrent users? | 2,000 rps peak, 10× normal |
| Latency | p50 / p99 for the key operations? | p99 < 300 ms for checkout API |
| Availability | Allowed downtime per month? | 99.9% = about 43 minutes/month |
| Durability | Can any acknowledged write be lost? | zero loss of paid orders |
| Consistency | Must reads see the latest write? Where is stale OK? | balance: strong; feed: seconds stale is fine |
| Data | Size today, growth per month, retention? | 200 GB, +20 GB/month, 7-year retention |
| Recovery | Recovery time and recovery point objectives? | RTO 1 h, RPO 5 min |
| Compliance | PII, payments, health data, residency? | PCI scope minimized; EU data in EU |
| Team | How many engineers, how many teams, on-call? | one team of 6 |
| Cost | Monthly budget ceiling? | under $3k/month at launch |

## Back-of-the-envelope sizing

Do the arithmetic before choosing technology. It often removes whole options.

- **Requests:** daily active users × actions per user per day ÷ 86,400 = average rps; multiply by a peak factor (3 to 10).
- **Storage:** records per day × bytes per record × retention days; add indexes (often 1× to 2× the data) and replicas.
- **Bandwidth:** rps × average response size.
- **Compute:** rps × CPU ms per request ÷ 1,000 = cores busy; keep headroom (aim for under 60% at peak).
- **Useful facts:** a single well-indexed relational database on a modern instance handles thousands of simple queries per second; one node of a cache handles tens of thousands of operations per second; most products never outgrow one primary database with read replicas.

If the numbers fit on one box with room to spare, the architecture should be simple.

## Generating and comparing options

For each significant decision, write at least two real options (one is usually "the simplest thing"). Compare them on the attributes that matter for this system, not on a generic list.

| Criterion | Option A: modular monolith + Postgres | Option B: 4 services + Kafka |
| --- | --- | --- |
| Meets p99 latency | yes | yes |
| Team of 6 can run it | yes | strained |
| Independent scaling of search | via read replica + separate worker | yes |
| Cost at launch | low | 3× |
| Reversibility | can extract services later | hard to merge back |

Prefer the option that is **reversible** when the requirements are uncertain.

## Architecture decision records (ADR)

Keep ADRs in the repo (`docs/adr/0007-use-outbox-for-order-events.md`), numbered, never edited after acceptance except to mark them superseded.

```
# 7. Publish order events through a transactional outbox

Status: Accepted (2026-12-14). Supersedes: none.

## Context
Orders are written to Postgres; billing and email consume order events.
Today we publish to the queue after commit, and events are lost when the process crashes in between.

## Decision
Write events to an `outbox` table in the same transaction as the order.
A relay publishes unsent rows and marks them sent. Consumers dedupe on event id.

## Consequences
+ No lost or phantom events.
+ Events can be replayed from the table.
- One more table and one more process to run and monitor.
- Delivery is at least once; every consumer must be idempotent.

## Alternatives considered
- Publish after commit (current): loses events on crash.
- Change data capture from the WAL: more infrastructure than we need at this scale.
```

Write an ADR for: choice of data store, service boundaries, sync versus async integration, consistency model, authentication model, hosting platform, and anything expensive to reverse.

## Design doc checklist

- Problem and goals; explicit non-goals.
- Quality attributes with numbers.
- Component diagram and the two or three most important flows (sequence diagrams for anything async or multi-step).
- Data ownership table: entity → owning module/service → store.
- API and event contracts for new interfaces.
- Failure modes per dependency and per multi-step flow.
- Security: authentication, authorization model, sensitive data, trust boundaries.
- Observability: what is logged, measured, traced; the SLOs.
- Deployment and migration plan, including rollback.
- Cost estimate.
- Options considered and why rejected.
- Open questions.

## Evolving an existing system

- Change the architecture in small, reversible steps behind stable interfaces.
- To replace a component, use the strangler approach: put a facade in front, route a slice of traffic to the new implementation, grow the slice, remove the old one.
- To split a module into a service: first make the module boundary clean inside the monolith (no shared tables, calls through an interface), then move it out. If you can't make the boundary clean in-process, a network will not help.
