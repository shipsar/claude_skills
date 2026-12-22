# claude_skills

Agent skills for Claude.

| Folder | Skills |
| --- | --- |
| [`react-native/`](react-native/) | React Native and Expo, including [`ui-ux/react-native-ui-ux`](react-native/ui-ux/react-native-ui-ux/SKILL.md), [`ui-ux/react-native-humanizer-ui-ux`](react-native/ui-ux/react-native-humanizer-ui-ux/SKILL.md) , [`debugging/frontend-expo-bug-analyse`](react-native/debugging/frontend-expo-bug-analyse/SKILL.md) and [`testing/react-native-testing`](react-native/testing/react-native-testing/SKILL.md) |
| [`web/`](web/) | Next.js and React web apps, including [`nextjs/ui-ux/nextjs-ui-ux`](web/nextjs/ui-ux/nextjs-ui-ux/SKILL.md), [`nextjs/debugging/frontend-nextjs-bug-analyse`](web/nextjs/debugging/frontend-nextjs-bug-analyse/SKILL.md) and [`nextjs/testing/nextjs-testing`](web/nextjs/testing/nextjs-testing/SKILL.md) |
| [`seo/`](seo/) | Search engine optimization, starting with [`audit/seo-audit`](seo/audit/seo-audit/SKILL.md) |
| [`database/`](database/) | Database issue finding, fixing and testing: [`postgresql/postgresql-issues`](database/postgresql/postgresql-issues/SKILL.md), [`mysql/mysql-issues`](database/mysql/mysql-issues/SKILL.md), [`mongodb/mongodb-issues`](database/mongodb/mongodb-issues/SKILL.md) and [`testing/database-testing`](database/testing/database-testing/SKILL.md) |
| [`testing/`](testing/) | Testing across stacks: [`qa/testing-qa`](testing/qa/testing-qa/SKILL.md) for strategy, TDD and QA, plus a deeper testing skill per stack: [`react-native-testing`](react-native/testing/react-native-testing/SKILL.md), [`nextjs-testing`](web/nextjs/testing/nextjs-testing/SKILL.md), [`backend-testing`](backend/testing/backend-testing/SKILL.md) and [`database-testing`](database/testing/database-testing/SKILL.md) |
| [`web/performance/`](web/performance/) | [`web-performance`](web/performance/web-performance/SKILL.md): measure and fix page speed and Core Web Vitals on any web stack |
| [`backend/`](backend/) | APIs, services, workers and jobs: [`bugs/backend-bug-hunter`](backend/bugs/backend-bug-hunter/SKILL.md), [`architecture/backend-architecture`](backend/architecture/backend-architecture/SKILL.md), [`hosting/backend-hosting`](backend/hosting/backend-hosting/SKILL.md), [`server/backend-server-ops`](backend/server/backend-server-ops/SKILL.md), [`code-quality/senior-code-review`](backend/code-quality/senior-code-review/SKILL.md), [`security/backend-security-audit`](backend/security/backend-security-audit/SKILL.md) and [`testing/backend-testing`](backend/testing/backend-testing/SKILL.md) |
| [`accessibility/`](accessibility/) | [`audit/accessibility-audit`](accessibility/audit/accessibility-audit/SKILL.md): WCAG 2.2 AA audits, fixes and CI guards for web and React Native |
| [`workflow/`](workflow/) | How software gets built and shipped: [`planning/spec-plan-build`](workflow/planning/spec-plan-build/SKILL.md), [`git-pr/git-pr-workflow`](workflow/git-pr/git-pr-workflow/SKILL.md) and [`docs/technical-docs`](workflow/docs/technical-docs/SKILL.md) |
| [`writing/`](writing/) | Content writing: [`humanize/human-content-writer`](writing/humanize/human-content-writer/SKILL.md) rewrites any content so it reads as written by a person, and [`detect/ai-content-checker`](writing/detect/ai-content-checker/SKILL.md) reports how likely a text is to be AI-written, with the evidence and limits |
| [`reviewer/`](reviewer/) | [`full-stack-reviewer`](reviewer/full-stack-reviewer/SKILL.md): detects the stack, runs every matching skill here and writes one prioritised report. [`deep-code-audit`](reviewer/deep-code-audit/SKILL.md): a deeper hunt for bugs, security holes, architecture problems and gaps, with four [agents](reviewer/agents/) that find problems and then try to disprove them |

## Install

### As Claude Code plugins

This repo is a plugin marketplace. Each top-level area is one plugin.

```bash
claude plugin marketplace add shipsar/claude_skills
claude plugin install web-skills@shipsar-skills
```

In Claude Code 2.1.275 or later you can also do it in one step from a session: `/plugin install web-skills --marketplace shipsar/claude_skills`.

Plugins: `react-native-skills`, `web-skills`, `backend-skills`, `database-skills`, `seo-skills`, `accessibility-skills`, `testing-skills`, `workflow-skills`, `writing-skills` and `reviewer-skills`. Install `reviewer-skills` together with the areas you use, because the reviewer routes to them. Inside a session, `/plugin` does the same. Plugin skills carry the plugin name as a prefix, for example `/web-skills:web-performance`.

Update later with `claude plugin marketplace update shipsar-skills`.

### By copying folders

Every skill is a self-contained folder. Copy the ones you want into your personal skills folder (all projects) or a project's `.claude/skills/` folder (that repository only):

```bash
git clone https://github.com/shipsar/claude_skills.git
cp -r claude_skills/web/performance/web-performance ~/.claude/skills/
# or every skill in an area
for s in claude_skills/backend/*/*/; do cp -r "$s" ~/.claude/skills/; done
```

To copy the agents as well, put them in `~/.claude/agents/` or a project's `.claude/agents/`:

```bash
cp claude_skills/reviewer/agents/*.md ~/.claude/agents/
```

### On claude.ai

Zip one skill folder (with `SKILL.md` at the top of the folder) and upload it in Claude's settings under Skills.

## How the repo is laid out

```
<area>/<topic>/<skill-name>/
  SKILL.md       frontmatter (name, description) and the core workflow, under 500 lines
  SOURCES.md     what the skill learned from, with licenses and commits
  references/    detail Claude reads only when needed, one level deep
  scripts/       optional helpers Claude can run
```

Claude loads only each skill's name and description at the start of a session; the body and references load when the skill is used, so installing many skills costs little context.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for the SKILL.md template and checklist. Every pull request runs [`scripts/validate-skills.py`](scripts/validate-skills.py), which checks the frontmatter rules, folder names, line limits, contents lists, links, scripts, the plugin marketplace listing and accidental secrets. Run it locally with:

```bash
python3 -m pip install pyyaml
python3 scripts/validate-skills.py
```
