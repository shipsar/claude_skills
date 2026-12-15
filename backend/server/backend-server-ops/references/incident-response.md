# Incident response, runbooks and postmortems

## Contents

1. Severity levels
2. Roles (for SEV1/SEV2)
3. The flow
4. Investigation during an incident
5. Status update template
6. Runbook template
7. Postmortem (blameless)

## Severity levels

| Level | Meaning | Example | Response |
| --- | --- | --- | --- |
| SEV1 | Most users can't use a core function; data loss or security breach | Checkout down; database corrupted | All hands, incident commander, public status update |
| SEV2 | Significant degradation or a subset of users blocked | Payments slow; one region failing | On-call plus owners, status update |
| SEV3 | Minor impact, workaround exists | One non-critical feature broken | Fix in working hours |

## Roles (for SEV1/SEV2)

- **Incident commander:** coordinates, decides, keeps the timeline. Doesn't debug.
- **Operations lead(s):** investigate and act.
- **Communications:** updates stakeholders and customers on a fixed cadence.
- **Scribe:** records times, observations, actions and decisions.

In a small team one person may hold several roles; still say out loud who is commanding.

## The flow

1. **Declare.** Open an incident channel and document; set severity (it can change).
2. **Assess impact.** Who is affected, what can't they do, since when? Check SLO dashboards and error tracking.
3. **Mitigate.** Choose the fastest reversible action that reduces impact:
   - roll back the last deploy or config change;
   - disable the feature flag;
   - fail over to a replica or another region;
   - scale out, or shed non-critical load;
   - block abusive traffic at the edge;
   - pause a runaway job or consumer;
   - serve cached or degraded responses.
   Do not wait for the root cause before mitigating if a recent change is a plausible cause.
4. **Communicate** every 15–30 minutes during SEV1, even if nothing changed: impact, current action, next update time.
5. **Verify recovery** with the same metrics that showed the problem; watch for a recurrence.
6. **Resolve and hand off:** close the incident when impact has ended; schedule the postmortem.

## Investigation during an incident

- Compare the timeline of the symptom with deploys, flags, config changes, traffic and dependency status.
- Split by dimension to localize: region, zone, host, version, endpoint, tenant, client type, dependency.
- Follow a failing request through traces and logs by its trace id.
- Check saturation: pools, threads, queue depth, CPU throttling, memory, disk, file descriptors, connection limits on the database.
- Check dependencies' status pages and your metrics for them (latency, errors, 429s).
- Write down hypotheses and test them one at a time, as in `backend-bug-hunter`'s method.

## Status update template

```
[Investigating | Identified | Monitoring | Resolved] HH:MM UTC

Impact: <who can't do what>
Current action: <what we're doing>
Next update: HH:MM UTC
```

## Runbook template

One per alert, stored next to the alert definition or linked from it.

```
# <Alert name>

## What it means
The user-facing impact, in one or two sentences.

## Check
1. Dashboard: <link>. Look at <panel>.
2. Query: <log or metric query> to see <what>.
3. Recent changes: deploy history <link>, flag changes <link>.

## Mitigate
- If caused by the last deploy: roll back with <command or button>.
- If a dependency is failing: <fallback or failover steps>.
- If overloaded: <scale command>, <load-shedding switch>.

## Escalate
Owner team, secondary contact, vendor support link.

## Background
How the component works, known failure modes, past incidents.
```

Keep runbooks executable: real commands, real links, tested in game days.

## Postmortem (blameless)

Write one for every SEV1 and SEV2, any incident that used a large share of the error budget, data loss, security incidents, and near misses worth learning from. Draft within a few days while memory is fresh.

```
# Postmortem: <title> (<date>)

Status: draft | reviewed | actions complete
Authors:
Severity:

## Summary
Two or three sentences: what happened, impact, how it was resolved.

## Impact
Users affected, duration, requests or orders failed, data affected, SLO budget used, money or contractual impact.

## Timeline (UTC)
- HH:MM  trigger (deploy, change, traffic)
- HH:MM  first alert / first report
- HH:MM  incident declared
- HH:MM  mitigation applied
- HH:MM  recovery confirmed

## Root cause and contributing factors
What made this possible. Use "why" questions until you reach things the team can change.
Name system conditions, not people.

## Detection
How we found out. How could we have found out sooner?

## Response
What went well. What slowed us down.

## Action items
| Action | Type (prevent / detect / mitigate / process) | Owner | Due |

## Lessons
What we learned about the system.
```

Rules:

- **Blameless:** describe what people knew and why their actions made sense at the time. "The deploy tool allowed a migration to run without a lock timeout" not "Alex ran a bad migration".
- **Actions change the system:** guards, tests, automation, alerts, docs. "Be more careful" is not an action.
- **Every action has an owner and a date,** and is tracked until done.
- **Share it** widely; similar teams learn from it.
