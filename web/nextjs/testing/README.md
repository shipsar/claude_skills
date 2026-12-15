# Testing skills for Next.js and React web

| Skill | What it does |
| --- | --- |
| [`nextjs-testing`](nextjs-testing/SKILL.md) | Write, fix and review tests for Next.js and React web apps: which level fits each kind of code, Vitest or Jest with React Testing Library, mocks for `next/navigation` and the network, Server Actions, Route Handlers and proxy tests, Playwright e2e against a production build, Cache Components and `instant()`, Playwright's test agents and `playwright-cli`, visual, accessibility and performance checks, and CI. Built from testing guides and skills published by Vercel, Microsoft Playwright, Anthropic, Testing Library and others ([sources](nextjs-testing/SOURCES.md)). |

## Install

```bash
# for every project on this machine
cp -r web/nextjs/testing/nextjs-testing ~/.claude/skills/

# or for one project
cp -r web/nextjs/testing/nextjs-testing <your-app>/.claude/skills/
```

Then ask Claude, for example "Add tests for the checkout page", "Set up Playwright for this Next.js app", "How do I test this Server Action?" or "This e2e test passes locally and fails in CI".

For test strategy, TDD and flaky test policy across stacks, pair it with [`testing/qa/testing-qa`](../../../testing/qa/testing-qa/SKILL.md).

## Layout

```
nextjs-testing/
  SKILL.md                          workflow, levels, rules, output format
  SOURCES.md                        ranked sources, links, licenses, what came from each
  references/
    setup-unit-and-component.md     Vitest or Jest, RTL, user-event, next/* mocks, MSW, what can't be unit tested
    server-code.md                  Server Actions, Route Handlers, proxy, data and auth, caching
    e2e-playwright.md               production-build config, auth state, locators, Next.js specifics, agents, CI
    visual-a11y-and-performance.md  screenshots, ARIA snapshots, axe scans, performance budgets
    review-checklist.md             PR and suite review checklist, grep checks
```
