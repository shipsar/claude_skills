# Master checklist

The highest-value checks from every specialist skill in this repository, in risk order. Each section names the specialist that goes deeper. In a PR review, use only the sections the routing picked; in a full audit or release gate, use every section that applies.

Mark each item: pass, fail (becomes a finding), not applicable, or not checked (say why).

## Contents

0. Baseline
1. Security
2. Data and databases
3. Backend correctness
4. Web frontend correctness (Next.js and React)
5. Mobile correctness (React Native and Expo)
6. Tests
7. Hosting, deploys and operations
8. Architecture and code health
9. Accessibility
10. UI/UX
11. Human copy
12. SEO
13. Git, pull request and docs hygiene
14. Spec conformance and done

## 0. Baseline

- [ ] Tests, type check, lint and build run; failures recorded.
- [ ] Dependency audit run (`npm/pnpm/yarn audit`, `pip-audit`, `govulncheck`, `bundle audit`, `cargo audit`); known critical and high vulnerabilities listed.
- [ ] Project rules read: `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`, PR template, lint config.

## 1. Security  (`backend-security-audit`)

- [ ] No secrets in code, git history, client bundles (`NEXT_PUBLIC_*`, `EXPO_PUBLIC_*`), logs or error messages; `.env` files ignored.
- [ ] Every endpoint and server action checks authentication **and** authorization on the server; object-level checks stop user A reaching user B's data by changing an ID (IDOR/BOLA).
- [ ] Admin and internal routes are protected and not reachable from the public internet by accident.
- [ ] All queries parameterised (SQL, NoSQL operator injection, ORM raw queries); no shell, template or `eval` built from input.
- [ ] Input validated at the boundary with a schema; mass assignment blocked (allow-list of writable fields).
- [ ] Outbound requests built from user input are restricted (SSRF): allow-list hosts, block internal ranges and metadata endpoints.
- [ ] File uploads: type and size checked, stored outside the web root or in object storage, names not trusted, no path traversal.
- [ ] Sessions and tokens: secure cookie flags, short-lived tokens, JWT algorithm and signature verified, logout and rotation work; tokens on mobile in secure storage, not AsyncStorage.
- [ ] Passwords hashed with a slow algorithm (argon2id, bcrypt, scrypt); rate limiting and lockout on login, signup, reset and OTP.
- [ ] XSS: no unsanitised `dangerouslySetInnerHTML`, `innerHTML`, `v-html`; CSP set where possible.
- [ ] CSRF protection on cookie-authenticated state changes; CORS not `*` with credentials.
- [ ] Security headers (HSTS, `X-Content-Type-Options`, frame-ancestors) on web responses.
- [ ] Business logic abuse: negative quantities, replayed coupons, race on balances, skipping payment steps.
- [ ] Errors don't leak stack traces or internals to clients; security events are logged without personal data or secrets.
- [ ] Dependencies pinned via lockfile; no abandoned or typosquatted packages; CI actions pinned by SHA or trusted tag.

## 2. Data and databases  (`postgresql-issues`, `mysql-issues`, `mongodb-issues`)

- [ ] Database not exposed publicly; app uses a least-privilege role, not superuser/root; TLS on connections.
- [ ] Backups exist **and a restore has been tested**; point-in-time recovery for production.
- [ ] Migrations are safe on live data: no long table locks on big tables (add column with default, index without `CONCURRENTLY`/online DDL, type changes), backwards compatible with the running app version, reversible or with a rollback plan.
- [ ] Constraints enforce integrity: primary keys, foreign keys, `NOT NULL`, unique constraints where the domain needs them (MongoDB: schema validation and unique indexes).
- [ ] Money as integer cents or decimal/numeric, never float; times as `timestamptz`/UTC; utf8mb4 on MySQL.
- [ ] No N+1 queries; lists paginated (keyset for large tables); no unbounded `SELECT *` or `find({})`.
- [ ] Indexes support the real query patterns (check `EXPLAIN` for hot queries); no obviously missing or duplicate indexes.
- [ ] Counters, balances and stock updated atomically, not read-modify-write; upserts instead of select-then-insert.
- [ ] Transactions short, no network calls inside, retried on serialization/deadlock errors; operations idempotent.
- [ ] Connection pool created once, sized for instances × pool ≤ server limit; serverless uses a pooler.
- [ ] MongoDB: no unbounded arrays or documents near 16 MB; read/write concerns fit the data's importance.

## 3. Backend correctness  (`backend-bug-hunter`, `senior-code-review`)

