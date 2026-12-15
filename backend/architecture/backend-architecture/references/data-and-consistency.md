# Data ownership, consistency and async workflows

Engine-level choices and tuning (Postgres, MySQL, MongoDB) belong to the database skills. This file is about how data is owned and kept consistent across modules and services.

## Ownership

- Every entity has exactly one owning module or service. Only the owner writes it.
- Others get it by calling the owner's API, consuming its events, or reading a replicated read model they own.
- Write the ownership table into the design doc: entity → owner → store → who consumes it and how.

## Consistency choices

| Need | Pattern |
| --- | --- |
| Invariant inside one aggregate (order total equals sum of lines) | One transaction in one database |
| Unique across the system (email, username) | Unique constraint in the owner's store |
| React to a change in another context (send email on order placed) | Domain event via outbox, idempotent consumer |
| Multi-step business process across services (reserve stock, take payment, ship) | Saga with compensations, persisted state machine |
| Fast reads of data owned elsewhere | Local read model (projection) fed by events, accepted as eventually consistent |
| Audit trail or rebuilding past state | Append-only event log or audit table; full event sourcing only if the domain needs it |

Say explicitly which reads may be stale and by how much. "Eventually" needs a number.

## Transactional outbox

The default way to change data and publish an event reliably:

1. In one database transaction, write the business change and a row in `outbox` (event id, type, payload, created at).
2. A relay (polling or change-data-capture) publishes unsent rows to the broker and marks them sent.
3. Consumers dedupe on event id (inbox table or unique constraint) and apply the effect idempotently.

The relay may publish a row twice; that's fine because consumers dedupe. Monitor outbox lag.

## Sagas

A saga is a sequence of local transactions, each in one service, where a failure triggers compensating actions for the steps already done.

- **Orchestrated:** one coordinator holds the state machine and tells each participant what to do. Easier to see and change. Prefer this for flows with more than three steps.
- **Choreographed:** each service reacts to events and emits its own. Fewer moving parts for two or three steps; hard to follow beyond that.

Rules:

- Persist saga state; resume after crashes.
- Every step and every compensation is idempotent and retryable.
- Compensation is a business action (refund, release reservation), not a database rollback. Some steps can't be undone (email sent): put them last or design around them.
- Give each step a timeout and decide what happens when it fires.
- Durable workflow engines (Temporal, AWS Step Functions, Cloudflare Workflows and similar) give you persistence, retries and timers; use one when you have many long-running flows.

## CQRS

Separate the model that handles writes (commands, invariants) from the models that serve reads (denormalized views).

- Use it when read and write shapes or loads differ a lot (complex search and dashboards over a transactional core).
- The read side is updated from events or change-data-capture, so it lags. The UI must cope (show the user their own write optimistically, or read from the write side right after writing).
- Don't use it for plain CRUD; it doubles the code and adds lag for no gain.

## Event sourcing

Store the sequence of events as the source of truth and derive state by replaying them.

- Fits domains where history is the product (ledgers, audit-heavy workflows, collaborative editing) or where "what was the state on date X" is routine.
- Costs: event schema evolution forever, snapshots for long streams, projections to rebuild, harder ad-hoc queries, GDPR deletion needs a plan (crypto-shredding or separate PII storage).
- Most systems are better served by a normal database plus an audit table and an outbox.

## Caching tiers

| Tier | Use for | Invalidation |
| --- | --- | --- |
| HTTP / CDN | Public, cacheable GET responses, static assets | `Cache-Control`, `ETag`, purge on publish |
| Shared cache (Redis, Memcached) | Expensive reads, sessions, rate-limit counters, computed views | TTL + explicit delete on write, versioned keys |
| In-process | Tiny, hot, rarely changing data (config, feature flags) | Short TTL, bounded size |

Rules: cache keys include every input that changes the output (tenant, user, locale, permissions); never put personalized data in a shared HTTP cache; protect hot keys from stampedes (single flight, jittered TTL, stale-while-revalidate); treat the cache as disposable (the system must be correct, if slower, with it empty).

## Background work

- Anything not needed to answer the user goes to a queue or job system: emails, webhooks, image processing, reports, third-party syncs.
- Jobs are idempotent, carry a version of their input, have timeouts, bounded retries and a dead-letter destination.
- Expose job status if the user waits for the result (`202 Accepted` + status resource).
- Schedule recurring work with a single scheduler and a lock, in an explicit time zone.

## Multi-tenancy

| Model | Isolation | Cost | Notes |
| --- | --- | --- | --- |
| Shared tables with `tenant_id` | Lowest | Lowest | Enforce tenant filter centrally (row-level security, repository base class, query scoping); test cross-tenant access |
| Schema per tenant | Medium | Medium | Migrations run per schema |
| Database per tenant | Highest | Highest | Noisy-neighbour safe; good for large or regulated tenants |

Whatever the model, the tenant id comes from the authenticated identity, never from a request parameter the client can change.

## Data lifecycle

- Retention per data class, with automatic deletion or archival.
- Personal data: know where it lives (including logs, caches, backups, analytics), support export and deletion.
- Backups: automated, encrypted, tested by restoring on a schedule; RPO and RTO verified, not assumed.
