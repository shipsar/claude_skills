# Configuration, deploys, compatibility and logging

Each entry: **Symptoms**, **Detect**, **Cause**, **Fix**. "Works on my machine" and "broke after the deploy" bugs mostly live here.

---

## Silent config fallbacks

- **Symptoms:** production talks to a test service; a feature is off in one region; something insecure is on by default.
- **Detect:** `os.getenv("X", "default")` or `process.env.X || "..."` for values that must be set in production (URLs, secrets, feature switches, limits).
- **Fix:** validate configuration at startup with a schema; fail fast when a required value is missing; defaults only for values where the default is safe everywhere. (Security-sensitive defaults such as auth switches and secrets are covered in `backend-security-audit`.)

## Environment drift

- **Symptoms:** a bug that only reproduces in staging or production.
- **Detect:** different runtime or library versions, OS packages, locale, time zone, instance size, env vars or feature flags between environments; dev using SQLite while production uses Postgres.
- **Fix:** pin versions (lockfiles, base image digests); one container image promoted through environments; the same database engine and major version in dev and CI; diff the effective config between environments when a bug is environment-specific.

## Feature flag bugs

- **Symptoms:** errors for a subset of users; behaviour that changes without a deploy.
- **Detect:** code paths tested only with a flag on (or off); flags evaluated differently in the API and the worker; stale flags whose "off" path no one has run in months.
- **Fix:** test both sides of every active flag; evaluate the flag once per request and pass the result down; remove flags once fully rolled out.

## Deploy-order and mixed-version bugs

- **Symptoms:** errors during rollout that vanish once it finishes; or a rollback that breaks things.
- **Detect:** new code that requires a column, table, queue or config that is created in the same deploy; a migration that removes or renames something old code still reads; new message formats that old consumers can't parse.
- **Cause:** during a rolling deploy, old and new versions run together; migrations run before or after either.
- **Fix:** expand and contract: (1) add the new schema in a backwards-compatible way, (2) deploy code that writes both and reads either, (3) backfill, (4) switch reads, (5) remove the old path in a later deploy. Consumers tolerate unknown fields. Producers don't send new formats until all consumers understand them.

## Migration bugs

- **Symptoms:** a deploy that locks a table and takes the site down; data quietly changed for every row.
- **Detect:** adding a non-null column with a default on a large table in engines that rewrite it; creating indexes without the online/concurrent option; data backfills inside the schema migration; no down path and no backup.
- **Fix:** online schema changes; separate schema and data migrations; batch backfills; test migrations against a production-sized copy; have a rollback plan before running.

## Serialization and cache format changes

- **Symptoms:** errors reading cached or queued data after a deploy.
- **Detect:** changing the shape of objects stored in caches, sessions, queues or blobs without versioning.
- **Fix:** version the stored format; read old and new; change the cache key prefix when the format changes.

## Dependency upgrades

- **Symptoms:** subtle behaviour changes after "just a minor bump".
- **Detect:** unpinned versions or broad ranges; lockfile changes hidden in a big diff; transitive dependency updates.
- **Fix:** lockfiles committed; read changelogs for runtime, framework, ORM and driver upgrades; upgrade one significant dependency per change; run the full test suite and a canary.

## Logging that hides the bug

- **Symptoms:** an error happened, but you can't find which request, user or input caused it.
- **Detect:** unstructured log strings; no request or trace id; errors logged without stack or cause; logs at each layer of the same error (noise) or at none (silence).
- **Fix:** structured logs (JSON) with request id, trace id, user or tenant id (not personal data), operation and outcome; log an error once, at the boundary that handles it; propagate trace context through queues and background jobs.

## Logging that causes the bug

- **Symptoms:** disk fills up; log bill spikes; latency rises during incidents (when logs are loudest); secrets appear in log search.
- **Detect:** logging full request or response bodies; logging in tight loops; debug level on in production; logging headers, tokens, passwords, card numbers or personal data.
- **Fix:** log ids and shapes, not payloads; sample high-volume logs; rate-limit repeated errors; redact sensitive fields centrally; keep debug logs off in production by default.

## Health, metrics and alert blind spots

- **Symptoms:** users report the outage before monitoring does.
- **Detect:** health checks that only return 200; no error-rate or latency metrics per endpoint; no metrics for queue depth, job failures, pool waits or dependency errors; alerts on causes (CPU) rather than symptoms (errors, latency).
- **Fix:** see the `backend-server-ops` skill for the four golden signals, SLOs and alerting.

## Cron and scheduled jobs

- **Symptoms:** jobs run twice, never, or at the wrong time; overlapping runs corrupt data.
- **Detect:** cron on every instance instead of one; no lock or "skip if running"; schedules in server-local time; no record of last success.
- **Fix:** a single scheduler or leader election; per-job lock; schedules in an explicit zone; record and alert on "time since last success"; make jobs idempotent and resumable.
