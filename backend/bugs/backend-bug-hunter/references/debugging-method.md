# Debugging method

A backend bug is a gap between what you believe the system does and what it does. Debugging is closing that gap with evidence, in the cheapest order.

## Phase 1: Investigate

### Read everything the failure already told you

- The full error, the full stack trace, every "caused by". The bottom frame is often the real one.
- The request id or trace id, the time, the host, the version that served it.
- Neighbouring log lines for the same request id, before and after.
- Error rate and latency graphs around the time: one request, one host, one tenant, or everyone?

### Reproduce, or get close

- Turn the report into exact steps, inputs and environment. Write them down.
- If it reproduces locally, capture it as a failing test straight away.
- If it only happens in production, capture the inputs (sanitized) and the state (row versions, cache contents, queue depth) rather than guessing.
- Intermittent failures are almost always timing, ordering, shared state, resource limits or data-dependent. Note what the failing cases have in common: same tenant? same host? under load? near midnight? right after deploy?

### Ask "what changed?"

In order of how often it is the answer:

1. Code deploy (ours or a dependency's). `git log` and the deploy history for the window.
2. Configuration and feature flags.
3. Data: a new kind of record, a big tenant, a null where there never was one.
4. Traffic: volume, shape, a new client, a retry storm.
5. Infrastructure: instance type, region, certificate, DNS, dependency version on the platform.
6. Time: a date boundary, DST, month end, leap day, an expired token or certificate.

`git bisect` with a scripted test is the fastest way to find a regression between two known versions.

### Find the failing boundary first

In a path like client → gateway → service → queue → worker → database, don't study one component in depth before you know it is the broken one. Add one log line or span at each boundary that records what went in and what came out (shapes and ids, never secrets), run once, and read where good data turns bad. Then go deep on that component only.

### Trace backwards to the source

When the error appears deep in the stack, ask "where did this bad value come from?" and follow the callers upward until you reach the place where it was created or let in. Fix it there. Then add validation at the boundary where it entered, so the next bad value fails loudly and early.

## Phase 2: Compare

- Find the nearest similar code that works: another endpoint, another worker, the previous version.
- If you are using a library or pattern, read its reference example in full, not just the part you think matters.
- List every difference between working and broken, including ones that "can't matter" (env vars, headers, ordering, versions, data shape).

## Phase 3: Hypothesize and test

- Write one hypothesis: "Orders are duplicated because the webhook retries after our 10 s timeout while the first attempt is still running."
- Design the cheapest test that could prove it wrong: a log line, a query, a unit test with an injected delay, a replay of one message.
- Change one variable at a time. If the hypothesis fails, write a new one from the new evidence. Do not stack fixes.
- Concurrency hypotheses need forced interleavings: barriers, injected sleeps at the suspected window, running the operation N times in parallel in a test.

### When to stop and rethink

- Three fixes tried, none held.
- Each fix reveals a new problem in a different place.
- The fix needs "massive refactoring" to work.

These mean the mental model is wrong, or the design is. Say so to the user and discuss the architecture before attempting fix number four.

## Phase 4: Fix and prove

1. **Failing test first.** The smallest test that reproduces the bug through the public interface. Watch it fail for the right reason.
2. **Fix the root cause.** One change. No "while I'm here" refactors in the same commit.
3. **Watch it pass**, then run the wider suite.
4. **Defense in depth** at the layer that should have stopped it:
   - entry validation (reject the bad input at the boundary),
   - a database constraint (unique, foreign key, check, not null),
   - an assertion or invariant check in the domain logic,
   - an alert or metric so the next occurrence is noticed in minutes, not weeks.
5. **Variant hunt.** Turn the bug into a pattern ("read balance, compute, write balance without a version check") and search the codebase for it. Fix or list every instance.
6. **Write it down.** A short note in the PR or incident: symptom, root cause, fix, why it wasn't caught, the guard you added.

## Flaky tests

Treat a flaky test as a real bug until proven otherwise. Common causes:

- waiting a fixed time instead of waiting for a condition (poll for the condition with a timeout instead),
- shared state between tests (database rows, caches, globals, singletons, env vars),
- order dependence (find the polluting test by running subsets, bisecting the order),
- real clocks, real time zones, real network,
- assumptions about ordering of unordered results (`SELECT` without `ORDER BY`, map iteration, parallel jobs).

Never "fix" a flaky test by adding retries or skipping it without telling the user.

## Production debugging etiquette

- Read-only first: logs, metrics, traces, read replicas.
- Any write, restart, replay, backfill or flag change in a shared or production environment needs the user's go-ahead and a rollback plan.
- Keep a timeline of what you observed and changed, with times. It becomes the postmortem.
