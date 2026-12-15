# End-to-end tests with Playwright

## Contents

1. Config that tests what ships
2. Signing in once
3. Locators and assertions
4. Next.js specifics (Server Components, Cache Components, streaming)
5. Network mocking and its catch
6. Test data
7. Writing tests with an agent
8. Flakiness and CI

## 1. Config

Run e2e against a production build. `next dev` compiles on demand, skips some caching and shows dev overlays, so it hides bugs and adds timeouts.

```ts
// playwright.config.ts
import { defineConfig, devices } from '@playwright/test'

const PORT = 3100

export default defineConfig({
  testDir: './e2e',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  reporter: process.env.CI ? [['html', { open: 'never' }], ['github']] : 'list',
  use: {
    baseURL: `http://localhost:${PORT}`,
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
  },
  webServer: {
    command: `npm run build && npm run start -- -p ${PORT}`,
    url: `http://localhost:${PORT}`,
    reuseExistingServer: !process.env.CI,
    timeout: 180_000,
    env: { NODE_ENV: 'production', DATABASE_URL: process.env.E2E_DATABASE_URL ?? '' },
  },
  projects: [
    { name: 'setup', testMatch: /.*\.setup\.ts/ },
    { name: 'chromium', use: { ...devices['Desktop Chrome'], storageState: 'e2e/.auth/user.json' }, dependencies: ['setup'] },
    { name: 'mobile-safari', use: { ...devices['iPhone 15'], storageState: 'e2e/.auth/user.json' }, dependencies: ['setup'] },
  ],
})
```

- `retries` in CI only, and a retried pass is still a bug report (Playwright marks it "flaky").
- Point the app at a test database and test doubles for payment, email and SMS providers. Never at production services.
- Add `e2e/.auth/` to `.gitignore`.

## 2. Signing in once

```ts
// e2e/auth.setup.ts
import { test as setup, expect } from '@playwright/test'

