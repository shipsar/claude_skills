# Review process

## 1. Gather context

- Read the PR title and description, the linked issue or ticket, and any design doc or ADR. If there is no description and the change isn't obvious, the first comment is a question about intent.
- Read the project's rules: `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`, style guides, lint and formatter configs, existing ADRs. A change that breaks an explicit project rule is a finding; a change that breaks your personal taste is not.
- Note the risk class of the change:

| Risk | Triggers | Review depth |
| --- | --- | --- |
| High | Auth, permissions, crypto, money, data deletion, migrations, public API contracts, concurrency, removal of validation, infrastructure and CI changes | Line by line, callers traced, history checked, tests demanded |
| Medium | Business logic, state changes, new endpoints, new dependencies | Full read, edge cases, tests |
| Low | Docs, comments, test-only, logging text, small refactors with tests | Skim for surprises |

## 2. Read the full change

- Get the diff against the merge base: `git diff $(git merge-base origin/main HEAD)...HEAD` (use the repo's default branch). If output is truncated, read the files one by one; list every file reviewed.
- Read in a sensible order: schema and contracts first, then domain logic, then adapters and handlers, then tests.
- Read enough unchanged code to know what the changed code relies on and what relies on it.

## 3. Measure blast radius

For each changed function, type, endpoint, event, table or config key:

- find its callers and consumers (grep, IDE references, code search);
- note whether the contract changed (arguments, return values, errors thrown, side effects, timing);
- check other services or clients that use it (shared libraries, API consumers, event subscribers).

A small edit with fifty callers deserves more care than a large new file with one.

## 4. Check history on risky lines

- `git log -L` or `git blame` on lines being removed or changed in high-risk areas.
- If a line came from a commit mentioning a fix, CVE, security, incident or regression, the change may reintroduce that bug. Ask why it's safe now.
- Look for removed validation, removed checks, widened access, or changed defaults.

## 5. Walk the checklist

Use `backend-checklist.md` for every file. Note candidate issues with file and line.

## 6. Verify candidates

For each candidate:

- read the surrounding code and the callers; is it handled elsewhere?
- is there a test that covers the case? Run it if you can.
- can you state the triggering input or situation and the consequence?

Drop or downgrade anything you can't make concrete. Move doubts into Questions.

## 7. Write the review

- Group by severity (see `SKILL.md`).
- Each finding: `file:line`, what's wrong, why it matters (scenario), what to do instead.
- Mention a repeated pattern once with all locations.
- Include genuine praise for good decisions; it tells the author what to keep doing.
- End with a verdict and the single most valuable change.

## Large changes

- If the change is too large to review well (rule of thumb: more than a few hundred lines of non-generated code), say so and suggest a split: refactors separate from behaviour changes, schema separate from code, one feature per PR.
- Review generated code, lockfiles and vendored code only for surprises (unexpected new dependencies, huge version jumps).

## Re-reviews

- Check that each earlier comment was addressed or answered.
- Review the new commits as carefully as the first round; fixes often introduce new issues.
- Don't raise new nits on code that didn't change unless they matter.

## Reviewing your own change

Before asking for review:

- run the full test suite, linters and type checks;
- re-read the diff as a stranger would;
- check the description explains why, how to test, and any risks or rollout steps;
- verify the claim of completion with evidence (test output, a run, a screenshot of the result), not with "should work".