- [ ] Every external call has a timeout; retries use backoff with jitter and only on retryable errors; retried operations are idempotent (idempotency keys on payments and creates).
- [ ] Partial failure handled: what happens if step 2 of 3 fails (outbox, saga, compensation, or a transaction)?
- [ ] Concurrency: no lost updates or double processing (locks, version columns, unique constraints, queue de-duplication).
- [ ] Queue consumers idempotent; dead-letter handling; poison messages don't block the queue.
- [ ] Errors handled, not swallowed; failures surface to callers with correct status codes; no `catch {}` hiding bugs.
- [ ] Resources released: connections, file handles, streams, timers; no unbounded in-memory caches or listeners.
- [ ] Caches have invalidation and TTLs; stampede protection on hot keys; no cross-user cache leaks.
- [ ] Time zones, daylight saving, month ends and leap years handled; server time is UTC.
- [ ] Validation and limits on payload size, pagination size and rate.
- [ ] Config read and validated at startup; app fails fast on missing config; safe defaults.
- [ ] Deploy order safe: new code works with old schema and old clients during rollout.

## 4. Web frontend correctness  (`frontend-nextjs-bug-analyse`)

- [ ] No hydration mismatches (dates, random values, `window` reads during render, invalid HTML nesting).
- [ ] Server and Client Component boundaries right: no secrets or server-only modules in client code; `"use client"` on leaves only.
- [ ] Caching and revalidation match freshness needs; user-specific data never cached publicly.
- [ ] Data fetching handles loading, error, empty and race conditions (stale responses, aborted requests).
- [ ] Effects have correct dependencies and cleanup; no memory leaks from listeners, intervals or subscriptions.
- [ ] Forms: server-side validation, double-submit prevented, errors shown, state kept on error.
- [ ] Auth checked on the server for every protected route, handler and server action, not only in middleware or the UI.
- [ ] Environment variables: only intended ones public; build-time vs runtime understood.
- [ ] Error boundaries, `not-found` and `error` routes exist; errors reported to monitoring.
- [ ] Bundle: heavy libraries loaded on demand; images and fonts via the framework helpers; Core Web Vitals within budget.

## 5. Mobile correctness  (`frontend-expo-bug-analyse`)

- [ ] No crash paths: optional data guarded, error boundaries, unhandled promise rejections caught and reported.
- [ ] Effects and subscriptions cleaned up; no state updates after unmount; no `setState` per frame in gestures or scroll.
- [ ] Lists virtualised with stable keys; images sized and cached.
- [ ] Network: `response.ok` checked, timeouts, offline and slow network handled, no `localhost` in app code.
- [ ] Secure storage for tokens; no secrets in `EXPO_PUBLIC_*` or the bundle; no sensitive logs in release builds.
- [ ] Safe areas, keyboard avoidance and both platforms (iOS and Android) behave; tested on small and large screens.
- [ ] Navigation and deep links: params validated, auth-gated routes protected, back behaviour correct.
- [ ] Permissions requested in context, denial handled, iOS usage descriptions present.
- [ ] Builds and updates: native config in config plugins (not hand-edited generated folders), runtime version and OTA update compatibility, EAS profiles correct.
- [ ] Dates and time zones, i18n and RTL where supported.

## 6. Tests  (`testing-qa` and the stack testing skills)

- [ ] Risky paths (money, auth, permissions, data writes, migrations) have tests at the right level.
- [ ] Changed behaviour has tests that would fail without the change; bug fixes have regression tests.
- [ ] No skipped, focused or weakened tests without a reason; no fixed sleeps; tests isolated.
- [ ] Integration tests use the real database engine; external services stubbed.
- [ ] Critical user journeys covered end to end; flaky tests tracked, not retried silently.
- [ ] CI runs the same commands as local, on every target platform.
- [ ] React Native (`react-native-testing`): RNTL queries by role or label with `userEvent`; native modules mocked in setup, not per test; e2e flows use `testID` and wait for conditions; release build checked on both platforms.
- [ ] Next.js (`nextjs-testing`): async Server Components, navigation and caching tested in Playwright against `next build`; Server Actions and Route Handlers tested for auth, validation and failures; no `waitForTimeout`.
- [ ] Backend (`backend-testing`): every endpoint has auth, other-tenant, validation and dependency-failure tests; Testcontainers with pinned images; contract tests gate deploys; async tests poll for outcomes.
- [ ] Database (`database-testing`): schema built by migrations; data migrations tested before and after; migration linter run; constraints and RLS policies tested as the app's role.

## 7. Hosting, deploys and operations  (`backend-hosting`, `backend-server-ops`)

- [ ] Reproducible builds; Dockerfile multi-stage, non-root, pinned base image, no secrets in layers, health check.
- [ ] CI/CD: tests gate deploys; promotion between environments; deploys are zero-downtime with a tested rollback.
- [ ] Secrets in a secret manager or platform env, not in repo or images; least-privilege cloud identities.
- [ ] TLS everywhere; DNS and CDN config correct; private networking for databases and internal services.
- [ ] Health and readiness endpoints; graceful shutdown drains in-flight work.
- [ ] Structured logs with request IDs; metrics for rate, errors, duration; traces across services.
- [ ] SLOs defined for key journeys; alerts on symptoms (error rate, latency, burn rate) with runbooks; no noisy alerts.
- [ ] Capacity: pool and worker sizes, autoscaling limits, rate limits; load tested for expected peaks.

