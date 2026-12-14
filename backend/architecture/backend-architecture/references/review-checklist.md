# Architecture review

Use this to review an existing backend from its code, infrastructure-as-code, configs and docs. Every finding needs evidence (a file, a resource, a config value, a measurement), not an impression.

## 1. Scope and discovery

- Name the workload and its boundaries (what is in, what is out).
- List: entry points (APIs, consumers, cron), modules or services, data stores, queues, caches, external dependencies, hosting and deploy pipeline. Read IaC (Terraform, CDK, CloudFormation, Pulumi, Helm, Kubernetes manifests, `wrangler.toml`, `vercel.json`, Dockerfiles, CI workflows).
- Collect the stated requirements and SLOs, if any. Where none exist, note that as a finding.
- Read existing ADRs; judge the system against its own decisions first.

## 2. Pillar checks

Mark each item **met**, **partly met**, **not met** or **no evidence**, with the evidence.

### Operational excellence

- [ ] Infrastructure defined as code and reviewed.
- [ ] One-command or automated deploy; rollback tested.
- [ ] Structured logs with request ids; metrics for traffic, errors, latency, saturation; distributed tracing across services.
- [ ] Alerts on symptoms tied to SLOs; runbooks linked from alerts.
- [ ] Ownership of each component clear.

### Security

- [ ] Authentication centralized; authorization checked per object in the domain or service layer.
- [ ] Least-privilege identities for services; no long-lived static credentials in code or images.
- [ ] Secrets in a secret manager; rotated.
- [ ] Encryption in transit and at rest; sensitive data classified and minimized.
- [ ] Trust boundaries drawn; untrusted input validated at each.
- [ ] Dependencies scanned; base images patched.
(Detailed review: `backend-security-audit`.)

### Reliability

- [ ] No single points of failure on the critical path (multi-AZ, replicas, managed failover).
- [ ] Timeouts, bounded retries, circuit breakers on remote calls.
- [ ] Idempotent consumers and webhooks; dead-letter queues monitored.
- [ ] Partial-failure behaviour defined for multi-step flows.
- [ ] Backups automated and restore-tested; RPO/RTO defined.
- [ ] Graceful shutdown and readiness checks.

### Performance efficiency

- [ ] Hot paths measured; no N+1; indexes for access paths.
- [ ] Slow work off the request path.
- [ ] Caching with correct keys and invalidation.
- [ ] Autoscaling on a meaningful signal; load test results exist.

### Cost

- [ ] Cost per environment known; tagging or labels allow attribution.
- [ ] No idle or oversized resources; non-production scaled down off-hours.
- [ ] Data transfer and logging costs understood.
- [ ] Storage lifecycle and retention rules in place.

### Sustainability

- [ ] Utilization reasonable; scale-to-zero where traffic allows.
- [ ] Unneeded data and compute removed.

### Structure and evolvability

- [ ] Module or service boundaries follow business capabilities.
- [ ] Each data entity has one owner; no shared tables across services.
- [ ] Dependencies point inward; domain logic free of framework code.
- [ ] Contracts versioned; breaking-change checks in CI.
- [ ] Significant decisions recorded in ADRs.

## 3. Risk rating

For each gap, rate **impact** (what breaks, for whom, how badly) and **likelihood**, and place it:

| | Urgent | Not urgent |
| --- | --- | --- |
| **Important** | Do now (data loss, security exposure, outage risk) | Plan next (scaling limits, missing observability) |
| **Less important** | Quick wins (cheap fixes) | Backlog |

## 4. Report

```
# Architecture review: <workload>

## Summary
Two or three sentences: overall health, the top three risks, the single most valuable next step.

## Findings
| # | Pillar | Finding | Evidence | Impact | Priority | Recommendation |

## What is good
Strengths worth keeping (so they aren't "fixed" away).

## Coverage
What was reviewed, what wasn't, and what needs information from the team.

## Next steps
Ordered remediation plan; which items need an ADR.
```

Report only what the evidence supports. When the code doesn't show something (for example, whether backups are restore-tested), say "no evidence" and list it as a question for the team rather than a failure.
