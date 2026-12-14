# Test strategy

How to decide what to test, at which level, and how the suite runs in CI.

## Contents

1. Levels and what each is for
2. Pyramid, trophy, or what fits this project
3. Risk-based test planning
4. Test plan template
5. CI pipeline for tests
6. Coverage that means something

## 1. Levels and what each is for

| Level | Exercises | Good for | Cost |
| --- | --- | --- | --- |
| Static | Types, lint, formatting | Typos, wrong types, unsafe patterns, missing `await` | Near zero |
| Unit | One function, class or module through its public interface | Logic, rules, calculations, parsing, edge cases | Milliseconds |
| Component | One UI component rendered with its real children | What a user sees and can do in that component | Fast |
| Integration | Your code plus a real dependency (database, queue, file system, framework router) | Queries, transactions, serialization, wiring, migrations | Seconds |
| Contract | The agreement between a consumer and a provider (API schema, events) | Catching breaking API changes without running both sides together | Fast |
| End-to-end | The deployed app through its real interface (browser, device, HTTP) | A few critical user journeys, release confidence | Slow, flakier |
| Visual | Screenshots compared to a baseline | Layout and style regressions in a design system | Medium; needs stable rendering |
| Performance and load | Latency, throughput, memory under load | Capacity, regressions in hot paths | Slow; run on schedule or before release |
| Security | Dependency scan, secret scan, static analysis, auth tests | Known vulnerabilities, leaked secrets, access control | Fast to medium |

Google's test sizes are a useful second lens: **small** tests run in one process with no I/O, **medium** tests may use localhost services, **large** tests may touch real networks and machines. Keep most tests small.

## 2. Pyramid, trophy, or what fits this project

- **Pyramid** (many unit, fewer integration, few end-to-end) suits logic-heavy backends and libraries.
- **Trophy** (static analysis base, then the most integration and component tests, fewer unit and end-to-end) suits UI apps, where behaviour lives in how parts work together.
- Either way: **few end-to-end tests, each for a journey that earns money or trust** (sign up, sign in, checkout, the core task). Push every edge case down to the cheapest level that can catch it.

Signs the shape is wrong:

- Many end-to-end tests that each check one field: move those checks down.
- Unit tests that mock everything and test nothing real: replace with integration tests against real adapters.
- Integration tests that take minutes because each one rebuilds the world: share expensive setup, isolate with transactions or unique data.

## 3. Risk-based test planning

Rate each feature or change by **impact if broken** × **likelihood of breaking**:

- Impact: money, data loss or corruption, security or privacy, legal, sign-in, the main flow, many users.
- Likelihood: complex logic, concurrency, time and time zones, money arithmetic, new code, code with a bug history, many callers, external dependencies.

High × high gets tests at several levels and an exploratory pass. Low × low may need only a type check. Write this down so reviewers can disagree with it.

Cases to consider for every behaviour:

- happy path; boundaries (0, 1, many, max, max+1, empty string, very long, Unicode, emoji, right-to-left text);
- invalid and hostile input; missing and null fields;
- each dependency failing, timing out, returning garbage or partial data;
- repeated and concurrent calls (double submit, retries, two users at once);
- permissions: the wrong user, no user, an expired session;
- time: midnight, month end, daylight saving changes, leap years, the user's time zone versus the server's;
- state transitions: every allowed and disallowed move.

## 4. Test plan template

```
Feature: <name>       Risk: high | medium | low     Owner: <name>

Behaviours and levels
- <behaviour>: unit | integration | e2e | manual, with the cases above that apply

Environments and data
- Where tests run, which services, how test data is created and cleaned up

Out of scope
- What is deliberately not tested and why

Exit criteria
- All planned tests green in CI on the target platforms
- No open blocker or critical bugs
- Exploratory pass done for high-risk areas
```

## 5. CI pipeline for tests

Order stages from cheapest to most expensive so failures arrive early:

1. Install with a lockfile and cache dependencies.
2. Static checks: type check, lint (including `no-floating-promises` or the language's equivalent), format check.
3. Unit and component tests, in parallel.
4. Integration tests with real services started by the CI system or containers.
5. Build the app once and reuse the artifact.
6. End-to-end tests against that build, sharded across machines when slow; upload traces, screenshots and videos on failure.
7. Scheduled jobs: full browser matrix, performance, dependency and security scans.

Rules:

- Pin tool and browser versions so a green run today is green tomorrow.
- Fail on `.only` or focused tests committed by mistake.
- Retries in CI are a reporting tool, not a fix: a test that passes on retry is flaky and gets a ticket (see `flaky-tests.md`).
- Keep the main branch green. A red main blocks everyone; fix or revert first.
- Make the test command in CI the same as the one in `CLAUDE.md`, so agents and people run what CI runs.

## 6. Coverage that means something

- Line coverage shows what never ran. It cannot show what is tested well.
- Look at **branch coverage** on risky modules, and read the uncovered branches: are they error paths that matter?
- A floor on new code (for example, no drop in coverage on changed files) beats a global target that invites junk tests.
- **Mutation testing** (Stryker for JS/TS, mutmut or cosmic-ray for Python, PIT for Java, cargo-mutants for Rust) measures whether tests catch changed behaviour. Run it on critical modules, not everything. See `tdd-and-unit-tests.md`.
