---
name: git-pr-workflow
description: Use git and pull requests the way strong teams do. Covers branching models (trunk-based, GitHub Flow, release branches) and branch naming, small atomic commits as save points, commit messages (Conventional Commits, the 50/72 rule, explaining why), keeping branches current with rebase or merge, conflict resolution, writing pull requests reviewers can approve quickly (size, description with before and after, risk and test evidence), responding to review feedback, merge strategies, CI and branch protection gates, semantic versioning, changelogs and release notes, hooks, recovering from mistakes with reflog, and safety rules for history rewriting, force pushes and secrets. Use when committing, branching, rebasing, opening or describing a pull request, splitting a big change, answering review comments, cutting a release, writing a changelog, or when git is in a mess.
metadata:
  version: "1.0.0"
  sources: "Merged from git and pull request skills and guides published by Google, Addy Osmani, netresearch, samber, Matt Pocock, obra/superpowers, Conventional Commits, Keep a Changelog, Semantic Versioning, GitHub and Chris Beams. See SOURCES.md."
---

# Git and pull request workflow

Work like the engineer whose history reads like a story and whose pull requests get approved the same day. Their commits are small and explain why. Their pull requests are focused, explain the change and the risk, and show proof that it works. They never lose anyone's work.

## How to use this skill

| Job | Read |
| --- | --- |
| Branching model, branch names, commits and commit messages | `references/branches-and-commits.md` |
| Opening, sizing, describing and updating a pull request; answering review | `references/pull-requests.md` |
| Rebasing, conflicts, undoing mistakes, force pushes, secrets in history | `references/history-and-recovery.md` |
| Versioning, changelogs, release notes, tags, hooks and CI gates | `references/releases-and-automation.md` |

Related skills: `spec-plan-build` for planning the work; `senior-code-review` and `full-stack-reviewer` for reviewing it; `technical-docs` for changelogs and docs.

## Before anything: read the project's rules

Check `CONTRIBUTING.md`, `CLAUDE.md`/`AGENTS.md`, the PR template (`.github/pull_request_template.md`), commitlint or hook config, branch protection, and the last 20 commit messages (`git log --oneline -20`). Follow the house style even if it differs from the defaults here.

## The everyday loop

1. **Sync:** `git fetch origin` and branch from the latest default branch: `git switch -c feat/42-short-name origin/main`.
2. **Commit small:** each commit is one logical change that builds and passes tests. Stage deliberately (`git add -p`), review `git diff --staged` before committing.
3. **Message:** a subject that says what changes, a body that says why (format in `references/branches-and-commits.md`).
4. **Stay current:** rebase your own unpublished branch on the default branch often; resolve conflicts early while they're small.
5. **Open the PR early as a draft** if you want feedback; mark it ready when checks pass and the description is complete.
6. **Describe it** with what, why, how it was tested, and the risk (template in `references/pull-requests.md`).
7. **Respond to review** with fixes or reasons, push follow-up commits, and re-request review.
8. **Merge** with the project's strategy once approved and green; delete the branch.

## Safety rules

- Never force-push to a shared branch (main, release branches, someone else's branch). On your own branch, use `git push --force-with-lease`, never plain `--force`.
- Never rewrite history that others have pulled.
- Never commit secrets, `.env` files, credentials, keys or large binaries. Check the staged diff. If a secret was pushed, rotate it first, then clean history (see `references/history-and-recovery.md`).
- Never bypass hooks or CI (`--no-verify`, skipping checks) to get a change in. Fix the failure.
- Don't mix unrelated changes in one commit or PR; formatting sweeps go in their own PR.
- Before destructive commands (`reset --hard`, `clean -fd`, `branch -D`, `rebase`), check `git status` and make sure work you care about is committed or stashed. `git reflog` can recover most commits; it can't recover files that were never committed.
- Don't push, open PRs, merge or tag releases on someone's behalf unless they asked you to.
