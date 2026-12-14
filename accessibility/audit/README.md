# Accessibility audit skills

| Skill | What it does |
| --- | --- |
| [`accessibility-audit`](accessibility-audit/SKILL.md) | Audit, fix and guard accessibility of websites, web apps and React Native or Expo apps against WCAG 2.2 AA: WCAG-EM scoping and sampling, axe and Lighthouse scans, keyboard and screen reader checks, all 55 A and AA criteria with test methods, fix patterns for web and mobile, CI guards and a per-criterion report. Merged from ten sources by W3C, AccessLint, Deque, Vercel, Addy Osmani and others ([sources](accessibility-audit/SOURCES.md)). |

## Install

```bash
# for every project on this machine
cp -r accessibility/audit/accessibility-audit ~/.claude/skills/

# or for one project
cp -r accessibility/audit/accessibility-audit <your-app>/.claude/skills/
```

Then ask Claude, for example "Run a WCAG 2.2 AA audit of the checkout flow", "Make this dialog accessible" or "Review this PR for accessibility regressions".

## Layout

```
accessibility-audit/
  SKILL.md                   workflow, severity, evidence basis, things not to do
  SOURCES.md                 the sources, links, licenses, what came from each
  references/
    wcag-22-checklist.md     all 55 A and AA criteria with how to test each
    testing-methods.md       axe, lint, keyboard, screen readers, zoom, contrast, motion
    web-fix-patterns.md      ARIA rules, forms, dialogs, menus, images, focus, SPA routing
    mobile-react-native.md   roles, labels, grouping, targets, dynamic type, announcements
    audit-report.md          WCAG-EM steps, sampling, report template
    review-checklist.md      PR review, CI guards, grep checks
```
