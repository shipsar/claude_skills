# Sources and credits

`git-pr-workflow` merges ideas from the git and pull request skills and guides below, ranked by how much they shaped it. All text here is written fresh; no source file was copied.

Sources were read on 14 December 2026 from their published pages and registry listings. Where a commit was not visible, the column says n/a.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | Engineering Practices: small CLs, writing good CL descriptions, handling reviewer comments | Google | [google.github.io/eng-practices](https://google.github.io/eng-practices/review/developer/cl-descriptions.html) | CC BY 3.0 | n/a |
| 2 | git-workflow-and-versioning, ci-cd-and-automation, shipping-and-launch | Addy Osmani | [github.com/addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | MIT | n/a |
| 3 | git-workflow-skill (branching models, conventions, PR finish, hooks, CI, releases) | netresearch, now published as lufox-digital | [github.com/lufox-digital/git-workflow-skill](https://github.com/lufox-digital/git-workflow-skill) | MIT (code), CC BY-SA 4.0 (content); ideas only | 2853673 |
| 4 | conventional-git (branch naming with types and issue numbers) | Samuel Berthe (samber/cc-skills) | [skills.sh listing](https://skills.sh/samber/cc-skills/conventional-git) | Not stated on the page; ideas only | n/a |
| 5 | Conventional Commits 1.0.0 | Conventional Commits | [conventionalcommits.org](https://www.conventionalcommits.org/en/v1.0.0/) | CC BY 3.0 | n/a |
| 6 | Keep a Changelog 2.0.0 | Olivier Lacan and contributors | [keepachangelog.com](https://keepachangelog.com/en/2.0.0/) | MIT | n/a |
| 7 | finishing-a-development-branch, receiving-code-review, using-git-worktrees | Jesse Vincent (obra/superpowers) | [github.com/obra/superpowers](https://github.com/obra/superpowers) | MIT | n/a |
| 8 | pr (PR bodies with summary, before/after evidence and merge risk) | Matt Pocock | [github.com/mattpocock/skills](https://github.com/mattpocock/skills) | MIT; ideas only | n/a |
| 9 | Semantic Versioning 2.0.0 | Tom Preston-Werner | [semver.org](https://semver.org/) | CC BY 3.0 | n/a |
| 10 | How to Write a Git Commit Message | Chris Beams | [cbea.ms/git-commit](https://cbea.ms/git-commit/) | Ideas only | n/a |

## What came from each

1. **Google:** small, self-contained changes; descriptions that stand alone for future readers with a summary line and context; how to respond to reviewer comments; review within a day.
2. **Addy Osmani:** trunk-based development, atomic commits as save points, quality gates in CI, feature flags and staged rollout.
3. **netresearch:** the menu of branching models, commit types mapped to version bumps, merge strategies, conflict resolution, reflog recovery, hooks and branch protection.
4. **samber:** `<type>/<issue>-<description>` branch names, lowercase and short.
5. **Conventional Commits:** the message structure, types, `!` and `BREAKING CHANGE` footers, trailers.
6. **Keep a Changelog:** principles and change groups, `Unreleased` section, dates and links.
7. **obra/superpowers:** verify tests before finishing a branch and choose merge, PR or keep; evaluate review feedback with technical rigour rather than reflexive agreement; worktrees for isolation.
8. **Matt Pocock:** PR descriptions that show before and after evidence and state merge risk.
9. **SemVer:** what major, minor and patch mean and that a public API must be defined.
10. **Chris Beams:** the subject line rules, imperative mood and explaining why in the body.

## Where the sources disagreed

- **Rebase or merge.** Some guides always rebase; others never rewrite. This skill rebases private branches and merges shared ones.
- **Squash or keep commits.** Squash-merge suits most teams; curated-commit projects rebase-merge. This skill follows the repository's setting and makes the PR title and description good enough to be the squash commit.
- **Conventional Commits everywhere.** Useful when tooling reads it; noise when nothing does. This skill follows the project's history.
