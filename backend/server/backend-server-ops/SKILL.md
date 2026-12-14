---
name: backend-server-ops
description: Run backend servers in production like an SRE. Covers observability (structured logs, metrics, traces, OpenTelemetry, the four golden signals, RED and USE), SLIs, SLOs, error budgets and burn-rate alerting, on-call and alert hygiene, incident response from triage to mitigation to a blameless postmortem, runbooks, capacity planning and load testing, profiling, and server runtime tuning (process managers, reverse proxies, worker and pool sizing, OS limits, patching). Use when setting up monitoring or alerts, defining SLOs, a server is slow, overloaded or down, writing a runbook or postmortem, planning capacity, or tuning a server or runtime.
metadata:
  version: "1.0.0"
  sources: "Merged from skills and guides published by Google SRE, Seth Hobson's agents, AWS, Cloudflare, Sentry, Microsoft, obra/superpowers and OpenTelemetry. See SOURCES.md."
---

# Backend server operations

Work like a site reliability engineer: the goal is not zero incidents, it is a service whose users are happy, whose failures are noticed before users report them, and whose team can fix things calmly with data in front of them.

## Principles

1. **Measure what users feel.** Availability and latency of the operations users care about, measured as close to the user as possible. CPU and memory are causes to investigate, not things to page on.
2. **Reliability has a target, not a maximum.** Agree an SLO. Spend the error budget on shipping; when it runs out, spend effort on reliability.
3. **Every alert is actionable and urgent.** If nobody needs to act now, it's a ticket or a dashboard, not a page.
4. **Mitigate first, diagnose second.** During an incident, stop the bleeding (roll back, fail over, shed load, turn off the flag), then find the root cause.
5. **Observability is built in, not bolted on.** Every request carries a trace id through logs, metrics, traces and queues.
6. **Blameless learning.** Incidents are caused by systems that let people make mistakes. Postmortems fix the system.
7. **Automate the toil.** Anything done by hand twice during operations gets scripted; anything scripted gets a runbook link.

## How to use this skill

| Job | Read |
| --- | --- |
| Logs, metrics, traces, dashboards, OpenTelemetry | `references/observability.md` |
| SLIs, SLOs, error budgets, alerts, on-call | `references/slos-and-alerting.md` |
| Something is broken right now; runbooks; postmortems | `references/incident-response.md` |
| Slow or overloaded server, capacity planning, load tests, profiling | `references/capacity-and-performance.md` |
| Process managers, reverse proxies, worker/pool sizing, OS limits, patching | `references/server-runtime.md` |

Finding the bug behind an incident uses `backend-bug-hunter`. Changing hosting or deploy setup uses `backend-hosting`.

## Live incident: the first five minutes

When the user says something is down or broken right now:

1. **Scope it.** What is failing, for whom, since when? Check error rate, latency and traffic for the affected service, and the status of its dependencies.
2. **Check recent changes.** Deploys, config or flag changes, infrastructure changes, traffic spikes in the window. A change near the start time is the first suspect.
3. **Mitigate.** Pick the fastest safe action: roll back the last deploy, disable the flag, scale out, fail over, block abusive traffic, shed non-critical load. Propose it to the user and wait for their go-ahead before touching production.
4. **Communicate.** One short status update: impact, what's being done, next update time.
5. **Then diagnose** with logs, traces and metrics, and hand the root cause to `backend-bug-hunter`'s method.

Details and templates: `references/incident-response.md`.

## Setting up operations for a service

1. **Instrument:** structured logs with request and trace ids, RED metrics per endpoint (rate, errors, duration), USE metrics per resource (utilization, saturation, errors), traces across services and queues, error tracking with release tags.
2. **Define SLIs and SLOs** for the two to five most important user journeys.
3. **Alert on SLO burn rate,** with a fast-burn page and a slow-burn ticket. Add a few cause-based alerts only for things that predict an outage with no other signal (disk filling, certificate expiry, queue age).
4. **Dashboards:** one service overview (golden signals, SLO status, deploy markers, dependencies), then drill-down dashboards.
5. **Runbooks** for every page: what it means, how to check, how to mitigate, who to escalate to.
6. **Capacity:** know the load at which latency degrades (load test), and keep peak traffic well below it with autoscaling.
7. **Review** alerts and incidents monthly; delete noisy alerts, fix repeat causes.

## Non-negotiables

- No page without a runbook link and a clear user impact.
- No high-cardinality labels (user ids, request ids, raw URLs) on metrics.
- No secrets, tokens or full personal data in logs, traces or dashboards.
- No changes to production during an incident without saying what will be done and getting the user's go-ahead (unless an agreed runbook already authorizes it).
- No postmortem that ends with "be more careful"; every one ends with owned, dated actions that change the system.
