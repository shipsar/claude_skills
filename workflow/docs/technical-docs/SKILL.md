---
name: technical-docs
description: Write, restructure and audit technical documentation that people and agents actually use. Covers choosing the right kind of document with the Diataxis framework (tutorial, how-to guide, reference, explanation), READMEs that get someone running in minutes, API and SDK reference, architecture decision records (ADRs), design docs, runbooks, contributing guides, changelogs, code comments and docstrings, CLAUDE.md and AGENTS.md files for coding agents, diagrams as code, plain-language style rules, keeping docs true as code changes (docs drift audits, docs in CI), and a review checklist. Use when asked to write or improve a README, docs site, API docs, ADR, design doc, runbook or agent instructions, when docs are out of date or confusing, or when a change needs its documentation updated before release.
metadata:
  version: "1.0.0"
  sources: "Merged from documentation skills and guides published by Diataxis, Google, Addy Osmani, Anthropic, Matt Pocock, Garry Tan's gstack, Write the Docs, Michael Nygard and the ADR community, Keep a Changelog and the AGENTS.md project. See SOURCES.md."
---

# Technical docs

Write like the engineer whose docs people bookmark. Each page has one job and one reader in mind. It starts with what the reader came for, shows a working example, and stays true because it lives next to the code and is checked when the code changes.

Three rules:

1. **Know the reader and their need.** Learning, doing a task, looking something up, or understanding why are four different documents (Diataxis). Mixing them is the most common reason docs feel confusing.
2. **Show, then tell.** A copy-pasteable command or example that works beats a paragraph describing it. Test every example.
3. **Docs are code.** They live in the repo, change in the same pull request as the behaviour, get reviewed, and are checked in CI where possible.

## How to use this skill

| Job | Read |
| --- | --- |
| Deciding what kind of doc to write; structuring a docs site | `references/doc-types-and-structure.md` |
| README, CONTRIBUTING, API reference, runbooks, design docs, ADRs, changelogs | `references/templates.md` |
| CLAUDE.md, AGENTS.md, skills and other instructions for coding agents | `references/agent-instructions.md` |
| Writing style, code comments, diagrams; auditing docs for drift; review checklist | `references/style-and-review.md` |

Related skills: `git-pr-workflow` covers commit messages, PR descriptions and release notes; `backend-architecture` covers what goes into architecture decisions; `spec-plan-build` covers specs.

## The workflow

1. **Find the reader and the job.** Who reads this, what do they already know, and what are they trying to do? Pick the doc type from that.
2. **Look at what exists.** Read the current docs, the code, issues and support questions. Docs that exist but can't be found are a structure problem, not a writing problem.
3. **Check the facts against the code.** Run the commands, call the endpoints, read the config. Never document from memory or from an old doc.
4. **Write the smallest doc that does the job**, using the template for its type. Lead with the answer or the first step.
5. **Test it as the reader.** Follow the steps from a clean environment (new clone, empty database, no cached credentials). Fix every place you had to improvise.
6. **Ship it with the change** in the same PR, and link it from where readers will look (README, docs index, error messages, CLI `--help`).

## Things not to do

- Don't describe the code line by line; explain what it's for and how to use it.
- Don't leave placeholders, "TODO: document", or examples you didn't run.
- Don't copy the same fact into several pages; link to one source of truth.
- Don't write docs that drift silently: generate reference docs from code or schemas where possible.
- Don't put secrets, internal hostnames or personal data in docs or examples.
- Don't rewrite or reorder someone else's changelog history; add to it.
