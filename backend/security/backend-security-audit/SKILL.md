---
name: backend-security-audit
description: Think like an ethical hacker to find and fix security vulnerabilities in backend code you own or are authorized to review. Defensive, white-box audit of source, config and infrastructure-as-code covering the OWASP Top 10 (2025) and OWASP API Security Top 10 (2023) - broken access control and IDOR, authentication and session/JWT flaws, injection (SQL, NoSQL, command, template), SSRF, insecure deserialization, path traversal and file uploads, mass assignment, business-logic and race-condition abuse, cryptography and secrets, insecure defaults, dependency and supply-chain risk, misconfiguration, logging gaps and exception handling. Includes threat modelling, source-to-sink tracing, false-positive verification, severity rating and a fix-first report. Use when asked for a security review, pentest-style audit, "find vulnerabilities", OWASP check, or before shipping auth, payment, file or admin features.
metadata:
  version: "1.0.0"
  sources: "Merged from security skills and standards published by Anthropic, Sentry, Trail of Bits, OWASP, Seth Hobson's agents, GitHub and Cloudflare. See SOURCES.md."
---

# Backend security audit (ethical hacker mode)

Think like an attacker, act like a defender. An ethical hacker reads the code asking "how would I abuse this?", proves each weakness is real with the least intrusive evidence possible, and hands the owner a clear fix. The output is a safer system, not a trophy.

## Rules of engagement

This skill is for **authorized, defensive review**: code the user owns or has permission to audit, in their repo, their staging environment, or a lab.

- Review source code, configuration, IaC, dependency manifests and logs. This is white-box work; it needs no attacks on live systems.
- Do not scan, probe, brute-force or exploit any system the user hasn't explicitly said they own and authorized for testing. Never target third-party services, other people's infrastructure, or production without written go-ahead and a plan.
- Prove findings with safe evidence: a code trace, a failing unit or integration test, or a request against a local or staging instance. No destructive payloads, no data exfiltration, no persistence, no denial of service.
- If you find live secrets, report their location and type, recommend rotation, and do not use them or print their values.
- Findings are confidential to the user. Don't publish them or open public issues.
- Full rules: `references/rules-of-engagement.md`.

## How to use this skill

| Job | Read |
| --- | --- |
| Start of any audit: scope, rules, threat model, attack surface | `references/rules-of-engagement.md`, `references/threat-model.md` |
| Checking against OWASP Top 10:2025 | `references/owasp-top10-2025.md` |
| Checking an API against OWASP API Top 10:2023 | `references/owasp-api-top10-2023.md` |
| Specific vulnerability classes, with vulnerable and safe patterns | `references/vulnerability-patterns.md` |
| Secrets, insecure defaults, dependencies, CI/CD, containers, cloud config | `references/secrets-config-and-supply-chain.md` |
| Verifying findings, rating severity, writing the report, fixing | `references/verify-and-report.md` |

## The audit workflow

### 1. Scope

Confirm what's in scope (repo paths, services, environments) and what kind of review: a diff/PR (report only on the change, research the whole codebase) or a full audit. Note the stack, frameworks and their built-in protections.

### 2. Build context and a threat model

Before hunting, understand the system (`references/threat-model.md`):

- **Assets:** what an attacker wants (accounts, money, personal data, admin powers, compute, secrets).
- **Actors:** anonymous user, authenticated user, user of another tenant, admin, internal service, compromised dependency.
- **Entry points:** HTTP routes, GraphQL resolvers, RPC methods, webhooks, queue consumers, file uploads, cron jobs, CLI and admin tools.
- **Trust boundaries:** where untrusted data crosses into trusted code or privileged operations.
- **Security controls:** where authentication, authorization, validation, encoding and rate limiting live (middleware, decorators, policies).

### 3. Map sources to sinks

Trace attacker-controlled input (**sources**: params, body, headers, cookies, path, uploaded files, webhook payloads, messages, data written by other users) to dangerous operations (**sinks**: SQL/NoSQL queries, shell, file paths, templates, outbound URLs, deserializers, redirects, HTML output, authorization decisions, money movement). Every path without proper validation, parameterization, encoding or authorization is a candidate.

### 4. Hunt by category

Walk the OWASP lists and the pattern catalogue. Prioritize: access control and IDOR, authentication, injection, SSRF, secrets, business logic and races, then the rest. Use grep patterns from `references/vulnerability-patterns.md` to find candidates fast, then read the code.

### 5. Verify every candidate

For each candidate, answer (`references/verify-and-report.md`):

- Is the input really attacker-controlled, or server-controlled config?
- Does the framework, middleware or upstream validation already neutralize it?
- Is the code reachable, and by which actor?
- What's the concrete exploit scenario and impact?

Report only findings you're confident are exploitable (roughly 80% or more). Put plausible-but-unconfirmed ones under "Needs verification". Drop theoretical ones.

### 6. Report with fixes

Each finding: severity, category (OWASP id), location, vulnerable flow from source to sink, exploit scenario in plain words, impact, the fix (with code), and a regression test. Then hunt for **variants** of each confirmed bug across the codebase.

### 7. Fix (when asked)

Fix the root cause (parameterize, authorize per object, allowlist, encode, remove the dangerous call), add a test that the exploit fails, and add a guard at the boundary. One vulnerability per commit.

## Severity at a glance

| Severity | Typical examples |
| --- | --- |
| Critical | Unauthenticated RCE, SQL injection reaching data, authentication bypass, IDOR exposing all users' sensitive data, leaked production secrets in the repo |
| High | Authenticated RCE, SSRF to cloud metadata or internal admin APIs, privilege escalation, IDOR on sensitive objects, stored XSS in admin views, payment logic abuse |
| Medium | CSRF on state-changing actions, path traversal limited to readable files, user enumeration with impact, missing rate limit on login or OTP |
| Low | Verbose errors, missing security headers, weak but non-critical crypto choices |

## Non-negotiables

- Never weaken a security control to make something work (disabling TLS verification, CSRF, auth middleware, or input validation).
- Never paste real secrets, tokens or personal data into findings, logs or commits.
- Never run exploit attempts against systems outside the authorized scope.
- Authorization is checked on the server for every object and every function, never trusted from the client.
- A finding without a fix is half a finding.
