# Structure: layers, modules, domains and services

## Layering inside a service

The rule that matters in every variant (clean, hexagonal / ports and adapters, onion): **source dependencies point inward.**

```
 adapters (HTTP, CLI, queue consumers, DB repositories, external API clients)
     │ depends on
 application (use cases: orchestrate a business operation, own the transaction)
     │ depends on
 domain (entities, value objects, rules, domain events; no framework imports)
```

- **Domain:** pure business rules and invariants. No ORM decorators, HTTP types or SDK imports. Testable without a database.
- **Application / use cases:** one class or function per operation (`PlaceOrder`, `RefundPayment`). Loads aggregates through repository interfaces (ports), calls domain logic, saves, emits events, defines the transaction boundary.
- **Adapters:** implement the ports: SQL repositories, HTTP controllers, message consumers, API clients. Translate external shapes to domain shapes at the edge.
- **Composition root:** one place wires adapters to ports (dependency injection, a factory or `main`).

Signs it's working: use-case tests run with in-memory adapters in milliseconds; swapping the email vendor touches one adapter; controllers are thin (parse, call use case, map result to response).

Common failures and fixes:

| Symptom | Fix |
| --- | --- |
| All logic in controllers or route handlers | Move it into use cases; controllers only translate. |
| ORM entities used as domain objects and API responses | Separate the persistence model, the domain model and the API DTOs where they differ; map at the edges. |
| Domain imports framework code | Invert: define an interface in the domain, implement it in an adapter. |
| Circular imports between layers | Something in an inner layer depends on an outer one; move the abstraction inward. |
| Validation errors raised deep inside | Validate shape at the edge; enforce invariants in value object constructors. |

Don't over-apply it. A small CRUD service can be route → service → repository. Add layers when business rules appear.

## Domain-driven design, the useful parts

- **Bounded context:** a part of the domain with its own consistent language and model. "Customer" in billing and "customer" in support can be different models. Each bounded context maps to one module or service and owns its data.
- **Ubiquitous language:** name code after the words the business uses in that context.
- **Aggregate:** a cluster of objects changed together under one invariant, with one root (an `Order` with its `OrderLines`). One transaction changes one aggregate. Reference other aggregates by id, not by object.
- **Domain events:** facts that happened (`OrderPlaced`), named in past tense, used to inform other contexts.
- **Anti-corruption layer:** a translation layer between your model and an external or legacy model, so their concepts don't leak into yours.
- **Context map:** a sketch of how contexts relate (who is upstream, who adapts to whom).

## Modular monolith

One deployable, many modules with enforced boundaries:

- each module has a public interface (a facade or service module) and private internals;
- modules don't read each other's tables (separate schemas or table prefixes with ownership);
- cross-module communication is through the public interface or in-process events;
- import rules are enforced by tooling (dependency-cruiser, ArchUnit, import-linter, Go internal packages, Nx boundaries).

This gives most of the design benefits of services with none of the network, deployment and data-consistency costs.

## When to split into services

Split a module out only when at least one of these is real, current and stated:

- **Independent scaling:** its load profile is very different (for example, CPU-heavy media processing).
- **Independent deployment:** a separate team needs to ship it on its own cadence.
- **Fault isolation:** its failures must not take down the core.
- **Different runtime or technology:** it genuinely needs another language or platform.
- **Security or compliance isolation:** for example, a payment card or PII vault with a reduced audit scope.

Costs you accept when splitting: network failures and latency, distributed data consistency, versioned contracts, more pipelines, more on-call surface, harder local development and debugging.

## Service decomposition

- Decompose by **business capability** or **subdomain**, never by technical layer or by entity CRUD ("UserService", "OrderService" each with every table's CRUD tends to become a distributed monolith).
- Each service owns its data store or schema. No shared tables.
- Prefer **coarse-grained** services owned by one team over many tiny ones.
- Keep synchronous dependencies shallow. If service A must call B, C and D synchronously for every request, A's availability is the product of theirs.
- Prefer asynchronous events for "tell others something happened"; use synchronous calls for "I need an answer now to serve this user".

## Distributed monolith warning signs

- Services must be deployed together.
- A shared library of domain models changes in lockstep across services.
- Services share a database.
- Most requests fan out synchronously across many services.

If you see these, either merge the services back into a modular monolith or fix the boundaries; don't add more infrastructure.

## Shared code

- Share technical libraries (logging, auth middleware, HTTP clients) freely, versioned.
- Don't share domain models between services. Share contracts (OpenAPI, protobuf, event schemas) and let each side generate or map its own types.