## 8. Architecture and code health  (`backend-architecture`, `senior-code-review`)

- [ ] Clear module boundaries; business logic not tangled with framework, transport or storage code.
- [ ] APIs consistent, versioned or backwards compatible; pagination, errors and idempotency designed in.
- [ ] Consistency across services handled deliberately (outbox, sagas), not hoped for.
- [ ] No needless complexity: premature abstraction, dead code, duplicated logic, giant functions or files.
- [ ] Names say what things are; comments explain why; public interfaces documented.
- [ ] Big decisions recorded (ADRs); the design fits the scale and team.
- [ ] Dependencies justified, maintained and not duplicating each other.

## 9. Accessibility  (`accessibility-audit`)

- [ ] Interactive elements native or with full keyboard support; every control has an accessible name including its visible label.
- [ ] Keyboard path complete; focus visible and not hidden; dialogs trap and return focus.
- [ ] Forms labelled; errors in text, linked, announced; paste and password managers allowed.
- [ ] Contrast: text 4.5:1, UI parts 3:1, in every theme; color never the only signal.
- [ ] Works at 200% zoom, 320 px width and the largest mobile text sizes.
- [ ] Targets at least 24 px (44 pt / 48 dp on touch); dragging has an alternative.
- [ ] Images have suitable alt text; status messages announced; reduced motion respected.
- [ ] Automated axe or lint checks run in CI.

## 10. UI/UX  (`nextjs-ui-ux`, `react-native-ui-ux`)

- [ ] Each screen's purpose and primary action are clear at a glance on small and large screens.
- [ ] Loading, empty, error and success states all designed; long and missing data handled.
- [ ] Design tokens used; no raw colors, sizes or one-off spacing in components; consistent spacing steps and radii.
- [ ] Dark mode intentional; platform idioms respected on iOS and Android; safe areas handled.
- [ ] Motion purposeful, using transform and opacity, respecting reduced motion; pressed and hover feedback present.
- [ ] Shareable state in the URL on web; no layout shift; perceived performance good (skeletons, optimistic updates where safe).
- [ ] None of the "generic AI UI" tells listed in the UI skills (identical card grids, gradient blobs, filler copy, centred everything).

## 11. Human copy  (`react-native-humanizer-ui-ux`)

- [ ] Buttons name the action ("Save changes", not "Submit" or "OK").
- [ ] Errors say what happened and how to fix it, without blame or codes alone.
- [ ] Empty states explain what goes here and offer the next step.
- [ ] Consistent voice; tone fits the moment (no jokes in errors about money or data loss).
- [ ] No AI-writing tells: filler, hype words, em-dash overuse, "Oops!", invented data, lorem ipsum.
- [ ] Inclusive, plain language; permission and notification prompts explain the benefit honestly.

## 12. SEO  (`seo-audit`), public sites only

- [ ] Pages that should rank return 200, are crawlable (robots.txt) and indexable (no stray `noindex`); private pages aren't.
- [ ] One canonical URL per piece of content; canonical, sitemap, internal links and redirects agree.
- [ ] Server-rendered HTML contains the content, title, description and links (not only after client JavaScript).
- [ ] Unique, descriptive titles and meta descriptions; Open Graph and social cards.
- [ ] Structured data valid and matching visible content; hreflang correct for multilingual sites.
- [ ] Core Web Vitals good on mobile; images optimised with alt text.
- [ ] Soft 404s, redirect chains and staging or preview environments leaking into the index checked.

## 13. Git, pull request and docs hygiene  (`git-pr-workflow`, `technical-docs`)

- [ ] PR does one thing and is a reviewable size; noise (formatting, renames) separated.
- [ ] Description states before and after, why, how it was tested and the risk and rollback.
- [ ] Commits are atomic with messages that explain why (or the PR title is a good squash message).
- [ ] No debug code, commented-out code, stray files, secrets or large binaries.
- [ ] README, setup instructions, API docs, config docs and changelog updated for behaviour changes; examples run.
- [ ] `CLAUDE.md`/`AGENTS.md` updated if commands or conventions changed.

## 14. Spec conformance and done  (`spec-plan-build`)

- [ ] Every acceptance criterion in the spec or issue is met, with evidence (test, output, screenshot).
- [ ] Nothing built that the spec didn't ask for, without a note.
- [ ] Assumptions and known gaps are stated.
- [ ] The claim "done" is backed by commands run and their output.
