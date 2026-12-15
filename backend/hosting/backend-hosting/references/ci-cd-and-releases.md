# CI/CD, environments and releases

## Pipeline shape

```
push / PR ─► lint + typecheck ─► unit tests ─► build artifact (image@digest)
          ─► security checks (deps, secrets, image scan, IaC scan)
          ─► integration tests (real DB in a container)
merge to main ─► deploy to staging ─► smoke tests + migrations check
              ─► promote same artifact to production (gradual) ─► verify ─► done or auto-rollback
```

- **Fast feedback first:** lint and unit tests in minutes; heavier jobs after.
- **Build once:** the image built from a commit is the one promoted everywhere; tag with the git SHA, deploy by digest.
- **Required checks** on the main branch; no direct pushes.
- **Pipelines as code** in the repo; reusable workflows for shared steps.
- **CI security:** pin third-party actions to a commit SHA; least-privilege tokens (read-only by default, write only where needed); use OIDC federation to the cloud instead of long-lived keys; never run untrusted PR code with secrets available; protect the production environment with required reviewers.

## Environments

| Environment | Purpose | Data |
| --- | --- | --- |
| Local | Developer loop | Seeded fake data |
| Preview (per PR, optional) | Review a change in isolation | Fake or anonymized |
| Staging | Production-like rehearsal of every release | Anonymized or synthetic; never raw production PII |
| Production | Users | Real |

Staging should match production in platform, versions, config shape and topology, smaller in size.

## Release strategies

| Strategy | How | Good for | Watch out for |
| --- | --- | --- | --- |
| Rolling | Replace instances a few at a time | Default for stateless services | Old and new versions run together; needs backwards compatibility |
| Blue-green | Stand up the new version beside the old; switch traffic at once; keep old for instant rollback | Fast rollback; big changes | Double capacity during switch; shared database must suit both |
| Canary | Send a small percentage of traffic to the new version; compare errors and latency; widen in steps | Risky changes at scale | Needs good metrics split by version; sticky sessions complicate it |
| Feature flags | Deploy code dark, enable for internal users, then a percentage, then everyone | Decoupling release from deploy; quick kill switch | Flag debt; test both paths; clean up flags |

Automate the decision: during a canary or rolling deploy, watch error rate, latency and saturation for the new version and roll back automatically if they cross a threshold.

## Database migrations during deploys

Code and schema must be compatible across the rollout window, because old and new versions run at the same time and rollback must work.

**Expand and contract:**

1. **Expand:** add new columns, tables or indexes in a backwards-compatible way (nullable or with defaults that don't rewrite the table; indexes created online/concurrently).
2. **Deploy code** that writes both old and new shapes and can read either.
3. **Backfill** in batches, outside the deploy, with progress tracking.
4. **Switch reads** to the new shape (behind a flag if risky).
5. **Contract:** in a later release, stop writing the old shape, then drop it.

Rules:

- Migrations run as a separate pipeline step before the new code takes traffic, with a timeout and a lock timeout so they fail instead of blocking the site.
- Never rename or drop a column in the same release that stops using it.
- Test migrations on a production-sized copy for duration and locking.
- Back up (or confirm point-in-time recovery) before destructive steps.

## Rollback

- One command or button returns to the previous artifact; practise it.
- Rolling back code must not require rolling back the schema (that's what expand and contract buys you).
- Keep the previous few artifacts and their configs available.
- If a data change went wrong, prefer a forward fix with a script that is reviewed and tested, over restoring a backup, unless data loss is severe.

## Deploy hygiene

- Deploy small changes often; big-bang releases fail in big ways.
- Avoid deploying right before weekends or holidays unless you have the people to respond.
- Announce production deploys in a channel automatically, with the commit range and who triggered it.
- Every deploy is traceable: version in logs, metrics and error reports (release tags), so you can tell which version caused a spike.
- After deploy, watch the dashboards for a set time before calling it done.
