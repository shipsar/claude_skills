# Instructions for coding agents

CLAUDE.md (Claude Code), AGENTS.md (an open format read by many agents) and similar files are loaded into every agent session. Every line costs attention on every task, so they should hold only what an agent can't work out from the code.

## Contents

1. What belongs in the file
2. What doesn't
3. Template
4. Scoping and layering
5. Rules that must never be broken
6. Skills
7. Keeping it healthy

## 1. What belongs in the file

- **How to check work:** exact commands to install, run one test file, run all tests, type check, lint, build and start the app.
- **Where the code misleads:** an old pattern that's everywhere but must not be copied; a directory that looks unused but isn't; generated files not to edit.
- **Decisions not visible in the code:** which error helper to use, how deploys work, what needs migration review, the branch and commit conventions.
- **Gotchas:** environment variables tests need, services to start, flaky areas.
- **Anything you've had to correct twice.**

## 2. What doesn't

- What the agent can read from the code (the framework, the folder layout, obvious conventions).
- Long prose, history, aspirations, marketing.
- Generic advice ("write clean code", "be careful").
- Secrets or credentials.
- Rules that must hold every time; those belong in hooks, lint rules or CI (see section 5).

Aim for under about 200 lines; shorter is better.

## 3. Template

```markdown
# Commands
- Install: pnpm install
- Dev server: pnpm dev (http://localhost:3000)
- One test file: pnpm vitest run path/to/file.test.ts
- All tests: pnpm test
- Type check: pnpm tsc --noEmit
- Lint: pnpm lint

# Conventions
- Use src/lib/errors.ts helpers; never throw raw strings.
- Server data fetching only in Server Components; no fetching in useEffect.
- Branches: <type>/<issue>-<desc>. Commits: Conventional Commits.

# Gotchas
- Integration tests need DATABASE_URL; see .env.example.
- src/legacy/ is still in production; don't copy its patterns.
- Don't edit src/generated/; run pnpm codegen.
```

## 4. Scoping and layering

- Project root file for the whole repo; nested files in subfolders for rules that apply only there (for example `apps/mobile/CLAUDE.md`).
- Personal preferences in a local, git-ignored file (`CLAUDE.local.md`), not the shared one.
- If both AGENTS.md and CLAUDE.md are needed, keep one source of truth and have the other point to it, so they don't drift.

## 5. Rules that must never be broken

An instruction in a markdown file works most of the time, not every time. For rules with no exceptions, enforce them:

- hooks that run on the agent's actions (for example, a stop hook that runs the type check, or a hook that blocks edits to a protected path);
- permission rules and sandboxing for files and commands the agent must not touch;
- lint rules, tests and CI checks, which apply to people too.

Keep the instruction line short (the command), and let the hook or CI enforce it.

## 6. Skills

Procedures that apply only to some tasks (how to cut a release, how to write a migration, this repo's review checklist) belong in skills that load when relevant, not in the always-loaded file. A good skill has: a specific `description` saying when to use it, a short `SKILL.md` with the workflow, and longer reference files loaded only when needed.

## 7. Keeping it healthy

- Review the file when the agent makes a mistake: add the missing fact, or remove the line it ignored because the file got too long.
- Delete lines that point to files that no longer exist or contradict each other.
- Treat changes to it like code: in PRs, reviewed.
- After a change, check the agent actually loaded it and follows it on a sample task.
