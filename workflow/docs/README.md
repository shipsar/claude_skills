# Documentation skills

| Skill | What it does |
| --- | --- |
| [`technical-docs`](technical-docs/SKILL.md) | Write, restructure and audit technical docs: Diataxis doc types, READMEs, CONTRIBUTING, API reference, ADRs, design docs, runbooks, changelogs, code comments, CLAUDE.md and AGENTS.md, diagrams as code, style rules, drift audits and docs in CI. Merged from eleven sources by Diataxis, Anthropic, Google, Addy Osmani, gstack and others ([sources](technical-docs/SOURCES.md)). |

## Install

```bash
cp -r workflow/docs/technical-docs ~/.claude/skills/
```

Then ask Claude, for example "Rewrite our README so a new developer is running in 10 minutes" or "Check the docs against what changed since the last release".
