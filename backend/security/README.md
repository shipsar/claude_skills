# Security skills for backends

| Skill | What it does |
| --- | --- |
| [`backend-security-audit`](backend-security-audit/SKILL.md) | Think like an ethical hacker to find and fix vulnerabilities in backend code you own: OWASP Top 10:2025 and API Top 10:2023, access control and IDOR, auth and JWT, injection, SSRF, deserialization, uploads, mass assignment, races and business logic, secrets, insecure defaults, supply chain, CI and cloud config. Defensive and white-box only, with false-positive checks, severity and fixes. Merged from ten sources by Anthropic, Sentry, OWASP, Trail of Bits, GitHub, Cloudflare and others ([sources](backend-security-audit/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r backend/security/backend-security-audit ~/.claude/skills/

# or for one project
cp -r backend/security/backend-security-audit <your-app>/.claude/skills/
```

Then ask Claude, for example "Do a security review of this API" or "Check this PR for vulnerabilities before we merge it".

## Layout

```
backend-security-audit/
  SKILL.md                               rules of engagement, seven-step audit workflow, severity, non-negotiables
  SOURCES.md                             the ten sources, links, licenses, what came from each
  references/
    rules-of-engagement.md               authorized scope, safe evidence, handling secrets
    threat-model.md                      assets, actors, entry points, trust boundaries, STRIDE
    owasp-top10-2025.md                  each OWASP Top 10:2025 category as backend checks
    owasp-api-top10-2023.md              each OWASP API Top 10:2023 category as backend checks
    vulnerability-patterns.md            23 vulnerability classes with search patterns and fixes
    secrets-config-and-supply-chain.md   secrets, fail-open defaults, dependencies, CI, containers, cloud
    verify-and-report.md                 verification, confidence, severity, report format, variants
```
