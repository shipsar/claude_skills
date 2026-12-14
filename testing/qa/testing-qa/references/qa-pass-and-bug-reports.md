# QA passes and bug reports

Automated tests check what you thought of. A QA pass looks for what nobody thought of.

## Contents

1. Exploratory testing sessions
2. Heuristics to vary
3. Release QA checklist
4. Writing a bug report
5. Severity and priority

## 1. Exploratory testing sessions

Run time-boxed sessions (30 to 90 minutes) with a charter:

```
Explore <area or feature>
with <resources: data, devices, accounts, tools>
to discover <the kind of problem: data loss, confusing states, access leaks, crashes>
```

During the session, note what you tried, what you saw, questions and bugs. At the end, summarize coverage (what you did and did not explore) and file bugs. Turn any bug that could come back into an automated test.

## 2. Heuristics to vary

- **Inputs:** empty, very long, special characters, emoji, right-to-left text, pasted rich text, leading and trailing spaces, numbers at limits, negative numbers, decimals in the wrong locale.
- **Actions:** double-click and double-submit, back and forward, refresh mid-flow, open in two tabs, cancel halfway, undo, keyboard only.
- **State:** new user, user with lots of data, deleted or archived items, expired session, changed permissions while the page is open.
- **Environment:** slow and offline network, small and large screens, zoom 200%, dark mode, other browsers, iOS and Android, low battery mode, other time zones and languages.
- **Interruptions (mobile):** incoming call, app backgrounded, notification tapped, permission denied then granted in settings, device rotated, storage full.
- **Users:** a screen reader user, a first-time user, a power user, an attacker poking at IDs in URLs.
- **Time:** midnight, end of month, daylight saving change, items expiring during the session.

## 3. Release QA checklist

- [ ] All automated tests green on the release build, on every target platform.
- [ ] Smoke test of critical journeys on the actual release artifact (not a dev build), on real devices for mobile.
- [ ] New features: acceptance criteria checked one by one, plus an exploratory session for high-risk ones.
- [ ] Upgrade path: existing users and existing data work after the update; migrations ran; old app versions still work against the new backend.
- [ ] Feature flags in the intended state per environment.
- [ ] Error tracking, analytics and logging receive events from the new build.
- [ ] Accessibility spot check: keyboard or screen reader through the new flows.
- [ ] Performance spot check: startup time, key page load, no new jank.
- [ ] Rollback plan known and tested.
- [ ] Release notes written for users.

## 4. Writing a bug report

A good report lets someone who wasn't there reproduce the bug in minutes.

```
Title: <What is wrong, where> e.g. "Checkout charges twice when Pay is double-tapped on Android"

Environment: app version/build, OS and version, device or browser, account type, environment (staging/prod)

Steps to reproduce:
1. ...
2. ...

Expected: what should happen
Actual: what happened (exact error text)
Frequency: always | sometimes (n of m tries) | once

Evidence: screenshot, video, console or device logs, request IDs, trace links
Impact: who is affected and how badly
Notes: workaround, first bad version if known, suspected area
```

Rules: one bug per report; exact text over paraphrase; the smallest set of steps that still reproduces; remove personal data from logs and screenshots.

## 5. Severity and priority

| Severity | Meaning |
| --- | --- |
| Critical | Data loss, security breach, payments wrong, app unusable for many users, no workaround |
| High | A main feature broken or wrong for many users; workaround is hard |
| Medium | A feature partly broken, or broken for some users; reasonable workaround |
| Low | Cosmetic, minor inconvenience, rare edge case |

Priority is when to fix, set by the team from severity, reach and timing. A low-severity typo on the pricing page can still be high priority.
