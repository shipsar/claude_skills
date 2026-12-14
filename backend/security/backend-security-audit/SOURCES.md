# Sources and credits

`backend-security-audit` merges ideas from the security review skills and standards below, ranked by how much they shaped it. All text here is written fresh; no source file was copied. OWASP category names are used as published.

Snapshots were read on 14 December 2026 at the commits listed.

| # | Source | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | claude-code-security-review (security audit prompt and false-positive filtering) | Anthropic | [github.com/anthropics/claude-code-security-review](https://github.com/anthropics/claude-code-security-review) | MIT | 0c6a49f |
| 2 | security-review, find-bugs | Sentry | [github.com/getsentry/skills](https://github.com/getsentry/skills/tree/main/skills) | Apache-2.0 (its references derive from the OWASP Cheat Sheets, CC BY-SA); ideas only | c6bfe45 |
| 3 | OWASP Top 10:2025 | OWASP Foundation | [owasp.org/Top10](https://owasp.org/Top10/) | CC BY 3.0 | n/a |
| 4 | OWASP API Security Top 10:2023 | OWASP Foundation | [owasp.org/API-Security](https://owasp.org/API-Security/editions/2023/en/0x11-t10/) | CC BY-SA 4.0; category names only | n/a |
| 5 | insecure-defaults, sharp-edges, fp-check, variant-analysis, differential-review, audit-context-building, supply-chain-risk-auditor | Trail of Bits | [github.com/trailofbits/skills](https://github.com/trailofbits/skills) | CC BY-SA 4.0; ideas only | c8b8821 |
| 6 | OWASP Cheat Sheet Series and ASVS | OWASP Foundation | [cheatsheetseries.owasp.org](https://cheatsheetseries.owasp.org/) | CC BY-SA 4.0; ideas only | n/a |
| 7 | stride-analysis-patterns, threat-mitigation-mapping, sast-configuration, auth-implementation-patterns | Seth Hobson (wshobson/agents) | [github.com/wshobson/agents](https://github.com/wshobson/agents/tree/main/plugins/security-scanning/skills) | MIT | 36715e2 |
| 8 | Security hardening for GitHub Actions | GitHub | [docs.github.com](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions) | CC BY 4.0; ideas only | n/a |
| 9 | Workers best practices (secure randomness, timing-safe comparison) | Cloudflare | [github.com/cloudflare/skills](https://github.com/cloudflare/skills) | Apache-2.0 | a1a43d2 |
| 10 | Well-Architected security pillar skills | AWS samples | [github.com/aws-samples/sample-well-architected-skills-and-steering](https://github.com/aws-samples/sample-well-architected-skills-and-steering) | MIT-0 | e81835b |

## What came from each

1. **Anthropic security review:** the three-phase method (understand the repo's security context, compare the change against its patterns, then assess), reporting only high-confidence exploitable issues with a concrete exploit scenario, the list of finding types to exclude (generic DoS, rate limits on cheap endpoints, secrets on disk handled elsewhere, theoretical issues), and severity tied to real impact.
2. **Sentry security-review:** the "is the input actually attacker-controlled?" test, checking framework mitigations before reporting, the confidence levels and the "needs verification" bucket, and per-class reference checklists.
3. **OWASP Top 10:2025:** the categories, including the new Software Supply Chain Failures and Mishandling of Exceptional Conditions, and SSRF folded into Broken Access Control.
4. **OWASP API Top 10:2023:** API-specific categories, especially object and property level authorization and sensitive business flows.
5. **Trail of Bits:** fail-open defaults as a first-class bug class, dangerous API sharp edges, a structured false-positive check before reporting, variant analysis after each confirmed bug, risk triggers that raise review depth on a diff, and supply-chain risk signals for dependencies.
6. **OWASP Cheat Sheets and ASVS:** the specific defences (SSRF layers, password storage, session handling, XXE settings, file upload checks).
7. **wshobson/agents:** STRIDE threat modelling per component, mapping threats to mitigations, and authentication implementation patterns.
8. **GitHub Actions hardening:** `pull_request_target` risks, script injection from event fields, pinning actions by SHA, minimal token permissions and OIDC.
9. **Cloudflare:** cryptographically secure randomness and constant-time comparison for secrets.
10. **AWS Well-Architected:** least-privilege IAM, encryption, detection and infrastructure checks.

## Where the sources disagreed

- **Rate limits and DoS.** Anthropic's review excludes them as noise; OWASP API4 lists unrestricted resource consumption as a top risk. This skill reports missing limits on credential, OTP, payment and expensive or paid endpoints, and drops them for cheap, non-sensitive ones.
- **How much to report.** Anthropic and Sentry report only high-confidence issues; Trail of Bits' audit style also records weaker leads. This skill keeps findings at roughly 80% confidence or more and puts the rest under "Needs verification".
- **Proof.** Some guides accept a code trace; others want a working exploit. This skill prefers a regression test in the repo, accepts a precise trace, and never runs attacks outside the authorized scope.
