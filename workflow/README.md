# Workflow skills

Agent skills for how software gets built and shipped: planning, git and pull requests, and documentation. Each skill merges the best published Claude and agent skills and engineering guides on its subject, credited in its `SOURCES.md`.

| Folder | What's inside |
| --- | --- |
| [`planning/`](planning/) | [`spec-plan-build`](planning/spec-plan-build/SKILL.md): clarify, spec, plan, build in vertical slices, verify with evidence |
| [`git-pr/`](git-pr/) | [`git-pr-workflow`](git-pr/git-pr-workflow/SKILL.md): branches, commits, pull requests, review responses, recovery, releases |
| [`docs/`](docs/) | [`technical-docs`](docs/technical-docs/SKILL.md): Diataxis, READMEs, API docs, ADRs, runbooks, agent instructions, drift audits |

## Install all of them

```bash
for s in workflow/*/*/; do cp -r "$s" ~/.claude/skills/; done
```

## Layout

```
spec-plan-build/
  SKILL.md, SOURCES.md
  references/ clarify-and-spec.md, plan-and-tasks.md, build-and-verify.md
git-pr-workflow/
  SKILL.md, SOURCES.md
  references/ branches-and-commits.md, pull-requests.md, history-and-recovery.md, releases-and-automation.md
technical-docs/
  SKILL.md, SOURCES.md
  references/ doc-types-and-structure.md, templates.md, agent-instructions.md, style-and-review.md
```

Ask Claude, for example: "Interview me and write a spec for team invites", "Split this branch into reviewable PRs and write the descriptions", or "Audit our docs against what changed since v2.2".