setup('sign in', async ({ page }) => {
  await page.goto('/sign-in')
  await page.getByLabel('Email').fill(process.env.E2E_USER_EMAIL!)
  await page.getByLabel('Password').fill(process.env.E2E_USER_PASSWORD!)
  await page.getByRole('button', { name: 'Sign in' }).click()
  await expect(page.getByRole('heading', { name: 'Dashboard' })).toBeVisible()
  await page.context().storageState({ path: 'e2e/.auth/user.json' })
})
```

- One saved state per role (user, admin). Tests that change account settings get their own fresh user so parallel tests do not collide.
- Test the sign-in page itself in its own spec without saved state.
- With a third-party auth provider, sign in through an API or a test-only provider in the test environment; never automate the real provider's login page.

## 3. Locators and assertions

Prefer what a user or a screen reader sees:

1. `getByRole('button', { name: 'Save' })`
2. `getByLabel('Email')`, `getByPlaceholder`, `getByText`
3. `getByTestId('order-row')` when nothing user-facing is stable
4. CSS or XPath only as a last resort

Use web-first assertions; they retry until a timeout:

```ts
await expect(page.getByRole('alert')).toHaveText('Saved')
await expect(page).toHaveURL(/\/orders\/\d+$/)
await expect(page.getByRole('row')).toHaveCount(3)
```

Never `page.waitForTimeout(…)`. Never read a value and assert it with a plain `expect(await …)` when a locator assertion exists, because it does not retry.

Chain and filter instead of `nth()`:

```ts
const row = page.getByRole('row').filter({ hasText: 'Invoice 1042' })
await row.getByRole('button', { name: 'Pay' }).click()
```

Each test starts from a clean page and its own data. Tests must pass in any order and in parallel.

## 4. Next.js specifics

- **Async Server Components and Server Actions** are covered here, not in unit tests. Write at least one flow per Server Action that a user triggers: submit the form, assert the result and the revalidated page.
- **Streaming and Suspense:** assert the fallback (skeleton) appears, then the content. Assert on the final content with a web-first assertion; do not wait for `networkidle`.
- **Cache Components keep earlier routes in the DOM, hidden,** so the browser can show them instantly on back navigation. A `getByText('Orders')` may match a hidden copy. Use role locators (they skip hidden elements), or add `.filter({ visible: true })` / `:visible`, and scope to `main`.
- **Instant navigation checks:** Next.js publishes an experimental `instant()` helper in `@next/playwright` to assert what a page shows before dynamic data arrives. It works in `next dev` with Cache Components; for `next build` and `next start` the docs have you turn on `experimental.exposeTestingApiInProductionBuild` from an environment variable (for example `EXPOSE_TESTING_API=1`) set only when building and starting the test server. To check a loading state, wrap the navigation in `instant()` rather than delaying a request with `page.route()`. Check the docs for your Next.js version before using it, and never expose the testing API in a production deployment.
- **Navigation:** click real `<Link>`s and assert `toHaveURL` plus the new heading. This is where client-side routing, prefetch and `useRouter` bugs show up.
- **Errors:** visit a missing id and assert the `not-found` page; force a server error in the test environment and assert the `error.tsx` boundary shows a friendly message, not a stack trace.
- **Metadata:** assert `page.title()` and key `<meta>` tags on important pages (`seo/` skills cover the rest).

## 5. Network mocking and its catch

`page.route()` intercepts browser requests only. It cannot see fetches made by Server Components or Server Actions on the Next.js server. To fake those, point the server at a stub service (MSW in a test server, WireMock, or a test double of the provider) through environment variables.

When you do use `page.route()` or `browserContext.route()`, the browser HTTP cache is turned off for that page, even if no request matches, and Chromium sends `Cache-Control: no-cache`. That changes caching behaviour, so do not use it in tests that assert caching or instant navigation. The Next.js docs also note that `next dev` bypasses caches and skips instant navigation validation, another reason to run e2e on a build.

## 6. Test data

- Seed through an API or a database script in a `beforeAll`/fixture, not through the UI (except the flow under test).
- Give every test unique data (`order-${test.info().workerIndex}-${Date.now()}`) or its own tenant.
- Clean up in the fixture's teardown, or reset the database per CI run.
- Wrap shared setup in Playwright fixtures:

```ts
export const test = base.extend<{ project: { id: string } }>({
  project: async ({ request }, use) => {
    const res = await request.post('/api/test/projects', { data: { name: `p-${Date.now()}` } })
    const project = await res.json()
    await use(project)
    await request.delete(`/api/test/projects/${project.id}`)
  },
})
```

Test-only API routes must be compiled out or blocked outside the test environment; add a test that checks they return 404 in production mode.

## 7. Writing tests with an agent

Playwright publishes Test Agents (planner, generator, healer) and a `playwright-cli` agent skill. Useful loop:

1. **Plan:** explore the running app and write a plain-language test plan (Playwright's planner writes Markdown specs under `specs/`, starting from a `seed.spec.ts` that sets up the page).
2. **Generate:** turn one plan into a spec. With `playwright-cli`, each action you take prints the matching Playwright code, so copy what worked rather than guessing locators.
3. **Heal:** when a test fails, replay it, inspect the page and fix the locator or wait. A heal that only loosens an assertion or adds a sleep is not a fix.

Set up agent definitions with `npx playwright init-agents --loop=claude` (check the docs for the current flag). Review every generated test like human code: it must assert user-visible outcomes, not just that clicks did not throw.

To debug one failing test interactively, run it under the debugger (`npx playwright test --debug`), or open the trace from CI: `npx playwright show-trace trace.zip`.

## 8. Flakiness and CI

- Run new or changed tests many times before merging: `npx playwright test e2e/checkout.spec.ts --repeat-each=20 --workers=4`.
- Shard large suites: `npx playwright test --shard=1/4` per CI job, then merge reports.
- Upload the HTML report and traces as CI artifacts.
- Install browsers with `npx playwright install --with-deps chromium` and cache them.
- Common causes: shared data between tests, asserting before hydration (wait for an element that only appears when interactive, or for the action's visible result), animations (`reducedMotion: 'reduce'` in `use`), time and time zones (`timezoneId`, `locale`, `page.clock`), third-party scripts (block analytics in tests).
- Quarantine a flaky test with `test.fixme` and a ticket, never by raising timeouts across the suite.
