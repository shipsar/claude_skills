# Sources and credits

`backend-server-ops` merges ideas from the SRE, observability and incident skills and guides below, ranked by how much they shaped it. All text here is written fresh; no source file was copied.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | Site Reliability Engineering book (monitoring distributed systems, cascading failures, postmortem culture) | Google | [sre.google/sre-book](https://sre.google/sre-book/monitoring-distributed-systems/) | CC BY-NC-ND 4.0; ideas only | n/a |
| 2 | The Site Reliability Workbook (implementing SLOs, alerting on SLOs, example error budget policy) | Google | [sre.google/workbook](https://sre.google/workbook/alerting-on-slos/) | Ideas only | n/a |
| 3 | slo-implementation, distributed-tracing, prometheus-configuration, grafana-dashboards | Seth Hobson (wshobson/agents) | [github.com/wshobson/agents](https://github.com/wshobson/agents/tree/main/plugins/observability-monitoring/skills) | MIT | 36715e2 |
| 4 | incident-runbook-templates, postmortem-writing, on-call-handoff-patterns, connectivity-triage | Seth Hobson (wshobson/agents) | [github.com/wshobson/agents](https://github.com/wshobson/agents/tree/main/plugins/incident-response/skills) | MIT | 36715e2 |
| 5 | Timeouts, retries and backoff with jitter; operational excellence pillar | AWS | [aws.amazon.com/builders-library](https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter) | Ideas only | n/a |
| 6 | workers-best-practices (enable observability), workers-profiling | Cloudflare | [github.com/cloudflare/skills](https://github.com/cloudflare/skills) | Apache-2.0 | a1a43d2 |
| 7 | OpenTelemetry specification and semantic conventions | CNCF OpenTelemetry | [opentelemetry.io](https://opentelemetry.io/docs/) | Apache-2.0 (spec); referenced | n/a |
| 8 | Sentry error-monitoring practices (releases, source maps, issue grouping) | Sentry | [github.com/getsentry/skills](https://github.com/getsentry/skills) | Apache-2.0 | c6bfe45 |
| 9 | Azure Well-Architected operational excellence and reliability | Microsoft | [learn.microsoft.com/azure/well-architected](https://learn.microsoft.com/en-us/azure/architecture/patterns) | Ideas only | n/a |
| 10 | systematic-debugging (evidence before fixes, during incidents too) | Jesse Vincent (obra/superpowers) | [github.com/obra/superpowers](https://github.com/obra/superpowers/tree/main/skills/systematic-debugging) | MIT | 522986d |

## What came from each

1. **Google SRE book:** the four golden signals, symptom-based paging, every page actionable, cascading failure and load shedding, blameless postmortem culture.
2. **Google SRE workbook:** SLI types, choosing targets, error budget policy, multi-window multi-burn-rate alert thresholds (2% in 1 hour, 5% in 6 hours, 10% in 3 days).
3. **wshobson/agents observability skills:** SLI/SLO/SLA hierarchy, recording rules and SLO dashboards, trace propagation and sampling, cardinality discipline.
4. **wshobson/agents incident skills:** runbook structure, severity levels and roles, status update cadence, on-call handoff notes, postmortem templates with five-whys and owned action items.
5. **AWS:** timeouts and retry discipline as an operational concern; operations as code; measuring from the customer's side.
6. **Cloudflare:** turn on observability before you need it; profile the runtime rather than guessing.
7. **OpenTelemetry:** vendor-neutral instrumentation, W3C trace context across HTTP and queues, semantic conventions for attribute names.
8. **Sentry:** error tracking tied to releases, readable stack traces via source maps, grouping by root cause.
9. **Microsoft:** health modelling, readiness versus liveness, and safe deployment practices as reliability tools.
10. **obra/superpowers:** gather evidence at each boundary before acting; mitigation is not diagnosis.

## Where the sources disagreed

- **Cause-based alerts.** Some monitoring skills ship many CPU, memory and disk threshold alerts; Google's guidance pages only on symptoms. This skill pages on SLO burn and keeps a short list of predictive cause alerts (disk filling, certificate expiry, queue age, job staleness).
