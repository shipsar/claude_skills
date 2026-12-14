# Pull requests

## Contents

1. Size: small and focused
2. Splitting a big change
3. Before opening
4. Title and description
5. Responding to review
6. Merging
7. Reviewing someone else's PR quickly

## 1. Size: small and focused

Small pull requests are reviewed faster and more thoroughly, have fewer bugs, are easier to merge and easier to revert. Google's guidance: one self-contained change; reviewers can rarely give a big change the attention a small one gets.

Rough guide: under about 200 to 400 changed lines of real code (generated files and lockfiles excepted). A PR does **one thing**: a feature slice, a fix, a refactor, a dependency upgrade.

## 2. Splitting a big change

- **Stack it:** refactor first (no behaviour change), then the new interface, then the callers, then cleanup; each PR builds on the last.
- **By layer only when each layer ships safely:** a migration that adds a nullable column, then code that writes it, then code that reads it, then the constraint.
- **Behind a flag:** merge incomplete features dark and turn them on when ready.
- **Pull out the noise:** renames, formatting and dependency bumps go in their own PRs first.
- If a PR truly can't be split, say why in the description and suggest a reading order.

## 3. Before opening

- [ ] Rebased on (or merged with) the latest default branch; no conflicts.
- [ ] Tests, type check, lint and build pass locally; new behaviour has tests.
- [ ] You've read your own diff top to bottom: no debug code, commented-out code, unrelated changes, secrets or personal paths.
- [ ] Commits are tidy if the project keeps them (squash fixups).
- [ ] Docs, changelog entry and migration notes added where needed.
- [ ] Screenshots or recordings for UI changes, before and after.

## 4. Title and description

Use the repository's PR template if there is one. Otherwise:

**Title:** what the change does, imperative, specific: "Stop double charge when the client retries a payment". Conventional prefix if the repo uses it.

**Description:**

```markdown
Before: what happened, or what was missing, from the point of view of a user or caller.

After: what happens now.

## Why
The problem and the reason for this approach (and the main alternative rejected).

## How
The shape of the change in a few lines; where to start reading.

## Testing
- Commands run and results; new tests added
- Manual checks done, with screenshots for UI

## Risk and rollout
What could break, who is affected, migration or deploy order, feature flag, how to roll back.

Closes #318
```

Write for a reviewer who has not seen the issue and for someone reading the history a year from now. A good description is complete without opening the linked ticket, but links it. Call out what deserves a careful look ("the retry logic in `charge.ts` is the tricky part") and what doesn't (generated files).

## 5. Responding to review

- Read every comment before answering. Assume good intent.
- Evaluate each suggestion technically; don't agree by reflex. If the reviewer is right, fix it. If not, explain why with evidence, briefly and politely. If unsure, ask.
- Reply to each thread: "Done in abc123", or the reason you didn't. Resolve threads only when the project's norm says the author may.
- Push follow-up commits rather than force-pushing during review, so reviewers can see what changed (squash at merge if the project does).
- Big disagreements: move to a quick call or a written decision; record the outcome in the PR.
- Re-request review when ready; don't make reviewers guess.
- Turn review feedback that will recur into a lint rule, a test, or a line in `CLAUDE.md`/`CONTRIBUTING.md`.

## 6. Merging

| Strategy | Result | Use when |
| --- | --- | --- |
| Squash and merge | One commit per PR on main | Most teams; PR title and description become the commit message, so make them good |
| Rebase and merge | PR commits replayed on main, linear history | Commits are curated and each passes tests |
| Merge commit | A merge commit keeps the branch's history | Long-lived release branches; projects that want the PR boundary visible |

Merge only when approved, all required checks are green, and conversations are resolved. Delete the branch after merging. Watch the deploy if merging deploys.

## 7. Reviewing someone else's PR quickly

Respond within one working day, even if only to say when you'll review. Review the description first, then the design, then the details. Label comments by severity (blocker, suggestion, nit) so the author knows what must change. See `senior-code-review` for the full method.
