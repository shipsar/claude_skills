# Hosting and deployment skills for backends

| Skill | What it does |
| --- | --- |
| [`backend-hosting`](backend-hosting/SKILL.md) | Choose where to host a backend and ship it safely: serverless, edge, PaaS, containers, Kubernetes or VMs, production Dockerfiles, CI/CD with blue-green and canary releases, OIDC, secrets, networking, infrastructure as code and a launch checklist. Merged from ten sources by Cloudflare, AWS, Docker, GitHub, Google, Microsoft, Sentry and others ([sources](backend-hosting/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r backend/hosting/backend-hosting ~/.claude/skills/

# or for one project
cp -r backend/hosting/backend-hosting <your-app>/.claude/skills/
```

Then ask Claude, for example "Where should I host this Node API and how much will it cost?" or "Write a production Dockerfile and GitHub Actions deploy for this service".

## Layout

```
backend-hosting/
  SKILL.md                             workflow, platform defaults, release rules, non-negotiables
  SOURCES.md                           the ten sources, links, licenses, what came from each
  references/
    platform-choice.md                 choosing a platform from requirements and cost
    containers.md                      Dockerfile practices, image size, non-root, example
    ci-cd-and-releases.md              pipelines, environments, blue-green, canary, rollback
    networking-config-and-secrets.md   DNS, TLS, config, secret managers, IaC
    launch-checklist.md                production launch checklist
```
