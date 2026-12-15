# Visual, accessibility and performance checks

## Contents

1. Visual regression
2. ARIA snapshots
3. Automated accessibility scans
4. Performance budgets

## 1. Visual regression

Playwright compares screenshots with `toHaveScreenshot()`.

```ts
test('pricing page looks right', async ({ page }) => {
  await page.goto('/pricing')
  await expect(page.getByRole('heading', { name: 'Pricing' })).toBeVisible()
  await expect(page).toHaveScreenshot('pricing.png', {
    fullPage: true,
    mask: [page.getByTestId('live-visitor-count'), page.locator('time')],
    animations: 'disabled',
  })
})
```

Rules:

- Generate and compare baselines in the same environment (the same Docker image or CI runner). Fonts and anti-aliasing differ between macOS, Windows and Linux, so local baselines fail in CI.
- Mask anything that changes: dates, counters, avatars, ads, random content.
- Freeze time with `page.clock` and seed data so content is stable.
- Keep the set small: key pages and components in their main states. Hundreds of full-page screenshots get approved without being looked at.
- Update baselines on purpose (`npx playwright test --update-snapshots`) and review the image diff in the PR.
- Prefer component-level screenshots (a Storybook story or a test page) for design-system components; page screenshots for layout.

## 2. ARIA snapshots

`toMatchAriaSnapshot()` compares the accessibility tree, which catches structure changes (a heading level, a missing label, a button that became a div) without pixel noise.

```ts
await expect(page.getByRole('navigation', { name: 'Main' })).toMatchAriaSnapshot(`
  - navigation "Main":
    - link "Home"
    - link "Pricing"
    - link "Docs"
    - button "Sign in"
`)
```

Use them for navigation, forms and dialogs. Keep them partial (only the part you care about) so unrelated copy changes do not break them.

## 3. Automated accessibility scans

```ts
import AxeBuilder from '@axe-core/playwright'

test('checkout has no detectable a11y violations', async ({ page }) => {
  await page.goto('/checkout')
  const results = await new AxeBuilder({ page })
    .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'])
    .exclude('#third-party-chat')
    .analyze()
  expect(results.violations).toEqual([])
})
```

- Scan each key page in each important state: empty, filled, error, dialog open.
- Automated scans find a minority of issues. Pair them with keyboard tests (Tab through the form, Enter submits, Escape closes the dialog, focus returns) and the `accessibility/` skills for a manual audit.
- When a violation can't be fixed now, exclude that one rule on that one element with a comment and a ticket, not the whole page.

## 4. Performance budgets

Measure on a production build in a stable environment, and compare against a budget rather than eyeballing numbers.

- **Lighthouse CI** for lab metrics on a few key URLs with assertions (for example LCP under 2.5 s, CLS under 0.1, total blocking time, JS bytes). Run several times and use the median.
- **Bundle size:** check the build output or `@next/bundle-analyzer`; fail the PR when a route's first-load JS grows beyond a set amount.
- **Playwright timing checks** only for coarse regressions (a page that should render content within a few seconds). Browser timings in CI are noisy, so keep thresholds generous.
- **Real-user data** (Core Web Vitals from analytics or `useReportWebVitals`) is the truth; lab tests catch regressions before release.

Load and stress testing of the API behind the site belongs in `backend/testing/backend-testing` (`performance-tests.md`).
