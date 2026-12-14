# Build and verify

## Contents

1. Set up the workspace
2. The slice loop
3. Stop the line
4. Subagents and parallel work
5. Keeping context clean
6. Verify before done
7. Definition of done
8. Hand-off summary

## 1. Set up the workspace

- Work on a branch, or in a git worktree for parallel or risky work (`git worktree add ../app-feature -b feat/feature`). Never build on the main branch directly.
- Install dependencies and run the full test suite **before changing anything**. Record what already fails; you need a clean baseline to know what you broke.
- Know the project's check commands (test, one test file, type check, lint, build, run app). Put them in `CLAUDE.md` if they aren't there.

## 2. The slice loop

For each task in the plan:

1. Re-read the task and its acceptance criterion.
2. Write the failing test. Run it; see it fail for the right reason.
3. Write the least code to pass. Run the test.
4. Refactor while green.
5. Run the wider checks for the area (related tests, type check, lint).
6. Look at the diff yourself: anything unrelated, debug code, secrets, TODOs?
7. Commit with a clear message (see `git-pr-workflow`).
8. Tick the task in the plan.

Keep each slice small enough to review in a few minutes. If a slice grows, split it.

## 3. Stop the line

When something unexpected breaks (a test you didn't touch fails, the build breaks, behaviour doesn't match your understanding):

1. Stop adding features.
2. Reproduce it reliably.
3. Find the root cause: read the error fully, check what changed recently, trace the data back to where it went wrong, compare with code that works.
4. Form one hypothesis, test it with the smallest change, and check the result.
5. Fix the cause, add a test that would have caught it, then continue.

If three fixes in a row fail, the mental model is wrong. Step back: question the approach, re-read the spec, or ask the user. Don't pile on more fixes.

## 4. Subagents and parallel work

Use separate agents or sessions when it helps:

- **Independent tasks** with no shared files can run in parallel, each in its own worktree or branch.
- **A fresh reviewer** who hasn't seen how the code was written reviews the diff against the spec. Ask it to report gaps that affect correctness and to skip style; a reviewer asked to find problems will always find something, and fixing every nit adds needless code.
- **Wide searches or long outputs** (full test runs, big codebase searches) go to a helper so the main context stays focused.

Give each helper a self-contained brief: the task text, the files, the checks, and what to return. Review what comes back before merging it; helpers can be wrong.

Don't parallelize tasks that touch the same files or depend on each other's design.

## 5. Keeping context clean

- Start a fresh session for the build once the spec is written; point it at the spec file.
- Keep notes of decisions and progress in the plan file, not only in the chat.
- When a session gets long or confused, summarize state into the plan and continue fresh.

## 6. Verify before done

Run and read, don't assume:

- [ ] Full test suite passes (command and counts in the report).
- [ ] Type check, lint and build pass.
- [ ] The app runs and the feature works when tried by hand (or with a browser or device automation), including one error path.
- [ ] Every acceptance criterion is checked off with its evidence (test name, screenshot, output).
- [ ] The diff contains only what the spec needs: no stray files, debug logs, commented-out code or secrets.
- [ ] A fresh review against the spec found no correctness gaps (or they are fixed).
- [ ] Docs, changelog and the spec reflect what was actually built.

If any check can't be run here (no device, no credentials), say so plainly instead of implying it passed.

## 7. Definition of done

Done means: the agreed acceptance criteria are met and shown with evidence, the checks pass, the code is reviewed and merged or ready to merge, and nothing the user needs to know is left unsaid. "Code written" is not done. "Tests pass on my machine" without the output is not done.

## 8. Hand-off summary

```
## What changed
- <behaviour> (files)

## How I verified it
- <command> -> <result>
- Manual: <what I tried and saw>

## Acceptance criteria
- [x] AC1 - evidence
- [ ] AC3 - not done because <reason>

## Assumptions and follow-ups
- ...
```
