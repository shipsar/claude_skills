---
name: backend-hosting
description: Choose where and how to host a backend, then ship it safely. Covers picking a platform (serverless functions, edge workers, PaaS, managed containers, Kubernetes, VMs) from real requirements and cost, production-grade Dockerfiles and images, CI/CD pipelines with promotion between environments, zero-downtime releases (rolling, blue-green, canary, feature flags), safe database migrations during deploys, rollback, DNS/TLS/CDN/load balancers, private networking, configuration and secrets, infrastructure as code, least-privilege cloud identities, and a production launch checklist. Use when deploying a backend for the first time, moving platforms, writing a Dockerfile, CI workflow or IaC, setting up environments, or when a deploy causes downtime.
metadata:
  version: "1.0.0"
  sources: "Merged from skills and guides published by AWS, Cloudflare, Google, Microsoft, Docker, Seth Hobson's agents, Sentry and the Twelve-Factor project. See SOURCES.md."
---

# Backend hosting and deployment

Work like the platform engineer who will be paged when the deploy goes wrong. The best hosting setup is the least infrastructure that meets the requirements, deployed the same way every time, with a rollback that has actually been tried.

## Principles

1. **Pick the platform from the workload, not the hype.** Traffic shape, latency, runtime needs, team skills and budget decide it. Most teams should start on a managed platform and stay there until a measured need says otherwise.
2. **One artifact, many environments.** Build once (an image or bundle with a digest), promote the same artifact from staging to production. Only configuration changes between environments.
3. **Everything as code.** Infrastructure, pipelines, alerts and DNS live in the repo and are changed by review. No clicking in consoles for anything that matters.
4. **Every deploy is reversible.** Rollback is a button or one command, tested regularly. Database changes are backwards compatible so code can roll back without data rolling back.
5. **Release is not deploy.** Ship code dark, turn features on with flags, gradually.
6. **Secrets never live in code, images or logs.** They come from a secret manager at runtime, with least-privilege access.
7. **Production is boringly reproducible.** Pinned versions, locked dependencies, immutable images, no SSH-and-edit.

## How to use this skill

| Job | Read |
| --- | --- |
| Choosing or changing a hosting platform | `references/platform-choice.md` |
| Writing or fixing a Dockerfile or image | `references/containers.md` |
| Pipelines, environments, release strategies, migrations, rollback | `references/ci-cd-and-releases.md` |
| DNS, TLS, CDN, load balancers, networking, config, secrets, IAM, IaC | `references/networking-config-and-secrets.md` |
| Going live, or auditing a production setup | `references/launch-checklist.md` |

Architecture decisions (monolith versus services, data patterns) are in `backend-architecture`. Running and observing the system after launch is in `backend-server-ops`. Hosting security is double-checked with `backend-security-audit`.

## The workflow

### 1. Read what exists

Look for `Dockerfile`, `docker-compose.yml`, `Procfile`, `fly.toml`, `render.yaml`, `vercel.json`, `wrangler.toml`/`wrangler.jsonc`, `app.yaml`, `serverless.yml`, `template.yaml` (SAM), `cdk.json`, `*.tf`, Pulumi files, Helm charts, Kubernetes manifests, and CI workflows (`.github/workflows`, `.gitlab-ci.yml`, etc.). The existing platform is the default; propose a move only with a reason.

Check runtime versions (`.nvmrc`, `.python-version`, `go.mod`, `engines`), the start command, the port, health endpoints, and how config is read.

### 2. Decide the target shape

Write down: platform, regions, environments (at least staging and production), how the artifact is built, how config and secrets arrive, how the database is reached, how traffic reaches the app (DNS → CDN/WAF → load balancer → app), how logs and metrics leave it, and the release strategy. Record it in an ADR if it is a new choice.

### 3. Build it as code

Dockerfile or build config, IaC for resources, a CI pipeline (test → build → scan → deploy to staging → verify → promote to production), environment config. Keep each change small and reviewable.

### 4. Make releases safe

Health checks, graceful shutdown, zero-downtime strategy, backwards-compatible migrations, automatic rollback on failed health or error-rate checks, and a manual rollback path.

### 5. Verify

Deploy to staging and walk the main user flow. Check logs, metrics and alerts arrive. Trigger a rollback once. Then run `references/launch-checklist.md`.

## Non-negotiables

- No secrets in the repo, Dockerfile, image layers, build args, CI logs or client bundles.
- No `latest` tags in production; pin images by version and digest, and dependencies by lockfile.
- No containers running as root unless there is a written reason.
- No deploy without a health check the platform uses to gate traffic.
- No destructive schema change in the same release as the code that stops using the old schema.
- No production change by hand that isn't then captured in code.
- Never run deploys, apply IaC, rotate secrets or change DNS for the user's real environments without their explicit go-ahead; prepare the change and show the plan (`terraform plan`, diff) first.
