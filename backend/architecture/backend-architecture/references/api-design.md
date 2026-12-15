# API design: REST, GraphQL, gRPC, events and webhooks

## Choosing a style

| Style | Good for | Watch out for |
| --- | --- | --- |
| REST over HTTP + JSON | Public and partner APIs, CRUD-shaped resources, cacheable reads | Chatty clients, over/under-fetching |
| GraphQL | Many client types needing different shapes of one graph | N+1 in resolvers, query cost limits, caching, authorization per field |
| gRPC | Internal service-to-service calls, streaming, strict contracts | Browser support needs a proxy; harder to debug by hand |
| Events (queue / log) | "Something happened" notifications, decoupled consumers, async workflows | Eventual consistency, ordering, schema evolution, at-least-once delivery |
| Webhooks | Notifying external systems | Delivery retries, signing, consumer downtime |

Pick one default per audience (for example, REST for public, gRPC or REST internally, events between bounded contexts) and stay consistent.

## REST resource design

- Resources are nouns (`/orders/{id}/lines`), plural, hierarchical only one or two levels deep.
- Methods carry meaning: `GET` safe, `PUT` and `DELETE` idempotent, `POST` creates or performs actions, `PATCH` partial update with defined semantics for null versus absent.
- Actions that aren't CRUD: a sub-resource (`POST /orders/{id}/cancellation`) or a clearly named action endpoint, used consistently.
- Status codes: `201` with `Location` on create; `202` for accepted async work with a status URL; `204` for empty success; `400`/`422` validation; `401` unauthenticated; `403` forbidden; `404` not found (also for resources the caller may not know exist); `409` conflict; `412` precondition failed for optimistic concurrency; `429` rate limited with `Retry-After`; `5xx` only for server faults.
- One error format everywhere, for example RFC 9457 problem details: `type`, `title`, `status`, `detail`, plus a stable machine-readable `code`, field-level errors and a request id.
- Pagination: cursor-based (`?cursor=...&limit=50`, response includes `next_cursor`) for anything that can grow; enforce a maximum limit.
- Filtering and sorting: explicit allowlisted parameters; never pass raw query fragments through.
- Concurrency: `ETag` + `If-Match` (or a `version` field) for updates that might conflict.
- Idempotency: accept an `Idempotency-Key` header on non-idempotent creates and payment-like actions; store the key with the result.
- Long operations: return `202` and a job resource; let clients poll or subscribe.
- Dates in ISO 8601 with offset; money as integer minor units or decimal strings with a currency code; ids as strings.

## Versioning and evolution

- Additive changes are free: new endpoints, new optional fields, new enum values (clients must tolerate unknown ones).
- Breaking changes (removing or renaming fields, changing types or meaning, tightening validation) need a new version: URL (`/v2/`), header, or date-based versions (`API-Version: 2026-12-01`, a scheme Stripe popularized).
- Publish a deprecation policy: announce, add `Deprecation`/`Sunset` headers, measure usage, then remove.
- Keep the contract in a spec (OpenAPI, protobuf, GraphQL SDL, AsyncAPI) in the repo, reviewed like code, with contract tests or generated clients.

## GraphQL specifics

- Batch data loading in resolvers (DataLoader) to avoid N+1.
- Limit query depth, complexity and cost; disable introspection in production if the API is not public.
- Authorize in the resolver or domain layer per object and field, not only at the gateway.
- Use persisted queries for first-party clients.
- Mutations return the changed object and user-facing errors as typed results.

## gRPC specifics

- Set deadlines on every call and propagate them.
- Never reuse or renumber protobuf field numbers; mark removed fields `reserved`.
- Use standard status codes (`UNAVAILABLE` is retryable, `INVALID_ARGUMENT` is not).

## Events

- Name events as past-tense facts (`order.placed`), versioned (`order.placed.v1`).
- Choose between **thin** events (id + type; consumers fetch details) and **fat** events (full state snapshot). Fat events decouple consumers but leak more data; thin events cause read-back load.
- Every event carries: a unique id (for dedupe), the time it happened, the producer, the entity id and a version or sequence number.
- Partition by entity id when per-entity ordering matters.
- Treat schemas as contracts: register them, allow only compatible changes, and keep consumers tolerant of unknown fields.
- Delivery is at least once. Consumers are idempotent.

## Webhooks you send

- Sign every payload (HMAC with a per-endpoint secret and a timestamp, to prevent replay).
- Retry with backoff for a defined period; then mark the endpoint failing and notify.
- Include an event id for dedupe and let consumers fetch the latest state.
- Let consumers see delivery logs and replay events.
- Validate destination URLs to prevent your webhook sender being used for SSRF (block internal addresses).

## API review checklist

- [ ] Every endpoint has authentication and object-level authorization.
- [ ] Inputs validated by a schema; unknown fields rejected or ignored by policy.
- [ ] Consistent naming, casing, error format and status codes.
- [ ] List endpoints paginated with a max limit.
- [ ] Idempotency on creates and money movements.
- [ ] Rate limits per client on expensive endpoints.
- [ ] Contract in a spec file; breaking-change check in CI.
- [ ] Timeouts and retry guidance documented for clients.
- [ ] Responses don't leak internal fields (password hashes, internal ids, other tenants' data).
