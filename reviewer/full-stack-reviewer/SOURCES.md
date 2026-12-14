# Sources

The reviewer is an orchestrator: its checks come from the specialist skills in this repository (each has its own `SOURCES.md`). What came from outside is the way a lead reviewer runs a panel: scoping, parallel fresh-context passes, confidence filtering, one severity scale and a clear verdict. Ranked by how much each shaped this skill. Everything is rewritten in our own words; nothing is copied.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | `code-review` plugin (listed in the Claude Code plugin marketplace) and Claude Code best practices | Anthropic | https://github.com/anthropics/claude-code, https://www.anthropic.com/engineering/claude-code-best-practices | No license listed on the repo; ideas only | main, read Dec 2026 |
| 2 | `requesting-code-review` and `receiving-code-review` skills | obra/superpowers (Jesse Vincent) | https://github.com/obra/superpowers | MIT | main, read Dec 2026 |
| 3 | `code-review-and-quality` and the skills index | Addy Osmani, agent-skills | https://github.com/addyosmani/agent-skills | MIT | main, read Dec 2026 |
| 4 | Code review and security review skills | Sentry, getsentry/skills | https://github.com/getsentry/skills | Apache-2.0 | main, read Dec 2026 |
| 5 | `differential-review` skill | Trail of Bits | https://github.com/trailofbits/skills | CC BY-SA 4.0 (ideas only, no text reused) | main, read Dec 2026 |
| 6 | Multi-agent review workflows and reviewer agents | Seth Hobson, wshobson/agents | https://github.com/wshobson/agents | MIT | main, read Dec 2026 |
| 7 | Role-based review commands (staff engineer, QA, release) | Garry Tan, gstack | https://github.com/garrytan/gstack | MIT | main, read Dec 2026 |
| 8 | Code review skills | Matt Pocock, mattpocock/skills | https://github.com/mattpocock/skills | MIT | main, read Dec 2026 |
| 9 | Engineering practices: the standard of code review, what to look for | Google | https://google.github.io/eng-practices/review/ | CC BY 3.0 | live page, Dec 2026 |
| 10 | Everything Claude Code (ECC): review agents and hooks | Affaan Mustafa | https://github.com/affaan-m/ECC | MIT | main, read Dec 2026 |

## What came from each

1. **Anthropic:** run several independent reviewers in parallel, each with a narrow focus, then score each finding for confidence and keep only high-confidence ones; review against the project's own rules (`CLAUDE.md`) and skip pure style; give the agent a way to check its work. Our "80% confidence or it becomes a lead" rule and the fresh-subagent option come from here.
2. **obra/superpowers:** review early and at each milestone, against the plan or spec; group findings by severity with clear "fix before continuing" items; treat review feedback as claims to verify, not orders.
3. **Addy Osmani:** review along several axes (correctness, readability, architecture, security, performance); quality gates before done; a short index that routes to the right skill, which shaped `routing.md`.
4. **Sentry:** findings must show a concrete trigger and impact; prefer fewer, real findings over long speculative lists.
5. **Trail of Bits:** for diffs, rate the risk of each changed area first and go deepest where blast radius is largest; check what the diff removes, not only what it adds.
6. **wshobson/agents:** a lead agent fans work out to specialist reviewers and merges their output; deduplicating overlapping findings.
7. **gstack:** separate hats for different review jobs (architecture, QA, release readiness), which became our three modes: PR review, full audit, release gate.
8. **Matt Pocock:** keep the review short and actionable; ask questions where intent is unclear instead of assuming.
9. **Google:** approve when the change improves overall code health even if not perfect; label nits; review the whole context, not just the lines changed.
10. **Everything Claude Code:** a library of focused reviewer agents (security, database, build) wired to commands, a model for routing to specialists by file type.

## Where the sources disagreed

- **Report everything vs only high-confidence findings.** Big checklists invite long lists; Anthropic and Sentry filter hard. We keep the filter for rated findings and park the rest under "Leads to check", so nothing is lost and the ranked list stays trustworthy.
- **One reviewer vs many.** Parallel subagents find more but cost more and repeat each other. We make parallel passes optional and recommend them for full audits and large PRs only, with a merge step that deduplicates.
- **Block on any issue vs improve code health.** Google approves changes that leave the code better; security-first sources block on any risk. Our verdict ties blocking to P0 only, with P1 needing an owned plan.
