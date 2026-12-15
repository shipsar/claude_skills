# Sources and credits

`senior-code-review` merges ideas from the code review skills and guides below, ranked by how much they shaped it. All text here is written fresh; no source file was copied.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | Engineering Practices: code review guide (the standard, what to look for, how to write comments) | Google | [github.com/google/eng-practices](https://github.com/google/eng-practices) | CC BY 3.0 | 3bb3ec2 |
| 2 | code-review plugin (parallel reviewers, CLAUDE.md compliance, git-history context, confidence score of 80+) | Anthropic | [claude.com/plugins/code-review](https://claude.com/plugins/code-review) | Ideas only | n/a |
| 3 | code-review, find-bugs, code-simplifier | Sentry | [github.com/getsentry/skills](https://github.com/getsentry/skills/tree/main/skills) | Apache-2.0 | c6bfe45 |
| 4 | differential-review, code-improver | Trail of Bits | [github.com/trailofbits/skills](https://github.com/trailofbits/skills/tree/main/plugins/differential-review) | CC BY-SA 4.0; ideas only | c8b8821 |
| 5 | requesting-code-review, receiving-code-review, verification-before-completion, test-driven-development | Jesse Vincent (obra/superpowers) | [github.com/obra/superpowers](https://github.com/obra/superpowers/tree/main/skills) | MIT | 522986d |
| 6 | code-review-excellence, error-handling-patterns | Seth Hobson (wshobson/agents) | [github.com/wshobson/agents](https://github.com/wshobson/agents/tree/main/plugins/developer-essentials/skills) | MIT | 36715e2 |
| 7 | mutation-testing, property-based-testing | Trail of Bits | [github.com/trailofbits/skills](https://github.com/trailofbits/skills) | CC BY-SA 4.0; ideas only | c8b8821 |
| 8 | code-simplifier agent (credited by Sentry's skill) | Anthropic | [github.com/anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official) | Ideas only | n/a |

## What came from each

1. **Google eng-practices:** approve when the change improves overall code health; the order of what to look at (design, functionality, complexity, tests, naming, comments, style, consistency, documentation); labelling optional comments as nits; commenting on code not people; explaining why; small changes reviewed quickly.
2. **Anthropic code-review plugin:** several independent passes (rules compliance, bugs, history, earlier review comments, comment accuracy) and filtering findings by a confidence score so only well-supported comments are posted.
3. **Sentry skills:** the problems-design-tests-long-term-impact checklist, flagging schema and API changes for senior attention, risk reduction over perfection, not blocking on style; simplification that preserves behaviour and follows project rules from `CLAUDE.md`.
4. **Trail of Bits, differential-review:** risk classes that set review depth, blast radius by counting callers, checking `git blame` for removed security fixes, red flags such as removed validation.
5. **obra/superpowers:** verify before claiming done, review your own change before requesting review, failing test first for every fix, and receiving review feedback with technical rigour rather than reflexive agreement.
6. **wshobson/agents:** phased review (context, high level, line by line, decision), comment templates and severity labels, handling disagreement.
7. **Trail of Bits, mutation and property-based testing:** a test is only good if it fails when the code is wrong.
8. **Anthropic code-simplifier:** clarity over compactness, behaviour preserved exactly, project conventions first.

## Where the sources disagreed

- **How many comments.** Google's guide welcomes nits if labelled; Anthropic's plugin filters to high-confidence issues. This skill keeps blockers and should-fix items high-confidence, and allows a few clearly labelled nits.
- **Mocks.** Some testing guides lean on mocks for speed; Sentry and most backend practitioners favour real databases in integration tests. This skill uses real adapters for integration tests and mocks only true external boundaries.
