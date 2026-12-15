# Bug-hunting skills for backends

| Skill | What it does |
| --- | --- |
| [`backend-bug-hunter`](backend-bug-hunter/SKILL.md) | Find, diagnose and fix backend bugs with a full catalogue of bug classes: races, lost updates, transactions, idempotency, retries, timeouts, queues, caching, leaks, N+1 queries, time zones, money, config and deploys. Each class has symptoms, detection, cause and fix. Merged from ten sources by Anthropic, Sentry, Google, AWS, Stripe, Microsoft, Trail of Bits, Cloudflare and others ([sources](backend-bug-hunter/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r backend/bugs/backend-bug-hunter ~/.claude/skills/

# or for one project
cp -r backend/bugs/backend-bug-hunter <your-app>/.claude/skills/
```

Then ask Claude, for example "Find the bug behind duplicate charges in src/payments" or "Hunt for backend bugs in the orders service before we launch".

## Layout

```
backend-bug-hunter/
  SKILL.md                            iron rule, debugging phases, proactive hunt checklist, severity, output format
  SOURCES.md                          the ten sources, links, licenses, what came from each
  references/
    debugging-method.md               reproduce, isolate, root cause, fix with a failing test
    concurrency-and-transactions.md   races, TOCTOU, isolation levels, deadlocks, idempotency, outbox
    failure-handling.md               timeouts, retries with jitter, circuit breakers, partial failure, queues and DLQs
    data-time-and-queries.md          time zones and DST, money, validation, N+1, pagination
    resources-and-caching.md          memory, pool and handle leaks, caching bugs, rate limits
    config-deploy-and-logging.md      config drift, migrations, compatibility, logging
```
