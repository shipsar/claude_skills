# Sources and credits

`nextjs-testing` merges the testing skills and guides below, ranked by how much they shaped it. All text is written fresh in our own words; no source file was copied. Code examples are our own, written against the documented APIs.

Read on 15 December 2026 from the published repositories and pages. "How read" says whether the full source or only a listing was available.

## Ranked sources

| # | Source | Publisher | Link | License | How read |
| --- | --- | --- | --- | --- | --- |
| 1 | Next.js testing guides: overview, Vitest, Jest, Playwright (including Cache Components, `instant()` and request interception) | Vercel | [nextjs.org/docs/app/guides/testing](https://nextjs.org/docs/app/guides/testing) (source in [vercel/next.js](https://github.com/vercel/next.js) `docs/01-app/02-guides/testing`) | MIT repository; ideas and API names | Full pages |
| 2 | Playwright best practices and Test Agents (planner, generator, healer) | Microsoft | [playwright.dev/docs/best-practices](https://playwright.dev/docs/best-practices), [playwright.dev/docs/test-agents](https://playwright.dev/docs/test-agents) (source in [microsoft/playwright](https://github.com/microsoft/playwright) `docs/src`) | Apache-2.0 | Full pages |
| 3 | `playwright-cli` agent skill and its test generation reference | Microsoft | [github.com/microsoft/playwright-cli](https://github.com/microsoft/playwright-cli) (`skills/playwright-cli`) | Apache-2.0 | Full SKILL.md and reference |
| 4 | `webapp-testing` skill | Anthropic | [github.com/anthropics/skills](https://github.com/anthropics/skills) (`skills/webapp-testing`) | Apache-2.0 | Full SKILL.md |
| 5 | Guiding principles and query priority | Testing Library | [testing-library.com/docs/guiding-principles](https://testing-library.com/docs/guiding-principles), [testing-library.com/docs/queries/about](https://testing-library.com/docs/queries/about) | MIT | Already used by `testing-qa`; re-checked |
| 6 | `javascript-testing-patterns` and `e2e-testing-patterns` | Seth Hobson, wshobson/agents | [github.com/wshobson/agents](https://github.com/wshobson/agents) | MIT | Full SKILL.md files |
| 7 | `test-driven-development` and its testing anti-patterns | obra/superpowers | [github.com/obra/superpowers](https://github.com/obra/superpowers) | MIT | Full files |
| 8 | Accessibility testing with axe in Playwright | Microsoft (Playwright docs), Deque (`@axe-core/playwright`) | [playwright.dev/docs/accessibility-testing](https://playwright.dev/docs/accessibility-testing) | Apache-2.0 / MPL-2.0 (package); ideas only | Known API, re-checked against the package name |

## What came from each

1. **Vercel, Next.js testing guides:** async Server Components are not supported by Vitest or Jest, so test them end to end; jsdom lacks the App Router navigation runtime, so mock `next/navigation` in unit tests and test navigation in Playwright; run Playwright against a production build; `next/jest` and the Vitest config; the newer Node.js line that current Vitest and jsdom need; Cache Components leaving earlier pages hidden in the DOM and the advice to use `getByRole` or visible filters; the experimental `instant()` helper, when it needs the testing API turned on, and turning it on only for the test server; `page.route()` disabling the HTTP cache and why that makes `next dev` skip caches and Instant Navigation validation.
2. **Microsoft, Playwright best practices and Test Agents:** test user-visible behaviour; isolated tests; don't test third-party sites you don't control; user-facing locators with chaining and filtering; web-first assertions over manual ones; traces on CI; parallelism and sharding; keeping Playwright up to date; installing only the browsers you need on CI; linting tests for missing `await`. Test Agents: the planner, generator and healer loop, the seed test and `specs/` plans, and `init-agents --loop=claude`.
3. **Microsoft, playwright-cli skill:** each CLI action prints the matching Playwright code, so tests are built from steps that worked; generating locators; ARIA snapshot assertions.
4. **Anthropic, webapp-testing:** look at the rendered page before writing selectors; helper that starts the dev server before a script runs; capture console logs and screenshots while debugging.
5. **Testing Library:** tests that resemble use give confidence; query priority (role, label, text, test id last).
6. **wshobson:** what belongs at each level; MSW for network mocks in unit tests; e2e tests independent with their own data and clean-up; page objects and fixtures.
7. **obra/superpowers:** watch every new test fail before making it pass; don't test mock behaviour; don't add test-only methods to production code.
8. **Playwright and axe:** run axe scans per page and state with WCAG tags, and treat automated scans as a floor, not a full audit.

## Where the sources disagreed

- **Waiting for `networkidle`.** Anthropic's `webapp-testing` tells scripts to wait for `networkidle` before inspecting a dynamic page. Playwright's best practices prefer web-first assertions that wait for a specific element. We kept `networkidle` out of tests (it is slow and unreliable with streaming, polling and analytics) and allow it only in one-off exploration scripts.
- **Dev server or production build.** Anthropic's helper and the Playwright `webServer` examples often start a dev server; the Next.js Playwright guide runs against a production build. We default to `next build` and `next start` for the suite, and allow `next dev` for quick local exploration.
- **Mocking the network in e2e.** Playwright documents `page.route()` widely; the Next.js docs warn that it turns off the HTTP cache and changes what Next.js does. We use it only for browser-side requests in tests that don't assert caching, and fake server-side calls with stub services.
