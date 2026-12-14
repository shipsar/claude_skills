# Production launch checklist

Use before going live, before a big launch, or to audit an existing production setup. Mark each item done, not applicable, or missing, with evidence (file, resource, screenshot of the setting).

## Build and artifact

- [ ] Reproducible build from a clean checkout; lockfiles committed.
- [ ] Image pinned base, multi-stage, non-root, no secrets, scanned, tagged with git SHA, deployed by digest.
- [ ] Runtime version pinned and supported (not end-of-life).

## Configuration and secrets

- [ ] All config validated at startup; app refuses to start with missing required values.
- [ ] Secrets in a secret manager; none in repo, image, CI logs or client bundles.
- [ ] Debug modes, test credentials and sample data disabled in production.
- [ ] Separate credentials per environment.

## Deploy and release

- [ ] Automated pipeline: tests, scans, staging deploy, production promotion.
- [ ] Zero-downtime strategy (rolling, blue-green or canary) with health-gated traffic.
- [ ] Automatic rollback on failed health or error-rate checks; manual rollback rehearsed.
- [ ] Migrations backwards compatible; run as a separate step with lock timeouts.
- [ ] Graceful shutdown handles SIGTERM within the grace period.

## Runtime and scaling

- [ ] At least two instances across zones for anything user-facing.
- [ ] Autoscaling configured with sensible min/max; limits tested by a load test.
- [ ] CPU and memory requests/limits set; memory usage stable over a day.
- [ ] Database connections sized to the database's limit across all instances (pooler for serverless).
- [ ] Liveness and readiness endpoints, used by the platform.

## Network and edge

- [ ] TLS everywhere; certificates auto-renewed; expiry alert.
- [ ] CDN/WAF in front of public endpoints; origin locked to it.
- [ ] Databases, caches, queues private; firewall default deny.
- [ ] Rate limits on login, signup, password reset, expensive endpoints.
- [ ] CORS allowlist specific origins (no `*` with credentials).
- [ ] Security headers on web responses.

## Data

- [ ] Automated backups or point-in-time recovery enabled; a restore has been tested.
- [ ] RPO and RTO written down.
- [ ] Encryption at rest enabled for databases, volumes and buckets.
- [ ] Object storage buckets private by default; public access blocked unless intended.
- [ ] Retention and deletion rules for personal data.

## Observability

- [ ] Structured logs shipped centrally, with request ids and release version.
- [ ] Metrics: request rate, error rate, latency percentiles, saturation, queue depth, job failures.
- [ ] Error tracking with releases and source maps/symbols.
- [ ] Tracing across services and queues.
- [ ] Alerts on user-facing symptoms routed to an on-call person; runbook links in alerts.
- [ ] Uptime check from outside the platform.
- [ ] Status page or communication plan for incidents.

## Access and governance

- [ ] Production access via SSO + MFA, least privilege, logged.
- [ ] CI uses OIDC or short-lived credentials; third-party actions pinned.
- [ ] IaC covers all production resources; drift check scheduled.
- [ ] Cost budget alerts configured.
- [ ] Owners and on-call rotation known.

## Final walk-through

- [ ] Walk the main user journeys in production (or a production-identical staging) end to end.
- [ ] Trigger one alert and confirm it reaches a person.
- [ ] Roll back once and roll forward again.
