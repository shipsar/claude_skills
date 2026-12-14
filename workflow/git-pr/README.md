# Git and pull request skills

| Skill | What it does |
| --- | --- |
| [`git-pr-workflow`](git-pr-workflow/SKILL.md) | Branching models and names, atomic commits and messages (Conventional Commits), rebasing and conflicts, small focused pull requests with good descriptions, answering review, merge strategies, recovery with reflog, safe force pushes, secrets in history, SemVer, changelogs, hooks and CI gates. Merged from ten sources by Google, Addy Osmani, netresearch, Conventional Commits, Keep a Changelog and others ([sources](git-pr-workflow/SOURCES.md)). |

## Install

```bash
cp -r workflow/git-pr/git-pr-workflow ~/.claude/skills/
```

Then ask Claude, for example "Clean up my branch into atomic commits and open a PR description" or "I force-pushed over my work, help me get it back".
