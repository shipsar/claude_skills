# SLIs, SLOs, error budgets and alerting

## Contents

1. Terms
2. Choosing SLIs
3. Setting targets
4. Error budget policy
5. Alerting on burn rate
6. Other alerts worth having
7. Alert hygiene
8. On-call basics

## Terms

- **SLI (indicator):** a measured ratio of good events to valid events. "Proportion of checkout API requests that return a non-5xx response in under 500 ms."
- **SLO (objective):** the target for an SLI over a window. "99.9% over a rolling 28 days."
- **SLA (agreement):** a contractual promise with consequences, set looser than the SLO.
- **Error budget:** `1 − SLO`. At 99.9% over 28 days, about 40 minutes of full outage, or 0.1% of requests, may fail.

## Choosing SLIs

Pick two to five user journeys that matter most (log in, search, checkout, API write). For each, choose from:

| Type | Good event | Typical for |
| --- | --- | --- |
| Availability | Request served without a server error | APIs |
| Latency | Request served faster than a threshold | APIs, pages |
| Freshness | Data updated within N minutes | Pipelines, search indexes, caches |
| Correctness | Output matches expected (from probes or checks) | Data processing |
| Throughput / completion | Job completed within its deadline | Batch and queue workers |

Measure as close to the user as practical: load balancer or gateway logs, client telemetry, or synthetic probes. Exclude traffic that shouldn't count (health checks, requests rejected for client errors) and write the exclusions down.

## Setting targets

- Start from what users need and what the system achieves today, not from "five nines".
- Each extra nine costs roughly ten times more effort. 99.9% is a good default for important user-facing APIs; internal or batch work often needs less.
- A service can't be more available than its critical dependencies allow.
- Review targets quarterly with product owners.

| SLO | Budget per 28 days |
| --- | --- |
| 99% | about 6.7 hours |
| 99.5% | about 3.4 hours |
| 99.9% | about 40 minutes |
| 99.95% | about 20 minutes |
| 99.99% | about 4 minutes |

## Error budget policy

Write down, and get agreement on, what happens as the budget burns:

- **Budget healthy:** ship normally; use some budget for experiments and risky migrations.
- **Budget below a threshold (for example 25% left):** extra care on risky releases; prioritize reliability items in planning.
- **Budget exhausted:** freeze non-critical feature releases for the service until it recovers; work on the causes of the burn; exceptions need sign-off.
- **One incident consumed a large share (for example 20%):** mandatory postmortem with actions.

## Alerting on burn rate

Burn rate = how fast the budget is being spent relative to the rate that would use exactly all of it by the window's end. Burn rate 1 spends the whole budget in 28 days; burn rate 14.4 spends 2% of it in one hour.

Multi-window, multi-burn-rate alerts (the approach in Google's SRE workbook) catch both sudden outages and slow leaks with few false alarms:

| Severity | Budget consumed | Long window | Short window | Burn rate | Action |
| --- | --- | --- | --- | --- | --- |
| Page | 2% | 1 hour | 5 minutes | 14.4 | Wake someone up |
| Page | 5% | 6 hours | 30 minutes | 6 | Page |
| Ticket | 10% | 3 days | 6 hours | 1 | Fix in working hours |

The alert fires only when both the long and the short window exceed the burn rate, so it stops soon after the problem is fixed.

Alert condition (for an availability SLO of 99.9%, so error budget 0.001):

```
error_ratio(1h) > 14.4 * 0.001  AND  error_ratio(5m) > 14.4 * 0.001
```

## Other alerts worth having

Symptom-based SLO alerts cover most needs. Add cause-based alerts only where they warn of an outage that SLOs would see too late:

- disk or volume filling (predicted full within hours),
- certificate or credential expiry within days,
- queue oldest-message age above what users tolerate,
- scheduled job hasn't succeeded within its expected interval,
- database replication lag or backup failure,
- dead-letter queue receiving messages.

## Alert hygiene

Every alert must have:

- a clear title saying what users experience ("Checkout API error rate burning SLO 14× budget"),
- severity and routing (page versus ticket),
- a link to a runbook and to the dashboard,
- an owner.

Review monthly:

- alerts that fired and needed no action → delete or downgrade;
- incidents that no alert caught → add a symptom alert;
- pages outside working hours → were they truly urgent?

Signs of an unhealthy setup: more than a couple of pages per on-call shift, alerts acknowledged and ignored, duplicate alerts for one cause, alerts on CPU thresholds that never matter.

## On-call basics

- A rotation with a primary and a secondary; handoff notes at shift change (open incidents, ongoing risks, recent changes).
- Reasonable load: if on-call routinely handles many pages per shift, fix the system before adding people.
- Escalation paths documented; people know they can wake others.
- Time after a night incident to recover.
