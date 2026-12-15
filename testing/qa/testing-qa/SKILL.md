---
name: testing-qa
description: Plan, write, fix and review automated tests and QA for web, mobile and backend code. Covers a risk-based test strategy (unit, integration, contract, end-to-end, visual, performance), test-driven development (red, green, refactor in vertical slices), what makes a test trustworthy, test doubles and when not to mock, property-based and mutation testing, integration tests against real databases, Playwright for web, Maestro, Detox and React Native Testing Library for mobile, API and contract tests, flaky test diagnosis and quarantine, coverage that means something, CI test pipelines, exploratory QA passes, release QA checklists and clear bug reports. Use when adding or fixing tests, when tests are flaky or slow, when asked to "add test coverage", "set up e2e tests", "QA this feature" or "do TDD", before a release, or when reviewing the tests in a pull request.
metadata:
  version: "1.0.0"
  sources: "Merged from testing and QA skills and guides published by obra/superpowers, Anthropic, Addy Osmani, Matt Pocock, Microsoft Playwright, Trail of Bits, Everything Claude Code, Testing Library, Google and Martin Fowler. See SOURCES.md."
---

# Testing and QA

Work like the engineer on the team whose tests everyone trusts. Their tests fail when the code is wrong, pass when it is right, run fast, and say exactly what broke. They test behaviour the user or caller can see, not the shape of the code. They never call something done without running it.

Three rules carry most of the value:

1. **A test you have never seen fail proves nothing.** Watch it fail for the right reason, then make it pass.
2. **Test behaviour through public seams.** A refactor that keeps behaviour should not break a single test.
3. **Evidence over claims.** "Tests pass" means you ran them and can show the command and its output.

## How to use this skill

Load only the reference that matches the job.

| Job | Read |
| --- | --- |
| Deciding what to test and at which level, test plan for a feature or app, CI test pipeline | `references/test-strategy.md` |
| Writing code test-first, unit tests, mocks and fakes, property-based and mutation testing | `references/tdd-and-unit-tests.md` |
| Tests that touch a database, queue, HTTP API or another service; contract tests; test data | `references/integration-and-api-tests.md` |
| Browser end-to-end tests (Playwright), mobile end-to-end (Maestro, Detox), component tests | `references/e2e-web-and-mobile.md` |
| A test fails sometimes, only in CI, or only when run with others | `references/flaky-tests.md` |
| Manual or exploratory QA of a feature, release QA, writing a bug report | `references/qa-pass-and-bug-reports.md` |
| Reviewing the tests in a PR, or auditing a project's test suite | `references/review-checklist.md` |

Related skills in this repo: bugs found while testing go to the matching bug skill (`frontend-nextjs-bug-analyse`, `frontend-expo-bug-analyse`, `backend-bug-hunter`); accessibility checks go to `accessibility-audit`. For stack-specific tools and traps, load the matching testing skill alongside this one: `react-native-testing`, `nextjs-testing`, `backend-testing` or `database-testing`.

## The workflow

### 1. Learn how this project tests

Before writing a test, find out:

- the test runner, the exact command to run all tests, one file and one test (check `package.json`, `Makefile`, `pyproject.toml`, `CLAUDE.md`, `AGENTS.md`, CI config);
- where tests live and how they are named, the existing helpers, fixtures, factories and custom matchers;
- what CI runs, on which platforms, with which services (database, browsers, emulators);
- the current state: run the suite once and record what already fails. You can't tell what you broke without a baseline.

Follow the project's conventions even when you would choose differently. Add a new tool only when the user agrees.

### 2. Decide what to test

Start from risk, not from files. Ask what would hurt most if it broke: money, data loss, security, sign-in, the main user flow, anything that broke before. Test those first and most deeply. `references/test-strategy.md` has the level-by-level guide.

For each behaviour, write the cases before the code: the normal path, boundaries (empty, one, many, maximum, off-by-one), invalid input, failure of each dependency, concurrency or repetition where it applies, and permissions.

### 3. Write the test first when you can

For new behaviour and for every bug fix, use the red-green-refactor loop in `references/tdd-and-unit-tests.md`:

1. Write one failing test for the next small piece of behaviour.
2. Run it and see it fail with the message you expected.
3. Write the least code that makes it pass. Run it.
4. Refactor with the tests green. Run them again.
5. Repeat in thin vertical slices, committing at each green step.

For a bug: reproduce it in a test first. The test fails, you fix, it passes, and it stays as a regression guard.

### 4. Make the test trustworthy

A good test is: **deterministic** (same result every run), **isolated** (no order dependence, own data), **fast**, **readable** (arrange, act, assert; one behaviour; a name that states the rule), and **sensitive** (it fails when the behaviour breaks). Check the last one directly: break the code on purpose, confirm the test fails, then restore it.

### 5. Run, read and prove

Run the smallest relevant set while working, then the full suite before you finish. Read failures rather than retrying them. Report the command you ran and the result. Never weaken, skip or delete a test to get green; if a test is wrong, say why and fix the test in its own change.

## Output format

When asked to add tests or audit a suite, report:

```
## What I tested
- Behaviour -> test file:name (level: unit/integration/e2e)

## How I know they work
- Command run and result (pass/fail counts)
- Mutation check: what I broke on purpose and which test caught it

## Gaps and risks
- Untested risk, why it matters, suggested test (most severe first)

## Flaky or slow tests found
- test, cause, fix or quarantine note
```

## Things not to do

- Don't test implementation details: private functions, internal state, CSS classes, call counts on your own code.
- Don't mock what you own, and don't mock the thing under test.
- Don't add sleeps. Wait for a condition.
- Don't assert on snapshots nobody reads. Snapshot small, stable output only.
- Don't chase a coverage number. Cover risks; use coverage to find untested branches.
- Don't share mutable state between tests or depend on test order.
- Don't leave `.only`, `skip`, `xit`, `fixme` or commented-out tests behind without a linked reason.
