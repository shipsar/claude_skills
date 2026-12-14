# Flaky tests

A flaky test passes and fails on the same code. It is worse than no test: it trains people to ignore red builds and hides real failures.

## Contents

1. Confirm and measure
2. Causes and fixes
3. Quarantine policy
4. Prevention

## 1. Confirm and measure

- Re-run the single test many times: `npx playwright test path --repeat-each=20`, `jest --testNamePattern ... ` in a loop, `pytest --count=50` (pytest-repeat), `go test -count=100 -race`.
- Run it in random order and in parallel with the rest of the suite (`--shard`, `pytest -p randomly`, `jest --randomize`). Many flakes appear only alongside other tests.
- Run under CI-like conditions: fewer CPUs, slow network, a different time zone and locale (`TZ=Pacific/Auckland LANG=tr_TR.UTF-8`).
- Use CI history: tests that passed on retry are flaky. Track them by name with a rate.

## 2. Causes and fixes

| Cause | Typical sign | Fix |
| --- | --- | --- |
| Fixed sleeps and timing | Fails on slow CI machines | Wait for a condition: a locator, an event, a response, a polling helper with timeout |
| Racing async work | Assertion runs before the update | Await the promise; use web-first or `findBy` assertions; await all background work in teardown |
| Shared state | Fails only when run with others | Give each test its own data, context, temp dir and port; reset singletons and module caches |
| Order dependence | Fails in random order | Make each test set up what it needs; remove reliance on earlier tests |
| Real time and dates | Fails at midnight, month end, or in other time zones | Inject or freeze the clock; set `TZ` in tests explicitly |
| Randomness | Rare failures with no pattern | Seed generators; log the seed on failure |
| Network and third parties | Timeouts, rate limits | Stub external calls; keep real-sandbox tests in a separate scheduled job |
| Animations and transitions | Element not clickable, detached | Disable animations in tests; wait for stability; use auto-waiting actions |
| Unordered results | Order of items differs | Sort before asserting, or assert as a set; add `ORDER BY` in code if order matters to users |
| Resource leaks | Later tests slow or failing | Close connections, servers, browsers, timers; check for open handles (`jest --detectOpenHandles`) |
| Floating point | Off by tiny amounts | Compare with a tolerance; use decimal types for money |
| Environment drift | Fails on one runner image | Pin images, browsers and tool versions |
| Real concurrency bugs | Fails under load or `-race` | This is a product bug, not a test bug. Fix the code. |

Always look for the last row first: a "flaky" test is sometimes the only test catching a real race in the product.

## 3. Quarantine policy

- When a test is confirmed flaky and can't be fixed today, quarantine it: tag it (`@flaky`, `test.fixme`, a skip with a reason) so it runs in a separate non-blocking job, and file a ticket with the failure rate, logs and an owner.
- Set a deadline. A quarantined test past its deadline is fixed or deleted with a note on what coverage was lost.
- Never quarantine silently, and never raise the retry count as the fix.
- Never quarantine a test that guards money, security or data integrity without telling the owner.

## 4. Prevention

- Lint for focused tests, missing awaits and `sleep`/`waitForTimeout` in test code.
- Run new or changed tests several times in CI before merge (a "burn-in" step: `--repeat-each=5` on changed files).
- Keep end-to-end tests few and journeys short.
- Review tests for shared state and real-time dependence as strictly as production code.
