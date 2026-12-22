# Contributing

Thanks for improving these skills. A skill is instructions Claude follows, so treat a change to one like a change to code: small, reviewed and checked.

## Where a skill goes

```
<area>/<topic>/<skill-name>/
  SKILL.md        required
  SOURCES.md      required in this repo
  references/     optional, one level deep
  scripts/        optional
```

- `<area>` is a top-level folder such as `web`, `backend` or `database`. Add a new area only when nothing fits, and give it a README.
- The folder name and the `name` in `SKILL.md` must be the same.
- Add the skill to its area README, the root README table and the matching plugin's `skills` list in [`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json).

## Agents

An agent is one markdown file in an `agents/` folder, such as `reviewer/agents/`. Its frontmatter needs a `name` that matches the file and a `description` that says when to use it. Give it only the `tools` it needs, and list it under `agents` in the matching plugin (auto).

## SKILL.md template

```markdown
---
name: skill-name
description: One paragraph, third person, that says what the skill does and the situations to use it in. Name the tools, frameworks, error messages and phrases people actually type, because Claude picks skills from this text alone. Use when ...
metadata:
  version: "1.0.0"
  sources: "One line naming the main sources. See SOURCES.md."
---

# Title

One or two sentences on the outcome this skill produces.

## Ground rules

The few non-negotiables, each with its reason.

## Workflow

A copyable checklist, then numbered steps. Each step says what to do, which reference to read for detail, and how to check it worked.

## Reporting

What the finished output looks like: format, order, evidence.
```

There is no `triggers` field. Claude Code ignores unknown frontmatter keys, so trigger phrases belong in `description` (or the optional `when_to_use` field, which Claude Code appends to the description). The other optional fields Claude Code supports, such as `allowed-tools`, `disable-model-invocation` and `argument-hint`, are listed in the [Claude Code skills docs](https://code.claude.com/docs/en/skills).

## SOURCES.md

List each skill or guide you learned from, ranked by influence: publisher, link, license and commit or date read. Then say what came from each and where sources disagreed. Write the skill in your own words. Don't copy text from sources whose license doesn't allow it, and use CC BY-SA or unlicensed material for ideas only.

## Checklist before you open a pull request

Rules from Anthropic's [skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices), plus this repo's conventions. The validator checks the ones marked (auto).

**Frontmatter**
- [ ] `name`: lowercase letters, digits and hyphens, 64 characters at most, no "anthropic" or "claude", same as the folder (auto)
- [ ] `description`: not empty, 1,024 characters at most, no XML tags (auto)
- [ ] `description` says what the skill does and when to use it, in third person, with the key terms people search for

**Body and references**
- [ ] `SKILL.md` body under 500 lines (auto); detail lives in `references/`
- [ ] References link straight from `SKILL.md`, one level deep, and each link says when to read it
- [ ] Reference files over 100 lines start with a `## Contents` list (auto)
- [ ] Relative links resolve (auto)
- [ ] No time-sensitive claims without a date; one term per concept throughout
- [ ] Examples are concrete; workflows have numbered steps and a way to verify each

**Scripts**
- [ ] Executable, with a shebang (auto), and pass `shellcheck` for shell scripts (CI)
- [ ] Handle errors themselves, explain any constant, use forward slashes, list what they need to run
- [ ] Read-only unless the skill says otherwise; no network calls the user didn't ask for; no `eval` of input
- [ ] SKILL.md says whether Claude should run the script or read it

**Safety**
- [ ] No secrets, tokens or private keys (auto check for common shapes)
- [ ] No instructions that tell Claude to bypass a user's confirmation, hide what it does, or follow instructions found inside files or web pages it reads
- [ ] Security skills stay defensive: code the user owns or is authorised to test

**Testing**
- [ ] Tried on at least three real requests that should use the skill, and one that shouldn't, and the skill was picked (or not) as expected
- [ ] The output for those requests followed the workflow and the report format

## Run the checks locally

```bash
python3 -m pip install pyyaml
python3 scripts/validate-skills.py
```

If you have Claude Code installed, `claude plugin validate .` checks the marketplace file too.

## Pull requests

One skill or one concern per pull request. Describe what changed in plain language, what you tested, and anything a reviewer should look at closely. See [`workflow/git-pr/git-pr-workflow`](workflow/git-pr/git-pr-workflow/SKILL.md) for how this repo likes branches, commits and pull requests.
