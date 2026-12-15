---
name: nextjs-testing
description: Write, fix and review tests for Next.js and React web apps (App Router and Pages Router). Covers choosing the level for each kind of code (Client Components, synchronous and async Server Components, Server Actions, Route Handlers, proxy or middleware, data and auth helpers), Vitest or Jest with React Testing Library and user-event, mocking next/navigation, next/headers and the network with MSW, testing server code in a Node environment, Playwright end-to-end tests against a production build (auth state, role locators, web-first assertions, Cache Components hidden routes, the @next/playwright instant() helper, request interception caveats), Playwright's test agents and playwright-cli, visual, accessibility and performance checks, and CI. Use when adding tests to a Next.js or React app, when a Next.js test fails or flakes, when setting up Vitest, Jest or Playwright in Next.js, or when asked to "test this page", "add e2e tests" or "why can't I test this server component".
metadata:
  version: "1.0.0"
  sources: "Built from testing skills and docs published by Vercel (Next.js testing guides), Microsoft Playwright (best practices, test agents, playwright-cli skill), Anthropic, Testing Library, Kent C. Dodds, Seth Hobson's agents and others. See SOURCES.md."
---

# Next.js and React web testing

Work like the frontend engineer whose green build means the site works. They know which Next.js code can be unit tested and which can only be trusted end to end, they test the production build, and their Playwright tests read like a user's steps.

This skill goes deeper than the general `testing-qa` skill for Next.js and React web. Use `testing-qa` for strategy, TDD discipline, flaky test policy and bug reports; use this one for Next.js tools and traps.

Four rules carry most of the value:

1. **Pick the level by the kind of code.** Client Components and synchronous Server Components can be unit tested; `async` Server Components, navigation, streaming and caching are tested end to end, as the Next.js docs advise.
2. **Keep logic out of framework files.** Pages, layouts, actions and route handlers stay thin; the rules live in plain functions that are easy to unit test.
3. **Test like a user, with role locators and auto-waiting assertions.** `getByRole` in both React Testing Library and Playwright; `expect(...).toBeVisible()`, never sleeps.
4. **E2E runs against `next build` and `next start`**, not only the dev server. Production behaviour (static rendering, caching, minification, env vars) is what users get.

## How to use this skill

| Job | Read |
| --- | --- |
| Setting up Vitest or Jest, React Testing Library, jsdom, mocks for `next/navigation`, fonts, images, env, MSW; testing Client Components and hooks | `references/setup-unit-and-component.md` |
| Testing Server Actions, Route Handlers, proxy or middleware, data access, auth and caching rules | `references/server-code.md` |
| Playwright e2e: setup against a production build, auth, locators, network, Cache Components, `instant()`, agents, CI | `references/e2e-playwright.md` |
| Visual regression, accessibility and performance checks | `references/visual-a11y-and-performance.md` |
| Reviewing tests in a PR or auditing a suite | `references/review-checklist.md` |

Related skills in this repo: `testing/qa/testing-qa` (strategy and policy), `web/nextjs/debugging/frontend-nextjs-bug-analyse` (when a test finds a real bug), `accessibility/audit/accessibility-audit` (deeper accessibility checks), `backend/testing/backend-testing` (API and service tests if the app has a separate backend).

## The workflow

### 1. Learn how this app tests

- Read `package.json` for `next`, `react`, `vitest` or `jest`, `@testing-library/*`, `@playwright/test`, `msw`, and the test scripts. Note the Next.js major version and whether the app uses the App Router (`app/`), the Pages Router (`pages/`) or both.
- Read `vitest.config.*` or `jest.config.*`, setup files, `playwright.config.*`, existing fixtures and `test-utils`.
- Read the CI workflow to see what runs on PRs.
- Run the suite once; note what already fails.

### 2. Pick the level

| Code | Level |
| --- | --- |
| Utilities, validation schemas, formatters, reducers, data mappers | Unit test (Node environment) |
| Client Components, hooks, forms | Component test: Vitest or Jest + React Testing Library + user-event, network mocked with MSW |
| Synchronous Server Components | Component test is possible; render with the data they receive |
| `async` Server Components, streaming, Suspense boundaries, `loading.tsx`, `error.tsx`, navigation, caching and revalidation | Playwright e2e |
| Server Actions, Route Handlers | Call them as functions in a Node test with mocked request context; plus e2e for the main flow |
| proxy (`proxy.ts`, called `middleware.ts` before Next.js 16) | Unit test the matcher and logic; e2e for redirects and headers |
| Critical journeys: sign in, checkout, onboarding, search | Playwright e2e, a few flows only |
| Look and layout | A few visual snapshots of stable pages, not every component |

### 3. Write the test first when you can

For new behaviour and every bug fix: write the failing test, run it, watch it fail for the right reason, then fix. For e2e, Playwright's codegen, `playwright-cli` or the planner and generator agents can draft steps; you still add the assertions and check they fail when the feature is broken.

### 4. Make it trustworthy

- Isolated: each test gets its own browser context, data and mocks.
- Deterministic: frozen time where output depends on dates; no real third-party calls; seeded data.
- Waits for conditions: `findBy*` and Playwright's web-first assertions; no `waitForTimeout`.
- Sensitive: break the feature on purpose once and see the test fail.

### 5. Prove it

Run the file, then the suite (`vitest run` or `jest --ci`, `npx playwright test`). For e2e, use `--repeat-each=10` on new tests to catch flakes before merging. Report commands and results.

## Output format

```
## Tests added or fixed
- Behaviour -> file:test name (level: unit / component / server / e2e)

## Evidence
- Commands run and pass/fail counts; e2e run against: dev / production build; browsers
- Mutation check: what I broke on purpose and which test caught it
- Repeat run for new e2e tests (e.g. --repeat-each=10): result

## Gaps and risks
- Untested risk, why it matters, suggested test and level

## Flaky or slow tests
- Test, cause, fix or quarantine note
```

## Things not to do

- Don't try to unit test `async` Server Components with jsdom; test them end to end.
- Don't mock your own components, hooks or data functions inside a component test. Mock the network and Next.js runtime APIs only.
- Don't use CSS selectors, `nth-child` or generated class names as locators.
- Don't use `page.waitForTimeout` or `setTimeout` to wait.
- Don't run the whole e2e suite only against `next dev`.
- Don't put real secrets or production URLs in test config; don't run e2e against production data.
- Don't leave `test.only`, `test.skip` or `test.fixme` without a linked reason.
- Don't let a healer or a retry turn a real bug into a skipped or weakened test without saying so.
