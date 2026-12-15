# Code quality skills for backends

| Skill | What it does |
| --- | --- |
| [`senior-code-review`](senior-code-review/SKILL.md) | Review and raise backend code quality like a senior or staff engineer: context and blast radius, a backend checklist (correctness, design, errors, concurrency, data and migrations, API compatibility, security, performance, tests), labelled and confidence-filtered comments, and simplification that keeps behaviour. Merged from eight sources by Google, Anthropic, Sentry, Trail of Bits and others ([sources](senior-code-review/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r backend/code-quality/senior-code-review ~/.claude/skills/

# or for one project
cp -r backend/code-quality/senior-code-review <your-app>/.claude/skills/
```

Then ask Claude, for example "Review my PR like a senior backend engineer" or "Do a code quality review of src/orders and tell me what to fix first".

## Layout

```
senior-code-review/
  SKILL.md                 priority order, severity labels, confidence filter, output format, tone
  SOURCES.md               the eight sources, links, licenses, what came from each
  references/
    review-process.md      context, history, blast radius, review passes
    backend-checklist.md   the backend quality checklist
    code-health.md         naming, structure, complexity, simplification
    testing-standards.md   what good backend tests look like
```
