# Verify, rate, report, fix

Most automated security findings are false positives. The value of an audit is in separating real, exploitable issues from noise, and handing over fixes the team can ship.

## Contents

1. Verify every candidate
2. Confidence
3. Severity
4. Report format
5. Fixing
6. Variant analysis
7. Reviewing a diff or pull request

## 1. Verify every candidate

Answer these for each candidate before calling it a finding.

### Is the input attacker-controlled?

Trace backwards from the sink to the source.

| Attacker-controlled | Usually not attacker-controlled |
| --- | --- |
| Request params, body, headers, cookies, path | Environment variables and config files |
| Uploaded files and their names and metadata | Constants and hardcoded values |
| Webhook payloads (until signature verified) | Values from a verified, signed token you issued |
| Queue messages from producers you don't fully trust | Data written only by admins (but see below) |
| Data written by other users and read back (stored attacks) | Server-generated ids and timestamps |
| Third-party API responses, scraped pages, LLM output | |

"Admin-only" input still matters if admins can be phished, if the admin panel has XSS, or if the impact crosses a boundary admins shouldn't cross (for example running shell commands on the server).

### Is it already neutralized?

- Parameterized queries or ORM builders (SQLi).
- Autoescaping templates (XSS).
- Schema validation that forces types and ranges upstream.
- Middleware that enforces auth on the whole router (check it covers this route and method).
- Framework CSRF protection enabled globally.
- A WAF or gateway is defence in depth, not a fix; don't count it as neutralizing.

### Is it reachable, and by whom?

- Is the route registered and exposed? Behind which auth?
- Is the vulnerable code path behind a feature flag that's on in production?
- Which actor can reach it: anonymous, any user, user of another tenant, admin only?

### What's the concrete exploit?

Write it in two or three sentences: who does what, with which request, and what they gain. If you can't write a concrete scenario, it's not a confirmed finding.

### Can you prove it safely?

Best to worst:

1. A unit or integration test in the repo that demonstrates the exploit (and later proves the fix).
2. A request against a local or authorized staging instance with harmless data.
3. A precise code trace from source to sink with line numbers.

No destructive payloads, no real users' data, no production unless the user explicitly authorized it.

## 2. Confidence

| Level | Meaning | Where it goes |
| --- | --- | --- |
| Confirmed (90%+) | Traced and preferably demonstrated | Findings |
| Likely (80–90%) | Clear path; one assumption unverified (state the assumption) | Findings, with the assumption |
| Possible (50–80%) | Plausible, depends on things you couldn't check | "Needs verification" list |
| Theoretical (<50%) | Pattern match only | Drop |

## 3. Severity

Rate by impact and likelihood together. Consider: who can exploit it (anonymous beats authenticated beats admin), what they gain (code execution, all data, one user's data, information), how hard it is (one request vs a chain), and how much data or money is exposed.

| Severity | Rule of thumb |
| --- | --- |
| Critical | Anonymous or any user can run code, take over accounts at scale, read or change most data, or move money. Live production secrets exposed. Fix now. |
| High | Significant data exposure or privilege escalation with modest preconditions; SSRF to internal services or metadata; authenticated RCE. Fix before next release. |
| Medium | Limited exposure, needs user interaction or specific conditions; CSRF on meaningful actions; missing brute-force protection on auth. Fix soon. |
| Low | Defence-in-depth gaps, information leaks with little use, hardening. Fix when convenient. |

CVSS can be added if the team uses it; plain-language impact matters more.

## 4. Report format

Start with a short summary: scope, what was reviewed, the counts by severity, and the top three things to fix first.

Then one block per finding:

~~~~markdown
### [HIGH] IDOR lets any user read other users' invoices

- **Category:** OWASP A01:2025 Broken Access Control / API1:2023 BOLA
- **Location:** `src/invoices/invoices.controller.ts:42` (`GET /invoices/:id`)
- **Confidence:** Confirmed (integration test below fails before the fix)
- **Who can exploit:** any signed-in user

**Flow:** `req.params.id` → `invoiceService.get(id)` → `prisma.invoice.findUnique({ where: { id } })` → returned to the caller. No owner or tenant check.

**Exploit scenario:** A user signs in, opens one of their own invoices, then changes the id in the URL. Ids are sequential, so they can walk every invoice in the system, including names, addresses and amounts.

**Impact:** Exposure of all customers' billing data.

**Fix:**
```ts
const invoice = await prisma.invoice.findFirst({
  where: { id, accountId: req.user.accountId },
});
if (!invoice) throw new NotFoundException();
```

**Regression test:** user B requests user A's invoice and gets 404.

**Variants checked:** same pattern found in `GET /receipts/:id` (finding #4); `GET /payments/:id` is safe (scoped query).
~~~~

After findings:

- **Needs verification:** plausible issues with what to check.
- **Hardening suggestions:** low-severity improvements, briefly.
- **What looked good:** controls that are done well (so they're kept).
- **Out of scope / not reviewed:** be explicit, so nobody assumes coverage you didn't give.

Never paste real secrets, tokens or personal data into the report. Mask them.

## 5. Fixing

When asked to fix:

1. Write the failing test first (the exploit succeeds).
2. Fix the root cause at the right layer: scope the query, parameterize, allowlist, remove the dangerous call. Avoid fixes that only block one payload (blocklists, string replacement of `../`).
3. Add a guard at the boundary where possible (schema validation, central policy) so the class can't come back.
4. Run the test (now passes) and the existing suite.
5. One vulnerability per commit, with a message that explains the fix without giving a ready-made exploit if the repo is public.

## 6. Variant analysis

A confirmed bug is evidence of a pattern. After each finding:

1. Describe the bug abstractly: "object loaded by request id without owner scope".
2. Write a search for it (the `rg` patterns in `vulnerability-patterns.md` are starting points; Semgrep or CodeQL rules if the project uses them).
3. Check every hit with the same verification steps.
4. Report variants together and suggest a structural fix (a base repository method that always scopes by tenant; a lint rule; a route test that asserts a policy exists).

## 7. Reviewing a diff or pull request

- Report only issues the change introduces or makes reachable, but read the surrounding code to understand them.
- Raise the review depth for changes that touch auth, permissions, crypto, payments, file handling, deserialization, outbound requests, CI workflows, dependency manifests, or infrastructure.
- Red flags in a diff: removed validation or auth checks, new `@Public` or skip-auth decorators, new raw queries, `shell: true`, `verify=False`, new wildcard CORS, widened IAM or CI permissions, new dependencies, a reverted security fix (check `git log` and `git blame` on removed lines).
