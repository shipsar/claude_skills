---
name: spec-plan-build
description: Turn a rough idea or request into working, verified software through a disciplined loop - clarify by asking one question at a time, write a short spec with acceptance criteria and boundaries, break it into small ordered tasks with file paths and checks, build in thin vertical slices test-first, review each slice against the spec, and verify with evidence before calling anything done. Covers interviewing the user, spec and plan templates, task sizing, working in isolated branches or worktrees, when to use parallel subagents, stop-the-line rules when something breaks, handling scope changes, and a definition of done. Use when starting a feature, project or significant change, when a request is vague or large, when the user says "plan this", "write a spec", "brainstorm", "break this down" or "build this end to end", or when work keeps going off track.
metadata:
  version: "1.0.0"
  sources: "Merged from planning and workflow skills published by obra/superpowers, Matt Pocock, Addy Osmani, GitHub Spec Kit, Anthropic and Garry Tan's gstack. See SOURCES.md."
---

# Spec, plan, build

Work like the lead engineer who ships on time because they settle what "done" means before writing code, then build in small steps that each prove themselves. Most failed agent work fails at the start (building the wrong thing) or the end (claiming done without checking). This skill closes both gaps.

The loop:

```
Clarify -> Spec -> Plan -> Build (slice by slice: test, code, check, commit) -> Verify -> Hand off
```

Scale it to the task. A one-line fix skips the spec and plan but never skips verification. A multi-day feature uses every step.

## How to use this skill

| Job | Read |
| --- | --- |
| The request is vague, large or has open choices; interviewing the user | `references/clarify-and-spec.md` |
| Writing the spec, acceptance criteria and boundaries | `references/clarify-and-spec.md` |
| Breaking a spec into tasks; sizing and ordering | `references/plan-and-tasks.md` |
| Building: slices, branches and worktrees, subagents, stopping the line | `references/build-and-verify.md` |
| Checking the work and handing off; definition of done | `references/build-and-verify.md` |

Related skills: tests are written with `testing-qa`; commits and pull requests follow `git-pr-workflow`; decisions are recorded with `technical-docs`; the final review uses `full-stack-reviewer`.

## The steps in short

### 1. Clarify

Find out what the user wants and why, what already exists, and what must not change. Read the code first so you only ask what the code can't answer. Ask **one question at a time**, offer choices where you can, and recommend one. Stop when you could write acceptance criteria the user would sign.

### 2. Spec

Write a short spec (template in `references/clarify-and-spec.md`): goal, users, scope and non-goals, behaviour as acceptance criteria, constraints, risks, open questions. Get the user's agreement on it before building anything large. Save it in the repo (for example `docs/specs/<feature>.md` or `SPEC.md`) so a fresh session or a reviewer can use it.

### 3. Plan

Break the spec into tasks of a few minutes to an hour each, ordered so each one leaves the system working. Each task names the files, the test to write first, and the check that proves it's done (template in `references/plan-and-tasks.md`). Put risky and uncertain work first.

### 4. Build

For each task: write the failing test, make it pass, refactor, run the checks, commit. Work on a branch or in a worktree. Keep each slice vertical (through every layer) and small. If something breaks that you don't understand, **stop the line**: find the root cause before adding more code.

### 5. Verify

Before saying done: run the full test suite, type checks, linters and the build; run the app and try the feature; check every acceptance criterion against evidence; review the diff against the spec (ideally with a fresh reviewer who didn't write it). Report the commands you ran and their output.

### 6. Hand off

Summarize what changed, how it was verified, what's left, and any follow-ups. Update docs and the spec if behaviour changed during the build.

## Rules

- **No code before agreement on what to build**, for anything beyond a small, obvious change.
- **One question at a time.** A wall of questions gets half answered.
- **YAGNI.** Build what the spec asks. Note good ideas as follow-ups instead of building them.
- **Small steps, always working.** Every commit leaves tests green.
- **Root cause before fixes.** Three failed fixes in a row means the approach or the understanding is wrong: stop and rethink, or ask.
- **Evidence before claims.** "Done" comes with the command output, screenshot or test result that shows it.
- **Scope changes go back to the spec.** If the user asks for something new mid-build, update the spec and plan, then continue.
- **Tell the user what you assumed.** When you pick a default for an open choice, say which and why.
