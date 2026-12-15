# Architecture skills for backends

| Skill | What it does |
| --- | --- |
| [`backend-architecture`](backend-architecture/SKILL.md) | Design, evolve and review backend architecture like a principal engineer: requirements and sizing, modular monolith or services, clean and hexagonal layers, domain boundaries, API design, data ownership and consistency, sagas, CQRS, resilience and ADRs. Merged from ten sources by AWS, Microsoft, Stripe, Google, Cloudflare, Anthropic, the IETF and others ([sources](backend-architecture/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r backend/architecture/backend-architecture ~/.claude/skills/

# or for one project
cp -r backend/architecture/backend-architecture <your-app>/.claude/skills/
```

Then ask Claude, for example "Design the backend for a multi-tenant booking app" or "Review the architecture of this repo and write an ADR for splitting out billing".

## Layout

```
backend-architecture/
  SKILL.md                    workflow, defaults, trade-off rules, non-negotiables
  SOURCES.md                  the ten sources, links, licenses, what came from each
  references/
    design-process.md         requirements, quality attributes, sizing, options, ADR template
    structure-patterns.md     layers, modules, domains, monolith versus services
    api-design.md             REST, GraphQL, gRPC, events, webhooks, errors, versioning
    data-and-consistency.md   data ownership, transactions, sagas, CQRS, event sourcing
    resilience-and-scale.md   timeouts, bulkheads, caching, scaling, multi-region
    review-checklist.md       architecture review checklist and output format
```
