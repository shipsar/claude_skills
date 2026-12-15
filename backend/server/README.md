# Server operations skills for backends

| Skill | What it does |
| --- | --- |
| [`backend-server-ops`](backend-server-ops/SKILL.md) | Run backend servers in production like an SRE: structured logs, metrics and traces with OpenTelemetry, golden signals, SLOs and burn-rate alerts, incident response and postmortems, capacity and load testing, and runtime tuning of processes, proxies and pools. Merged from ten sources by Google, AWS, Cloudflare, OpenTelemetry, Sentry, Microsoft and others ([sources](backend-server-ops/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r backend/server/backend-server-ops ~/.claude/skills/

# or for one project
cp -r backend/server/backend-server-ops <your-app>/.claude/skills/
```

Then ask Claude, for example "Set up SLOs and alerts for our checkout API" or "The API is slow under load, help me find out why".

## Layout

```
backend-server-ops/
  SKILL.md                        workflow, defaults, triage steps, non-negotiables
  SOURCES.md                      the ten sources, links, licenses, what came from each
  references/
    observability.md              logs, metrics, traces, golden signals, RED and USE
    slos-and-alerting.md          SLIs, SLOs, error budgets, multi-window burn-rate alerts
    incident-response.md          triage, mitigation, runbooks, blameless postmortems
    capacity-and-performance.md   load testing, Little's law, profiling, capacity plans
    server-runtime.md             processes, graceful shutdown, proxies, pool sizing, OS limits
```
