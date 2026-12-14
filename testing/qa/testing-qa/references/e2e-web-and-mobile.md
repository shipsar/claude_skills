# End-to-end and component tests: web and mobile

## Contents

1. Choosing journeys
2. Playwright for web
3. Component tests for React and React Native
4. Mobile end-to-end: Maestro and Detox
5. Visual regression
6. Artifacts and debugging failures
7. Driving a browser as an agent for quick checks

## 1. Choosing journeys

End-to-end tests are the slowest and flakiest level, so keep them for journeys that matter: sign up, sign in and out, password reset, the core task, checkout and payment (in test mode), and anything that has broken in production before. Push field-level validation and edge cases down to component or API tests.

Each journey test should:

- start from a known state it creates itself (seed via API, not by clicking through setup screens);
- follow what a real user does, through the real UI;
- assert on what the user sees, at the moments that matter;
- clean up or use unique data so it can run in parallel.

## 2. Playwright for web

Follow Playwright's published best practices:

- **Locators by what users perceive**, in this order: `getByRole` with an accessible name, `getByLabel`, `getByPlaceholder`, `getByText`, then `getByTestId`. Avoid CSS classes, XPath and DOM structure; they break on redesigns. Role-based locators also catch missing accessible names.
- **Web-first assertions** that wait and retry: `await expect(page.getByRole('alert')).toHaveText('Saved')`. Never `expect(await locator.isVisible()).toBe(true)`, which checks once and races.
- **No fixed waits.** Remove `waitForTimeout`. Wait for a locator, a URL, or a response: `await page.waitForResponse(r => r.url().includes('/api/orders') && r.ok())`.
- **Isolation:** each test gets a fresh browser context. Reuse a signed-in state with `storageState` produced by a setup project, not by sharing a page between tests.
- **Control the network you don't own** with `page.route` to stub third-party calls; don't stub your own backend in true end-to-end tests.
- **Chain and filter** to scope: `page.getByRole('listitem').filter({ hasText: 'Order 42' }).getByRole('button', { name: 'Cancel' })`.
- **Page objects or small helpers** for repeated flows, kept thin: they expose user actions (`checkout.payWithTestCard()`), not raw selectors.
- **Cross-browser** projects for Chromium, Firefox and WebKit, plus a mobile viewport project.
- **Lint tests** with the floating-promises rule so a missing `await` fails the build.
- **CI config:** `retries: 2` in CI only (to report flakiness, not hide it), `trace: 'on-first-retry'`, `video: 'retain-on-failure'`, `screenshot: 'only-on-failure'`, `webServer` to start the built app, sharding for long suites, HTML and JUnit reporters, artifacts uploaded on failure.
- Use `expect.soft` when you want to see every failed check in one run.
- Generate starting locators with `npx playwright codegen`, then clean them up.

Accessibility in end-to-end tests: run `@axe-core/playwright` on key pages and fail on serious or critical violations (see `accessibility-audit`).

## 3. Component tests for React and React Native

Testing Library's guiding principle: the more your tests resemble the way the software is used, the more confidence they give.

- Query by role, label and text; use `userEvent` (web) or `fireEvent`/`userEvent` from React Native Testing Library to interact.
- Assert on rendered output and callbacks the user would trigger, not on component state or hook internals.
- Use `findBy*` (async, waits) for things that appear after a fetch; `queryBy*` to assert absence.
- Mock the network with MSW rather than mocking your data-fetching hooks.
- Test the four states of each screen: loading, empty, error and success.
- For React Native, wrap with the real providers (navigation, theme, query client) using a shared `renderWithProviders` helper.

## 4. Mobile end-to-end: Maestro and Detox

- **Maestro**: YAML flows, black-box, works with any React Native, Expo, native or Flutter app, tolerant of timing by default. Quick to write and good for smoke tests of critical flows on simulators, emulators and cloud devices.
- **Detox**: gray-box for React Native; synchronizes with the app's JavaScript thread, network and animations, so tests wait for idle automatically. Stronger for large suites run in CI; more setup.
- Use `testID` (mapped to accessibility identifiers) for elements without good labels, but prefer accessible labels where they exist.
- Reset app state between flows (clear storage, fresh install or a deep link that seeds state).
- Test both iOS and Android; at minimum one small and one large screen.
- Cover permissions prompts, backgrounding and returning, rotating if supported, offline and slow network, push notification taps and deep links.
- For Expo, build a development or preview build for tests; Expo Go is not the production runtime.

## 5. Visual regression

- Use Playwright's `toHaveScreenshot` or a hosted service for design-system components and key pages.
- Make rendering stable first: fixed viewport, fonts loaded, animations disabled, dates and random data frozen, the same OS and browser image in CI.
- Mask dynamic regions. Review every baseline change in the PR like code.

## 6. Artifacts and debugging failures

- Open the Playwright trace (`npx playwright show-trace`) to see each action, the DOM snapshot, console and network at that moment.
- Read the first failure, not the last; later failures often cascade.
- Reproduce locally with the same browser, viewport and `--repeat-each` before changing anything.
- For mobile, keep device logs, screenshots and the video of the failing run.

## 7. Driving a browser as an agent for quick checks

When an agent checks a local web app without a test suite (for example with a Playwright script or a browser tool):

1. Make sure the server is running; start it in the background and wait until the port answers.
2. **Look before you act:** load the page, wait for the network to settle, take a screenshot or read the accessibility tree, and find real selectors from what's there.
3. Then act, and check the result with a screenshot, console errors and failed network requests.
4. Close the browser and stop any server you started.
5. Turn any check worth keeping into a real test in the suite.
