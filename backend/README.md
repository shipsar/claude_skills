# Backend skills

Agent skills for building, running, reviewing and securing backends: APIs, services, workers and jobs. Each skill merges the best published Claude and agent skills and engineering guides on its subject, credited in its `SOURCES.md`.

| Folder | What's inside |
| --- | --- |
| [`bugs/`](bugs/) | [`backend-bug-hunter`](bugs/backend-bug-hunter/SKILL.md): find, diagnose and fix every class of backend bug |
| [`architecture/`](architecture/) | [`backend-architecture`](architecture/backend-architecture/SKILL.md): design and review backend architecture, APIs and data |
| [`hosting/`](hosting/) | [`backend-hosting`](hosting/backend-hosting/SKILL.md): choose a platform, containerize, CI/CD and safe releases |
| [`server/`](server/) | [`backend-server-ops`](server/backend-server-ops/SKILL.md): observability, SLOs, alerting, incidents and capacity |
| [`code-quality/`](code-quality/) | [`senior-code-review`](code-quality/senior-code-review/SKILL.md): senior-level code review and code health |
| [`security/`](security/) | [`backend-security-audit`](security/backend-security-audit/SKILL.md): ethical hacker security audit (OWASP Top 10 and API Top 10) |
| [`testing/`](testing/) | [`backend-testing`](testing/backend-testing/SKILL.md): unit, integration with Testcontainers, API, Pact contract, async and k6 performance tests |

## Install all of them

```bash
for s in backend/*/*/; do cp -r "$s" ~/.claude/skills/; done
```

## Top sources used

Ranked by how much they shaped these skills. Each skill's `SOURCES.md` has commits, licenses and what came from each.

1. [Anthropic, claude-code-security-review](https://github.com/anthropics/claude-code-security-review) (MIT): security audit method and false-positive filtering.
2. [Sentry, skills](https://github.com/getsentry/skills) (Apache-2.0): find-bugs, code-review and security-review skills.
3. [Trail of Bits, skills](https://github.com/trailofbits/skills) (CC BY-SA 4.0, ideas only): insecure defaults, sharp edges, differential review, variant analysis.
4. [obra/superpowers](https://github.com/obra/superpowers) (MIT): systematic debugging, test-first fixes, verification before done.
5. [AWS Well-Architected skills](https://github.com/aws-samples/sample-well-architected-skills-and-steering) (MIT-0) and the [Amazon Builders' Library](https://aws.amazon.com/builders-library/): reliability, timeouts, retries, idempotency.
6. [Google eng-practices](https://github.com/google/eng-practices) (CC BY 3.0) and the [SRE books](https://sre.google/books/): code review standard, SLOs and burn-rate alerting.
7. [OWASP Top 10:2025](https://owasp.org/Top10/) and [API Security Top 10:2023](https://owasp.org/API-Security/): security categories.
8. [wshobson/agents](https://github.com/wshobson/agents) (MIT): architecture, observability, incident and security skills.
9. [Cloudflare, skills](https://github.com/cloudflare/skills) (Apache-2.0): Workers best practices and anti-patterns.
10. [Microsoft Azure Architecture Center](https://learn.microsoft.com/azure/architecture/) and [Stripe's API and idempotency guides](https://docs.stripe.com/api/idempotent_requests): cloud patterns and API design.
