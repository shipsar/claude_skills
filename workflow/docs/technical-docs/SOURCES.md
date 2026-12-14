# Sources and credits

`technical-docs` merges ideas from the documentation skills and guides below, ranked by how much they shaped it. All text here is written fresh; no source file was copied.

Sources were read on 14 December 2026 from their published pages and registry listings. Where a commit was not visible, the column says n/a.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | Diataxis documentation framework | Daniele Procida | [diataxis.fr](https://diataxis.fr/) | CC BY-SA 4.0; ideas only | n/a |
| 2 | Claude Code best practices: keep CLAUDE.md short, what belongs in it, enforce rules with hooks, skills for procedures | Anthropic | [code.claude.com/docs/en/best-practices](https://code.claude.com/docs/en/best-practices) | Ideas only | n/a |
| 3 | documentation-and-adrs, context-engineering | Addy Osmani | [github.com/addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | MIT | n/a |
| 4 | Developer documentation style guide | Google | [developers.google.com/style](https://developers.google.com/style) | CC BY 4.0; ideas only | n/a |
| 5 | document-release (docs drift audit before shipping) | Garry Tan (gstack) | [tessl.io listing](https://tessl.io/registry/skills/github/garrytan/gstack/document-release) | MIT (gstack repo); ideas only | n/a |
| 6 | writing-for-agents, grill-with-docs, domain-modeling (glossary and ADRs kept inline) | Matt Pocock | [github.com/mattpocock/skills](https://github.com/mattpocock/skills) | MIT; ideas only | n/a |
| 7 | Architecture Decision Records (Nygard format) | Michael Nygard and the ADR GitHub organization | [adr.github.io](https://adr.github.io/) | Ideas only | n/a |
| 8 | technical-docs (docs as code, diagrams as code, coverage audits) | oakoss | [skills.sh listing](https://skills.sh/oakoss/agent-skills/technical-docs) | Not stated on the page; ideas only | n/a |
| 9 | Keep a Changelog 2.0.0 | Olivier Lacan and contributors | [keepachangelog.com](https://keepachangelog.com/en/2.0.0/) | MIT | n/a |
| 10 | Docs as Code guide | Write the Docs | [writethedocs.org/guide/docs-as-code](https://www.writethedocs.org/guide/docs-as-code/) | Ideas only | n/a |
| 11 | AGENTS.md format | AGENTS.md project | [agents.md](https://agents.md/) | Ideas only | n/a |

## What came from each

1. **Diataxis:** the four documentation types by reader need, keeping each page to one type, and reading support questions as signs of missing types.
2. **Anthropic:** what belongs in an agent instruction file (check commands, misleading code, decisions, gotchas, repeated corrections), keeping it short, personal preferences in a local file, hooks for rules without exceptions, skills for procedures.
3. **Addy Osmani:** ADRs and API docs that record reasoning; giving agents the right context at the right time.
4. **Google style guide:** second person, active voice, present tense, conditions before instructions, sentence-case headings, global English, accessible docs.
5. **gstack document-release:** audit what a release changed against what's documented, fix facts directly, ask before subjective changes, never rewrite changelog history, report gaps in a coverage map.
6. **Matt Pocock:** guidance for writing instructions for agents; keeping a glossary and ADRs current as decisions are made.
7. **ADR community:** context, decision, consequences, numbered and superseded rather than edited.
8. **oakoss:** docs versioned, linted and verified in CI; Mermaid diagrams; auditing coverage against code.
9. **Keep a Changelog:** change groups and changelog principles.
10. **Write the Docs:** docs in the repo, reviewed in PRs, built and tested in CI.
11. **AGENTS.md:** a shared, tool-neutral file for agent instructions.

## Where the sources disagreed

- **How long agent instructions should be.** Some templates fill pages with conventions; Anthropic advises keeping only what the code can't show. This skill follows Anthropic and moves procedures into skills.
- **ADR format.** Nygard's short format versus MADR's longer template with options and pros/cons. This skill uses Nygard's sections plus a short "options considered" list.
