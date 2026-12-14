# Sources and credits

`backend-hosting` merges ideas from the hosting, deployment and platform skills and guides below, ranked by how much they shaped it. All text here is written fresh; no source file was copied.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | workers-best-practices, wrangler, durable-objects | Cloudflare | [github.com/cloudflare/skills](https://github.com/cloudflare/skills) | Apache-2.0 | a1a43d2 |
| 2 | aws-well-architected-framework-review, wa-guardrails | AWS (aws-samples) | [github.com/aws-samples/sample-well-architected-skills-and-steering](https://github.com/aws-samples/sample-well-architected-skills-and-steering) | MIT-0 | e81835b |
| 3 | deployment-pipeline-design, secrets-management, k8s-security-policies, gitops-workflow, helm-chart-scaffolding | Seth Hobson (wshobson/agents) | [github.com/wshobson/agents](https://github.com/wshobson/agents/tree/main/plugins/cicd-automation/skills) | MIT | 36715e2 |
| 4 | Building best practices (Dockerfiles) | Docker | [docs.docker.com/build/building/best-practices](https://docs.docker.com/build/building/best-practices/) | Docker docs; ideas only | n/a |
| 5 | Secure use reference for GitHub Actions | GitHub (Microsoft) | [docs.github.com](https://docs.github.com/en/actions/reference/security/secure-use) | GitHub docs; ideas only | n/a |
| 6 | The Twelve-Factor App | Twelve-Factor project (originally Heroku) | [12factor.net](https://12factor.net/) | Open source; ideas only | n/a |
| 7 | Site Reliability Engineering (release engineering, production best practices) | Google | [sre.google/sre-book](https://sre.google/sre-book/service-best-practices/) | CC BY-NC-ND 4.0; ideas only | n/a |
| 8 | Azure Well-Architected Framework, deployment and cloud design patterns | Microsoft | [learn.microsoft.com/azure/architecture](https://learn.microsoft.com/en-us/azure/architecture/patterns) | Microsoft Learn docs; ideas only | n/a |
| 9 | security-review (infrastructure/docker reference), gha-security-review | Sentry | [github.com/getsentry/skills](https://github.com/getsentry/skills) | Apache-2.0 | c6bfe45 |
| 10 | insecure-defaults (debug features, permissive access) | Trail of Bits | [github.com/trailofbits/skills](https://github.com/trailofbits/skills/tree/main/plugins/insecure-defaults) | CC BY-SA 4.0; ideas only | c8b8821 |

## What came from each

1. **Cloudflare skills:** edge runtime rules that apply to any serverless platform: no module-level request state, stream unbounded bodies, tie background work to the platform's lifetime API, use platform bindings instead of calling its public API, keep compatibility dates current, run compute near the regional database, enable observability from day one.
2. **AWS Well-Architected skills:** judging a deployment from its IaC and config, guardrails (preventive and detective controls), tagging, least-privilege identities and evidence-backed launch checks.
3. **wshobson/agents:** multi-stage pipelines with approval gates, canary promotion, the "rollback leaves migrations applied" failure, secrets management patterns, Kubernetes security policies and GitOps.
4. **Docker:** multi-stage builds, small pinned bases, layer ordering for cache, `.dockerignore`, non-root users, exec-form entrypoints and one concern per container.
5. **GitHub:** pinning third-party actions to commit SHAs, least-privilege tokens, OIDC to cloud providers, and not exposing secrets to untrusted pull requests.
6. **Twelve-Factor:** one codebase many deploys, config in the environment, build/release/run separation, disposability and dev/prod parity.
7. **Google SRE:** gradual rollouts, automated rollback on health signals, and hermetic, reproducible builds.
8. **Microsoft:** deployment stamps, blue-green and canary patterns, and identity-first access to resources.
9. **Sentry:** Docker and CI/CD security checks (secrets in layers, privileged containers, workflow injection).
10. **Trail of Bits:** insecure defaults that ship to production (debug on by default, fallback secrets, permissive ACLs and CORS).

## Where the sources disagreed

- **Kubernetes.** Platform-engineering skills often assume it; Cloudflare, AWS serverless guidance and most small-team advice avoid it. This skill makes managed containers or a PaaS the default and lists what Kubernetes requires before you adopt it.
- **Edge versus regional.** Edge-first guidance favours running everywhere; Cloudflare's own best practices note that compute should sit near its regional database. This skill decides by where the data lives.
