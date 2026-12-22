# Reviewer skills

| Skill | What it does |
| --- | --- |
| [`full-stack-reviewer`](full-stack-reviewer/SKILL.md) | Detects the stack, runs every matching skill in this repo (security, bugs, code quality, architecture, hosting, ops, databases, UI/UX, copy, accessibility, SEO, tests, git, docs) and writes one prioritised report with severity, evidence, fix and a ship verdict. Includes a [master checklist](full-stack-reviewer/references/master-checklist.md) and a [stack detector](full-stack-reviewer/scripts/detect-stack.sh). |
| [`deep-code-audit`](deep-code-audit/SKILL.md) | Audits a whole repository in ten passes, including entry points against their peers, tenant isolation, lifecycle of access, silent failures, stated rules against code and LLM features. A separate verifier tries to disprove every finding ([sources](deep-code-audit/SOURCES.md)). |

## Agents

`deep-code-audit` uses these. They are read-only.

| Agent | What it does |
| --- | --- |
| [`security-researcher`](agents/security-researcher.md) | Finds places where someone can do or see something they should not |
| [`bug-researcher`](agents/bug-researcher.md) | Finds wrong results and lost work: races, partial failure, silent failures, calculations |
| [`architecture-researcher`](agents/architecture-researcher.md) | Finds structure that causes bugs: drifted duplicates, two owners for one fact, dead paths, missing tests |
| [`finding-verifier`](agents/finding-verifier.md) | Tries to prove each finding wrong before anyone acts on it |
