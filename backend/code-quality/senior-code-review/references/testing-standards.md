# Testing standards for backends

## What a good backend test suite has

| Layer | What it tests | Speed | Notes |
| --- | --- | --- | --- |
| Unit | Domain logic, pure functions, value objects, edge cases | Milliseconds | No I/O; most numerous |
| Integration | Repositories and SQL, transactions, migrations, cache and queue adapters, HTTP handlers with real middleware | Seconds | Real database engine in a container (same major version as production), not an in-memory substitute with different behaviour |
| Contract | API and event contracts between services or with clients | Seconds | Consumer-driven contracts or schema checks in CI |
| End-to-end | A few critical user journeys through the deployed stack | Minutes | Few; smoke tests after deploy |
| Non-functional | Load, soak, chaos, security scans | Scheduled | Before launches and big changes |

## A test is good when

- It fails if the behaviour it protects is broken. (Mutation testing, or temporarily breaking the code, checks this.)
- It tests behaviour through a public interface, not private implementation details, so refactors don't break it.
- Its name states the behaviour: `rejects_refund_larger_than_charge`.
- It is deterministic: no real clock (inject time), no real network, no random without a seed, no dependence on test order or shared state.
- It is readable as documentation: arrange, act, assert; one behaviour per test; minimal setup through builders or factories.
- It runs fast enough that people run it.

## What to test in backend code specifically

- Validation: each rule, plus unknown and extra fields.
- Authorization: the owner can, another user can't, another tenant can't, an admin can (when intended).
- Error paths: dependency timeouts, failures and malformed responses; database constraint violations; retries exhausted.
- Idempotency: the same request or message twice has one effect.
- Concurrency for critical invariants: two parallel operations on the same resource (with a barrier or by running many in parallel).
- Time: around midnight, month ends, DST changes, leap days, in the user's zone.
- Money: rounding, currency, zero and negative amounts.
- Pagination: first page, last page, empty, items inserted while paging.
- Migrations: up on a copy of realistic data; compatibility of old code with new schema.

## Test smells

| Smell | Problem | Fix |
| --- | --- | --- |
| Mocks of everything | Tests pass while the real integration fails | Use real adapters in integration tests; mock only at true boundaries (third-party APIs) |
| Asserting on mocks being called rather than on outcomes | Couples to implementation | Assert results and state |
| `sleep()` in tests | Slow and flaky | Wait for a condition with a timeout; use fake timers |
| Shared fixtures mutated by tests | Order-dependent failures | Fresh data per test; transactions rolled back per test |
| Huge setup | Hard to see what matters | Builders with defaults; only set what the test is about |
| Tests that never fail | False confidence | Break the code and confirm the test catches it |
| Snapshot tests of large responses | Noise; blindly updated | Assert the fields that matter |
| Testing private methods | Brittle | Test through the public behaviour |
| Skipped or retried flaky tests | Hidden bugs | Find and fix the cause |

## Test-driven fixes

For every bug fix: first a test that reproduces the bug and fails, then the fix, then the test passes. This proves the fix and stops regression.

## Coverage

Coverage is a map of untested code, not a goal. Look at uncovered lines in the changed code, especially error handling and branches. Line coverage of 100% with weak assertions is worth less than 70% with sharp ones.
