# Sources and credits

`backend-bug-hunter` merges ideas from the debugging and bug-finding skills and reliability guides below, ranked by how much they shaped it. All text here is written fresh; no source file was copied. Skills under share-alike or unclear licenses were used for ideas only, summarized in our own words.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | systematic-debugging | Jesse Vincent (obra/superpowers) | [github.com/obra/superpowers](https://github.com/obra/superpowers/tree/main/skills/systematic-debugging) | MIT | 522986d |
| 2 | find-bugs | Sentry | [github.com/getsentry/skills](https://github.com/getsentry/skills/tree/main/skills/find-bugs) | Apache-2.0 | c6bfe45 |
| 3 | Timeouts, retries and backoff with jitter | AWS (Amazon Builders' Library) | [aws.amazon.com/builders-library](https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter) | Not open-licensed; ideas only | n/a |
| 4 | Designing robust and predictable APIs with idempotency | Stripe | [stripe.com/blog/idempotency](https://stripe.com/blog/idempotency) | Not open-licensed; ideas only | n/a |
| 5 | Addressing cascading failures (SRE book, ch. 22) | Google | [sre.google](https://sre.google/sre-book/addressing-cascading-failures/) | CC BY-NC-ND 4.0; ideas only | n/a |
| 6 | Cloud design patterns: Retry, Circuit Breaker, Bulkhead, Compensating Transaction | Microsoft | [learn.microsoft.com/azure/architecture/patterns](https://learn.microsoft.com/en-us/azure/architecture/patterns) | Microsoft Learn docs; ideas only | n/a |
| 7 | variant-analysis, regression-hunt | Trail of Bits | [github.com/trailofbits/skills](https://github.com/trailofbits/skills) | CC BY-SA 4.0; ideas only | c8b8821 |
| 8 | debugging-strategies, error-handling-patterns | Seth Hobson (wshobson/agents) | [github.com/wshobson/agents](https://github.com/wshobson/agents/tree/main/plugins/developer-essentials/skills) | MIT | 36715e2 |
| 9 | workers-best-practices (anti-pattern table) | Cloudflare | [github.com/cloudflare/skills](https://github.com/cloudflare/skills/tree/main/skills/workers-best-practices) | Apache-2.0 | a1a43d2 |
| 10 | code-review plugin (bug-detection agent, confidence threshold) | Anthropic | [claude.com/plugins/code-review](https://claude.com/plugins/code-review) | Ideas only | n/a |

## What came from each

1. **obra/superpowers, systematic-debugging:** the iron rule of no fix without a root cause; the four phases (investigate, compare, hypothesize, fix); instrumenting each component boundary before going deep; tracing a bad value backwards to its source; the "three failed fixes means question the architecture" stop; condition-based waiting for flaky tests; defense in depth after the fix.
2. **Sentry, find-bugs:** read the complete diff before judging; map the risky surface per file; check every item for every file; verify each candidate against existing guards and tests; list files reviewed and what could not be verified; report with file and line, evidence and fix; say so when nothing is found.
3. **AWS Builders' Library:** timeouts on every call, retries with capped exponential backoff and jitter, retrying at one layer only, retry budgets, and why retries amplify outages.
4. **Stripe:** idempotency keys stored with the result, replay of the stored result, and rejecting a reused key with a different request.
5. **Google SRE book:** cascading failure dynamics, load shedding, deadline propagation, and why liveness checks shouldn't depend on dependencies.
6. **Microsoft cloud design patterns:** which errors are transient, circuit breaker states, bulkheads per dependency, and compensating actions for multi-step work.
7. **Trail of Bits:** after one bug is found, generalize it into a pattern and hunt its variants; bisect regressions between known-good and known-bad versions.
8. **wshobson/agents:** a practical catalogue of debugging techniques (bisection, differential debugging, profiling) and error-handling patterns (error wrapping, typed errors, propagating context).
9. **Cloudflare, workers-best-practices:** concrete runtime anti-patterns that generalize to any backend: buffering unbounded bodies, unawaited async work, module-level request state leaking across requests, predictable random tokens.
10. **Anthropic, code-review plugin:** report only findings above a confidence bar, and back each with evidence rather than pattern matches.

## Where the sources disagreed

- **How much to report.** Sentry's find-bugs asks to report everything significant; Anthropic's code-review plugin filters to high-confidence findings. This skill reports anything with a concrete trigger and impact, and drops what it cannot explain.
- **Retries.** Library and SDK docs often turn retries on by default; AWS and Google warn that retries at many layers multiply load. This skill asks for retries at exactly one layer, with a budget.
