# Severity, de-duplication and the report

## Contents

1. One severity scale
2. Mapping specialist ratings
3. Confidence and evidence
4. De-duplication and grouping
5. Verdict
6. Report template
7. Finding line format

## 1. One severity scale

| Level | Name | Meaning | Examples |
| --- | --- | --- | --- |
| **P0** | Blocker | Exploitable security hole, data loss or corruption, money wrong, outage, or a core task impossible for a group of users. Must fix before merge or release. | IDOR on invoices; migration locks the orders table for minutes; checkout button unreachable by keyboard; secrets in the client bundle; no working backups |
| **P1** | High | Serious bug or risk likely to hit users or operations soon; strong workaround needed. Fix before release, or ship only with an explicit, owned exception. | Missing timeout on payment provider; N+1 on the main list page; flaky auth test hidden by retries; errors swallowed in the order worker |
| **P2** | Medium | Real problem with limited impact, or a design issue that will cost more later. Schedule it. | Missing empty state; inconsistent API errors; low contrast on secondary text; missing index on an admin report |
| **P3** | Low | Polish, small improvements, hygiene. Fix when nearby. | Naming, small duplication, a vague commit message, a missing alt on a decorative image |

Rate by **impact × likelihood × reach**. A severe bug behind an admin-only, rarely used path may be P1, not P0; a minor bug on the most used page may move up.

## 2. Mapping specialist ratings

| Specialist label | Maps to |
| --- | --- |
| Critical (security, a11y, bug hunts, SEO) | P0 |
| High / Serious | P1 |
| Blocker (code review) | P0 or P1 by impact |
| Should fix / Medium / Moderate | P2 |
| Low / Minor / Suggestion | P3 |
| Nit | P3, or leave out |
| Question | "Questions for the team" section, not rated |
| Lead not confirmed / needs confirmation | "Leads to check" section, not rated |

When two specialists rate the same finding differently, keep the higher rating and say why.

## 3. Confidence and evidence

Each finding states its evidence basis:

- **Verified:** reproduced with a test, command, query plan, screenshot, or a clear trace from source to sink with no guard.
- **Strong:** clear in the code, guard searched for and not found, but not executed.
- **Lead:** plausible, needs a person or a running system to confirm. Goes in "Leads to check".

Keep P0 and P1 findings verified or strong. Drop findings you can't describe with a concrete trigger and consequence.

## 4. De-duplication and grouping

- **Same root cause, several symptoms:** one finding, list the symptoms (a missing authorization helper causing IDOR in five endpoints is one P0 with five locations).
- **Same pattern, many places:** one finding with the count and the list of locations, and a fix at the shared level (lint rule, helper, component).
- **Related findings across specialists:** cross-reference rather than merge (a missing index found by the database review and a slow page found by the web review: link them).

## 5. Verdict

End with one of:

- **Ship / Approve:** no P0 or P1; P2s scheduled.
- **Ship with fixes / Approve with changes:** P1s that are small and well understood; list them.
- **Don't ship / Request changes:** any P0, or P1s without an owner and plan.

For a full audit, replace the verdict with a **fix-first plan**: the 3 to 7 changes that remove the most risk, in order, each with effort (S/M/L).

## 6. Report template

```markdown
# Review: <repo or PR>, <date>

## Summary
Mode: PR review | full audit | release gate.   Scope: <...>
Stack: <detected>.   Specialists run: <list>.   Not run: <list and why>
Baseline: tests <pass/fail counts>, types <ok/n errors>, lint <ok/n>, build <ok/failed>, dependency audit <n critical/high>
Result: P0 <n>, P1 <n>, P2 <n>, P3 <n>

**Verdict:** <Ship | Ship with fixes | Don't ship>, because <one sentence>.

## Fix first
1. <P0 finding title> - <one line on the fix> (S)
2. ...

## P0 Blockers
### R-001 <title>   [security | data | correctness | ...]   (verified)
- Where: `path/file.ts:42` (+3 more: ...)
- What happens: <scenario: input or situation -> consequence, who is affected>
- Evidence: <test, command output, trace>
- Fix: <concrete change, ideally a snippet>
- Found by: backend-security-audit; also seen by senior-code-review

## P1 High
...

## P2 Medium
- R-0xx `path:line` - problem -> fix   [area]

## P3 Low
- grouped one-liners

## Leads to check
- <plausible issue, what would confirm it>

## Questions for the team
- ...

## What's good
- Strengths worth keeping (2 to 5 bullets)

## Not checked
- <what wasn't covered and why: no running app, no device, no prod access>
```

## 7. Finding line format

For subagents and short lists: `P1 [area] path/file.ext:LINE - problem (scenario) -> fix (evidence: verified|strong)`.
