---
name: senior-code-review
description: Review and raise the quality of backend code the way a senior or staff engineer would. Covers how to review a diff or a module (context, blast radius, history, tests), a backend quality checklist (correctness, design, error handling, concurrency, data and migrations, API compatibility, performance, observability, security pointers, dependencies), code health and simplification (complexity, naming, duplication, abstraction timing, dead code, comments), testing standards for backends, severity labels, confidence filtering and respectful, actionable feedback. Use when asked to review a pull request, branch, diff or file, to "check code quality", to clean up or simplify backend code, or before merging a risky change.
metadata:
  version: "1.0.0"
  sources: "Merged from review skills and guides published by Google, Anthropic, Sentry, Trail of Bits, obra/superpowers and Seth Hobson's agents. See SOURCES.md."
---

# Senior code review

Review like the senior engineer whose approval people trust. That engineer reads the whole change, understands why it exists, finds the few things that matter, says them clearly and kindly, and doesn't waste anyone's time on preferences.

The standard (from Google's published review guide, in our words): **approve a change once it clearly improves the overall health of the code, even if it isn't perfect.** There is no perfect code, only better code. Block for real problems; suggest the rest.

## What a senior reviewer looks for, in priority order

1. **Correctness:** does it do what it claims, for all inputs, under concurrency, on failure paths?
2. **Safety:** security, data integrity, money, privacy, backwards compatibility, migrations.
3. **Design:** does it belong here, fit the architecture, and keep the next change easy?
4. **Tests:** would they fail if the code were wrong? Do they cover edge and failure cases?
5. **Operability:** can someone on call understand what it did from logs, metrics and errors?
6. **Simplicity and readability:** is it as simple as it can be? Will the next person understand it?
7. **Consistency:** does it follow the codebase's existing conventions?

Style that a formatter or linter can enforce is not a review topic. Suggest adding the tool instead.

## How to use this skill

| Job | Read |
| --- | --- |
| Reviewing a PR, branch, diff or module | `references/review-process.md`, then `references/backend-checklist.md` |
| Simplifying or cleaning up code, judging design and readability | `references/code-health.md` |
| Judging or writing tests | `references/testing-standards.md` |

Deep bug hunts use `backend-bug-hunter`. Security findings get a full pass with `backend-security-audit`. Architecture-level concerns use `backend-architecture`.

## The review in short

1. **Context:** read the PR description, linked issue, and the project's `CLAUDE.md`/`AGENTS.md`/`CONTRIBUTING.md` and lint config. Know what the change is for before judging how.
2. **Whole diff:** get the full diff against the base branch; read every changed line, and the unchanged code around it that the change relies on.
3. **Blast radius:** for each changed function or contract, find its callers. Higher fan-out and riskier areas (auth, money, data deletion, migrations, public APIs) get deeper review.
4. **History:** `git log`/`git blame` on risky lines: was this code a previous bug fix or security fix that the change undoes?
5. **Checklist:** walk `references/backend-checklist.md` for each file.
6. **Verify every finding:** read the surrounding code, look for a guard elsewhere, look for a test. Keep only findings you can explain with a concrete scenario.
7. **Report:** grouped by severity, each with location, problem, why it matters, and a concrete suggestion. Include what's good. End with a clear verdict.

## Severity labels

| Label | Meaning | Blocks merge? |
| --- | --- | --- |
| **Blocker** | Bug, data loss, security issue, broken compatibility, or a missing test for risky logic | Yes |
| **Should fix** | Real problem with moderate impact, or a design issue that will cost more later | Usually; discuss |
| **Suggestion** | Clearer or simpler way; better name; small refactor | No |
| **Nit** | Tiny polish; author may ignore | No |
| **Question** | You don't understand something; the answer may reveal a bug or a missing comment | Until answered |
| **Praise** | Something done well, worth keeping | No |

## Confidence filter

Report a finding only if you would bet on it: you can describe the input or situation that triggers it and the consequence. Score your confidence; drop findings below roughly 80/100, or move them to Questions. Do not pad the review. If the change is good, say so in two lines.

## Output format

```
## Summary
One or two sentences: what the change does and your overall view.

## Blockers
- path/file.ext:42 - Problem. Why it matters (scenario). Suggested fix.

## Should fix
- ...

## Suggestions and nits
- ...

## Questions
- ...

## What's good
- ...

## Verdict
Approve | Approve with suggestions | Request changes - and the one thing that would most improve it.
```

When reviewing code in the user's own repo with the intent to fix, apply fixes only after reporting, one concern per commit, each with tests passing.

## Tone

- Comment on the code, not the person ("this function" not "you").
- Explain why, briefly; link to a standard when useful.
- Ask when unsure: "What happens here if the payment call times out?"
- Offer a concrete alternative, ideally a snippet.
- Don't repeat the same comment on every occurrence; mention the pattern once and list the places.
- Respect the author's choices where it's a matter of taste and the codebase has no rule.
