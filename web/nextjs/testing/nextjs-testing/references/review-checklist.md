# Next.js testing review checklist

Use this to review a PR's tests or a project's whole test setup. Report findings as severity, file and line, what is wrong, and the fix.

## Setup

- [ ] One unit runner (Vitest or Jest) with jsdom for components and the Node environment for server code.
- [ ] `@testing-library/jest-dom` matchers loaded; mocks reset between tests.
- [ ] MSW (or similar) with unhandled requests set to error.
- [ ] Playwright runs against `next build && next start`, not `next dev`.
- [ ] Test database and fake third parties; no test touches production services.
- [ ] CI runs lint, type check, unit, then e2e; uploads Playwright reports and traces.

## Coverage of what matters

- [ ] Every Server Action and Route Handler: auth, authorisation, validation, failure and side effects (`server-code.md` §7).
- [ ] Every critical user journey has one e2e test: sign up or sign in, the main money or data flow, and settings.
- [ ] Client components with logic: states, user events, error and empty states.
- [ ] `proxy`/`middleware` decisions and matcher.
- [ ] Not-found and error boundaries.
- [ ] Caching: data updates after a mutation; personalised pages never leak between users.
- [ ] Accessibility scan and keyboard path on key pages.

## Quality

- [ ] Queries by role, label or text; test ids only where nothing else is stable.
- [ ] Assertions on what the user sees, not on component internals, state or class names.
- [ ] No snapshot of a whole component tree as the main assertion.
- [ ] No `waitForTimeout`, no arbitrary `setTimeout`, no `networkidle` waits.
- [ ] No `page.route()` in tests that assert caching.
- [ ] Tests are independent: own data, any order, parallel-safe.
- [ ] Mocks only at boundaries (network, time, `next/navigation`), not of the module under test.
- [ ] Each test name says the behaviour, and a failure message would tell you what broke.

## Quick greps

```bash
grep -rn "waitForTimeout\|setTimeout(r" e2e/ src/ --include=*.ts --include=*.tsx
grep -rn "toMatchSnapshot()" src/ --include=*.test.tsx
grep -rn "test.only\|describe.only\|it.only" e2e/ src/
grep -rn "next dev" playwright.config.*
grep -rn "page.route(" e2e/
grep -rln "use server" app/ src/ | head   # list Server Actions, then check each has tests
```
