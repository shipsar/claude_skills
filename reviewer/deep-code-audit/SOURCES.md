# Sources and credits

`deep-code-audit` and the agents in `reviewer/agents/` take ideas from the audit skills below, ranked by influence. Everything here is written fresh; no text was copied. Read on 22 December 2026 at the commits listed.

| # | Source | Publisher | License | Commit |
| --- | --- | --- | --- | --- |
| 1 | [security-audit-skill](https://github.com/cloudflare/security-audit-skill) | Cloudflare | MIT | ff8913c |
| 2 | [claude-security plugin](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/claude-security) | Anthropic | Proprietary; ideas only | c9308d8 |
| 3 | [defending-code-reference-harness](https://github.com/anthropics/defending-code-reference-harness) (triage, threat-model) | Anthropic | Apache-2.0 | d3bea6b |
| 4 | [pr-review-toolkit](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/pr-review-toolkit) (silent-failure-hunter) | Anthropic | Apache-2.0 | c9308d8 |
| 5 | [skills](https://github.com/trailofbits/skills) (vulnerability-triage-brocards, spec-to-code-compliance, dimensional-analysis) | Trail of Bits | CC BY-SA 4.0; ideas only | c8b8821 |
| 6 | [security-threat-model](https://github.com/openai/skills/tree/main/skills/.curated/security-threat-model) | OpenAI | Apache-2.0 | 49f948f |
| 7 | [find-bugs, security-review](https://github.com/getsentry/skills) | Sentry | Apache-2.0 | c6bfe45 |
| 8 | [llm-security](https://github.com/semgrep/skills) | Semgrep | Semgrep Rules License; ideas only | 68177b8 |

## What came from each

1. **Cloudflare:** comparing an entry point with its peers, the pass over stored states that grant access, following a record through its derived copies, treating prompt injection as a finding only when a boundary fails, and separate agents for finding and checking.
2. **Anthropic claude-security:** a verdict built from separate yes or no questions, each tied to a file and line.
3. **Anthropic defending-code harness:** ranking by preconditions instead of the scanner's severity, and removing duplicates by root cause.
4. **Anthropic silent-failure-hunter:** treating error handling as an audit subject of its own.
5. **Trail of Bits:** reasons to accept or dismiss a report, comparing a specification with its implementation, and following units through arithmetic.
6. **OpenAI:** a threat model tied to evidence in the repository.
7. **Sentry:** checking for existing mitigations before reporting.
8. **Semgrep:** the areas to cover in LLM features.

## Looked at and not used

[deepsec](https://github.com/vercel-labs/deepsec) (Vercel, 631c499) and the [Gemini CLI security](https://github.com/gemini-cli-extensions/security) and [code review](https://github.com/gemini-cli-extensions/code-review) extensions (Google, 2227f3c and dd1a10d) are tools to run, not methods to merge. They are worth trying as a second opinion.

## Where the sources disagreed

- **Number of agents.** Cloudflare's full audit can start more than a hundred. Most teams can't afford that often, so this skill groups the work into about ten passes and suggests four to six agents.
- **Proof.** Cloudflare's six-phase audit wants findings reproduced in a sandbox; Anthropic's triage never runs the target. This skill confirms from source and asks for a failing test with the fix.
- **Error handling.** The silent-failure agent rates any unlogged error as critical. This skill rates it by the damage the false result does.
