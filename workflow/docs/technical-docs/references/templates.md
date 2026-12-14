# Templates

Adapt to the project. Delete sections that don't apply rather than leaving them empty.

## Contents

1. README
2. CONTRIBUTING
3. How-to guide
4. API reference entry
5. Architecture Decision Record
6. Design doc
7. Runbook
8. Changelog entry
9. Code comments and docstrings

## 1. README

```markdown
# Project name

One sentence: what it is and who it's for.

A short paragraph on the problem it solves and what makes it different. A screenshot or GIF for apps.

## Quick start

Prerequisites: Node 22, pnpm 10, Docker.

    git clone https://github.com/org/project && cd project
    pnpm install
    cp .env.example .env      # fill in the values described below
    pnpm dev                  # opens http://localhost:3000

## Usage
The most common task, with a working example and its output.

## Configuration
| Variable | Required | Default | What it does |

## Development
How to run tests, lint and build. Link to CONTRIBUTING.md.

## Deployment
Where it runs and how it's released, or a link.

## Documentation
Links to the docs index, API reference, architecture.

## License
```

Test the quick start from a fresh clone. Most READMEs fail on a missing prerequisite or an undocumented environment variable.

## 2. CONTRIBUTING

Setup from scratch; project layout; how to run one test and all tests; coding conventions and tools that enforce them; branch, commit and PR conventions; how review works and how long it takes; how to report bugs and security issues (link `SECURITY.md`); code of conduct.

## 3. How-to guide

```markdown
# Rotate an API key without downtime

Use this when a key may be exposed or reaches its rotation date.

Before you start: admin access to the dashboard; the service's deploy permissions.

1. Create a second key in Settings > API keys. Copy it.
2. Add it as `API_KEY_NEXT` and deploy. The service accepts both keys.
3. Update every client to the new key. Check usage on the old key drops to zero.
4. Delete the old key, then rename `API_KEY_NEXT` to `API_KEY` and deploy.

If clients still use the old key after step 3: see "Find which client uses a key".
```

Title as the goal. Prerequisites up front. One action per step. Expected result where it helps. Troubleshooting for known failures.

## 4. API reference entry

```markdown
## Create a charge

`POST /v1/charges`

Creates a charge on a saved payment method. Idempotent when `Idempotency-Key` is sent.

### Headers
| Name | Required | Description |
| Idempotency-Key | Recommended | Unique per logical request; reused keys return the first response for 24 hours |

### Body
| Field | Type | Required | Description |
| amount | integer | yes | Amount in the smallest currency unit (cents) |
| currency | string | yes | ISO 4217 code, lowercase |

### Response 201
    { "id": "ch_123", "status": "succeeded", "amount": 4200, "currency": "usd" }

### Errors
| Status | Code | Meaning | What to do |
| 402 | card_declined | The bank declined | Ask for another payment method |
| 409 | idempotency_conflict | Same key, different body | Use a new key |
```

Generate from the OpenAPI or GraphQL schema where possible and add the prose (when to use it, examples, errors) in the schema descriptions.

## 5. Architecture Decision Record

Michael Nygard's format, numbered and immutable once accepted (supersede, don't edit):

```markdown
# 0007. Use PostgreSQL row-level security for tenant isolation

Date: 2026-12-14
Status: Accepted   (Proposed | Accepted | Deprecated | Superseded by 0012)

## Context
The forces at play: requirements, constraints, what's true today.

## Decision
What we will do, stated plainly.

## Options considered
- Option A: ... pros / cons
- Option B: ... pros / cons

## Consequences
What becomes easier, what becomes harder, what we now have to do.
```

Write an ADR for decisions that are expensive to reverse or that people will ask "why?" about: frameworks, databases, service boundaries, auth models, major dependencies.

## 6. Design doc

Problem and goals; non-goals; background; proposed design (diagrams, data model, APIs); alternatives considered and why not; risks, security and privacy; rollout and migration plan; testing and monitoring; open questions. Keep it short enough to be read before the review meeting.

## 7. Runbook

```markdown
# Alert: checkout error rate above 2%

What it means: more than 2% of checkout requests failed over 5 minutes.
Impact: customers can't pay.
Dashboards: <link>    Logs query: <saved query link>

## First 5 minutes
1. Check the status of the payment provider (link).
2. Check recent deploys; if one landed in the last hour, roll back: `<command>`.
3. Check database connections on the dashboard.

## Diagnosis
Symptom -> likely cause -> check -> fix, for the known failure modes.

## Escalation
Who to page and when. Who to tell (support, status page).
```

Every alert links to its runbook. Update the runbook after each incident.

## 8. Changelog entry

Follow Keep a Changelog groups (Added, Changed, Deprecated, Removed, Fixed, Security). One line per change, written for the person upgrading, with a PR or issue link. See `git-pr-workflow` for the release process.

## 9. Code comments and docstrings

- Comment **why**, constraints and surprises: "Retries are capped at 3 because the provider bans clients over 10 req/s".
- Don't restate the code ("increment i"). Rename instead.
- Public functions and APIs get docstrings: what it does, parameters and units, return value, errors raised, an example if not obvious.
- Mark workarounds with a link to the issue and the condition for removing them.
- Delete commented-out code; git remembers it.
- Keep comments next to the code they describe and update them in the same change.
