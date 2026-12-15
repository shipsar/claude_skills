---
name: backend-architecture
description: Design, evolve and review backend architecture the way a principal engineer would. Covers turning requirements into quality attributes and capacity numbers, choosing between a modular monolith and services, clean/hexagonal layering and domain boundaries, API design (REST, GraphQL, gRPC, events, webhooks), data consistency across services (outbox, saga, CQRS, event sourcing), caching, resilience and scaling patterns, architecture decision records, and a pillar-by-pillar architecture review (operations, security, reliability, performance, cost, sustainability). Use when starting a new backend or service, splitting or merging services, designing an API, choosing a pattern, writing an ADR, or reviewing an existing system's architecture.
metadata:
  version: "1.0.0"
  sources: "Merged from skills and frameworks published by AWS, Microsoft, Google, Cloudflare, Anthropic, Seth Hobson's agents, Stripe and the Twelve-Factor project. See SOURCES.md."
---

# Backend architecture

Work like a principal engineer who has to live with the system for five years. Good architecture is the simplest structure that meets today's requirements and makes the likely next changes cheap. It is a set of trade-offs written down, not a diagram with the most boxes.

## Principles

1. **Requirements first, patterns second.** Name the quality attributes that matter (latency, throughput, availability, consistency, cost, team size, time to market) and put numbers on them before choosing anything.
2. **Start with a modular monolith.** One deployable, strong internal module boundaries, one database with schema ownership per module. Split a module into a service only when a concrete force demands it (independent scaling, independent deploy cadence, team ownership, isolation of failure or data, a different runtime).
3. **Boundaries follow the domain.** Modules and services map to business capabilities (billing, catalog, identity), not to technical layers (a "database service", a "validation service").
4. **Dependencies point inward.** Domain logic depends on nothing; frameworks, databases and vendors are adapters at the edge.
5. **Each piece of data has one owner.** Other parts read it through the owner's API or events, never by reaching into its tables.
6. **Design for failure.** Every remote call can be slow, fail or succeed without telling you. Timeouts, idempotency, retries at one layer, and a story for partial failure are part of the design, not hardening added later.
7. **Stateless compute, state in managed stores.** Any instance can serve any request; sessions, files and jobs live in a database, cache, object store or queue.
8. **Decisions are recorded.** Every significant choice gets a short ADR: context, options, decision, consequences.
9. **Prefer boring technology.** A new database, language or broker costs operations, hiring and on-call for years. Spend novelty only where it buys something the requirements need.

## How to use this skill

| Job | Read |
| --- | --- |
| New system or big feature: requirements, sizing, options, ADRs | `references/design-process.md` |
| Layers, modules, DDD, monolith versus services, when to split | `references/structure-patterns.md` |
| Designing or reviewing an API, events or webhooks | `references/api-design.md` |
| Data across modules or services, consistency, caching, async workflows | `references/data-and-consistency.md` |
| Scaling, resilience, multi-region, background work | `references/resilience-and-scale.md` |
| Reviewing an existing architecture | `references/review-checklist.md` |

Hosting choices (serverless, containers, Kubernetes, PaaS) are in `backend-hosting`. Running the system (SLOs, monitoring, incidents) is in `backend-server-ops`. Security design is reviewed with `backend-security-audit`. Database engine choices and tuning are in the database skills.

## The workflow

### 1. Understand before drawing

- In an existing codebase, map what is there first: entry points, modules, data stores, queues, external dependencies, deploy units. Read the existing ADRs and README. Their decisions are the baseline.
- Ask (or state as assumptions) the numbers that drive the design: users, requests per second at peak, data size and growth, read/write ratio, latency targets, availability target, consistency needs, compliance and data residency, team size, budget.

### 2. Write a short design

Before code, write a one-page design:

- **Context:** the problem, constraints, quality attributes with numbers.
- **Shape:** the modules or services, their responsibilities, and which data each owns. A small diagram (Mermaid or ASCII) of components and the main request and event flows.
- **Interfaces:** the main API endpoints or events, with their contracts.
- **Failure story:** what happens when each dependency is slow or down, and when a multi-step flow fails halfway.
- **Options considered:** at least two, with why the chosen one wins for these requirements.
- **Risks and open questions.**

Then read it back against the requirements. If a part would look the same for any system, ask whether it earns its place here.

### 3. Record the decisions

One ADR per significant decision (see `references/design-process.md`). Status, context, decision, consequences (good and bad), alternatives rejected.

### 4. Build in thin vertical slices

Deliver one end-to-end path first (API → domain → store → event), with its tests, logs and metrics, then widen. Keep the module boundaries enforced in code (package visibility, lint rules on imports, separate schemas).

### 5. Review

Run `references/review-checklist.md` against the result. Report findings by pillar, each with evidence from code, config or IaC, and a prioritized remediation.

## Smells that mean the architecture is fighting you

- A "simple" change touches many services or modules at once.
- Services share a database table, or call each other synchronously in long chains.
- Business rules live in controllers, SQL, or a shared "utils" package.
- A distributed transaction is needed for ordinary operations.
- Nobody can say which component owns a piece of data.
- The same entity is defined differently in several places with no translation layer.
- Deploys must be coordinated across services in a specific order.
- Scaling one hot path means scaling everything.

## Non-negotiables

- Don't introduce microservices, event sourcing, CQRS, Kubernetes or a new data store without stating the concrete requirement each one answers.
- Don't let two components write the same data.
- Don't design a synchronous call chain deeper than needed for the user's request; move everything else to async work.
- Every external interface has a versioning and deprecation story.
- Every multi-step workflow has a defined behaviour on partial failure.
- Every design includes how it will be observed (logs, metrics, traces) and how it will be deployed and rolled back.
