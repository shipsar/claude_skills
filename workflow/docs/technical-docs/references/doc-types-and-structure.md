# Doc types and structure

## Contents

1. Diataxis: four kinds of documentation
2. Other document types engineers need
3. Structuring a docs folder or site
4. Choosing quickly

## 1. Diataxis: four kinds of documentation

Diataxis sorts documentation by what the reader needs at that moment:

| Type | Reader is | Purpose | Shape | Example |
| --- | --- | --- | --- | --- |
| **Tutorial** | Learning, new to it | A guaranteed first success | A lesson: do this, then this, see this result; no choices, no detours | "Build your first webhook in 10 minutes" |
| **How-to guide** | Working, has a goal | Get a specific task done | Numbered steps toward a goal, assumes basic knowledge, handles real-world variations | "Rotate an API key without downtime" |
| **Reference** | Working, looking something up | Accurate, complete facts | Structured like the thing it describes, consistent, dry, no teaching | API endpoints, CLI flags, config options, error codes |
| **Explanation** | Studying, wants to understand | Context and reasons | Discussion: why it works this way, trade-offs, history, alternatives | "How our idempotency keys work and why" |

Rules that follow:

- Keep each page to one type. A tutorial that stops to explain theory loses learners; a reference page that teaches is hard to scan.
- Link between types: the tutorial links to how-tos, the how-to links to reference entries, reference links to the explanation.
- Missing types show up as support questions: "how do I X?" means a missing how-to; "what does this option do?" means incomplete reference; "why does it do that?" means missing explanation.

## 2. Other document types engineers need

| Doc | Reader | Purpose |
| --- | --- | --- |
| README | Anyone landing on the repo | What it is, why it exists, how to start, where to go next |
| CONTRIBUTING | New contributors | How to set up, test, and get a change merged |
| Architecture Decision Record (ADR) | Future maintainers | One decision, its context, the options and the consequences |
| Design doc / RFC | Reviewers before building | A proposal for a significant change, open for feedback |
| Runbook | On-call engineer at 3am | What to do when a specific alert fires |
| Changelog | Upgraders and integrators | What changed between versions |
| Release notes | End users | What's new and what they need to do |
| Agent instructions (CLAUDE.md, AGENTS.md) | Coding agents | Commands, conventions and gotchas the code doesn't show |
| Code comments and docstrings | Readers of the code | Why, contracts and non-obvious constraints |

## 3. Structuring a docs folder or site

A layout that works for most projects:

```
README.md                  what, why, quick start, links
CONTRIBUTING.md            setup, tests, PR process
CHANGELOG.md
AGENTS.md / CLAUDE.md      agent instructions
docs/
  tutorials/               getting-started.md
  how-to/                  deploy.md, rotate-keys.md, ...
  reference/               api/ (generated), cli.md, config.md, errors.md
  explanation/             architecture.md, data-model.md, security-model.md
  adr/                     0001-record-architecture-decisions.md, ...
  runbooks/                high-error-rate.md, queue-backlog.md
```

- One entry point (README or docs index) that links to everything.
- Navigation by reader goal, not by team or code module.
- Stable URLs; redirect when moving pages.
- Search, if it's a site. Generated reference from code or schemas (OpenAPI, TypeDoc, Sphinx autodoc, rustdoc, godoc) so it can't drift.

## 4. Choosing quickly

- Someone new needs to get it running: **tutorial** (or the README quick start).
- Someone needs to do a known task: **how-to**.
- Someone needs exact facts: **reference**.
- Someone asks "why?": **explanation**, or an **ADR** if it's a single decision.
- A significant change is proposed: **design doc**.
- An alert can fire: **runbook**.
- A coding agent keeps making the same mistake: **a line in AGENTS.md/CLAUDE.md**, or a lint rule.
