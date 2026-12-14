# Testing and QA skills

| Skill | What it does |
| --- | --- |
| [`testing-qa`](testing-qa/SKILL.md) | Plan, write, fix and review tests and QA for web, mobile and backend: risk-based strategy, test-driven development, unit, integration, contract and end-to-end tests (Playwright, Maestro, Detox, Testing Library), flaky test fixes, exploratory QA, release checklists and bug reports. Merged from eleven sources by obra/superpowers, Microsoft Playwright, Anthropic, Addy Osmani, Trail of Bits, Google and others ([sources](testing-qa/SOURCES.md)). |

## Install

```bash
# for every project on this machine
cp -r testing/qa/testing-qa ~/.claude/skills/

# or for one project
cp -r testing/qa/testing-qa <your-app>/.claude/skills/
```

Then ask Claude, for example "Add tests for the checkout service, test-first", "Our e2e suite is flaky, find out why" or "QA the new onboarding flow before release".

## Layout

```
testing-qa/
  SKILL.md                         workflow, rules, output format
  SOURCES.md                       the sources, links, licenses, what came from each
  references/
    test-strategy.md               levels, pyramid or trophy, risk planning, CI pipeline, coverage
    tdd-and-unit-tests.md          red-green-refactor, good unit tests, doubles, property and mutation testing
    integration-and-api-tests.md   real databases, test data, API, contract and queue tests
    e2e-web-and-mobile.md          Playwright, component tests, Maestro, Detox, visual tests
    flaky-tests.md                 causes, fixes and quarantine policy
    qa-pass-and-bug-reports.md     exploratory sessions, release QA, bug reports, severity
    review-checklist.md            PR test review and suite audit, grep checks
```
