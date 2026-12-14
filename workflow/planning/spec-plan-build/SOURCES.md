# Sources and credits

`spec-plan-build` merges ideas from the planning and workflow skills and guides below, ranked by how much they shaped it. All text here is written fresh; no source file was copied.

Sources were read on 14 December 2026 from their published pages and registry listings. Where a commit was not visible, the column says n/a.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | brainstorming, writing-plans, executing-plans, subagent-driven-development, using-git-worktrees, systematic-debugging, verification-before-completion, finishing-a-development-branch | Jesse Vincent (obra/superpowers) | [github.com/obra/superpowers](https://github.com/obra/superpowers) | MIT | n/a |
| 2 | interview-me, idea-refine, spec-driven-development, planning-and-task-breakdown, incremental-implementation, doubt-driven-development, debugging-and-error-recovery | Addy Osmani | [github.com/addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | MIT | n/a |
| 3 | grill-me, to-spec, to-tickets, implement, wayfinder, prototype | Matt Pocock | [github.com/mattpocock/skills](https://github.com/mattpocock/skills) | MIT; ideas only | n/a |
| 4 | Claude Code best practices (interview to a spec, fresh session to build, give Claude a check, review against the spec, skip style) | Anthropic | [code.claude.com/docs/en/best-practices](https://code.claude.com/docs/en/best-practices) | Ideas only | n/a |
| 5 | Spec Kit (specify, plan, tasks, implement) | GitHub | [github.github.com/spec-kit](https://github.github.com/spec-kit/) | Ideas only | n/a |
| 6 | gstack role commands (plan reviews, ship) | Garry Tan | [github.com/garrytan/gstack](https://github.com/garrytan/gstack) | Ideas only | n/a |

## What came from each

1. **obra/superpowers:** draw out intent through questions before designing; plans with exact file paths and verification steps; fresh subagent per task with review after each; isolated worktrees with a clean test baseline; root cause before fixes and the three-failed-fixes rule; verification before claiming completion; finishing a branch with tests and a merge or PR choice.
2. **Addy Osmani:** one question at a time; specs that cover objectives, boundaries and testing; small verifiable tasks with acceptance criteria and ordering; thin vertical slices each tested and committed; adversarial fresh-context review of significant decisions; stop the line when something breaks.
3. **Matt Pocock:** interview until every branch of the decision tree is resolved; spec to tracer-bullet tickets with blocking edges; throwaway prototypes to answer design questions; decision tickets for large uncertain work.
4. **Anthropic:** have Claude interview you and write `SPEC.md`, then build in a fresh session; the check that comes back pass or fail; ask for evidence; review against the spec and skip style to avoid needless abstraction.
5. **GitHub Spec Kit:** the specify, plan, tasks, implement sequence with a Markdown artifact at each phase feeding the next.
6. **gstack:** separate planning and review roles before building, and a ship step that checks docs and release state.

## Where the sources disagreed

- **How much ceremony.** Spec Kit and superpowers run the full loop for most work; Anthropic's guidance says a plain prompt is often enough. This skill scales the loop to the task: small fixes skip spec and plan, but never verification.
- **Subagents by default.** Some workflows send every task to a fresh subagent; others run plans inline. This skill uses helpers for independent tasks, fresh reviews and wide searches, and keeps tightly coupled work in one session.
