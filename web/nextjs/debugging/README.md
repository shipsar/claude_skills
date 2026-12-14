# Frontend bug skills for Next.js

| Skill | What it does |
| --- | --- |
| [`frontend-nextjs-bug-analyse`](frontend-nextjs-bug-analyse/SKILL.md) | Find, diagnose and fix bugs in Next.js and React frontends with a root-cause triage workflow and a catalogue of 170 bug classes. Merged from ten debugging and quality skills published by the Next.js team, obra/superpowers, Addy Osmani, Sentry, Vercel, Google Chrome DevTools, Emil Kowalski, Anthropic and Microsoft ([sources](frontend-nextjs-bug-analyse/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r web/nextjs/debugging/frontend-nextjs-bug-analyse ~/.claude/skills/

# or for one project
cp -r web/nextjs/debugging/frontend-nextjs-bug-analyse <your-app>/.claude/skills/
```

Then describe the bug, for example "The dashboard shows a hydration error after login" or "Find all the bugs in app/checkout".

## Layout

```
frontend-nextjs-bug-analyse/
  SKILL.md                         iron rule, Diagnose and Hunt modes, triage workflow, severity, output
  SOURCES.md                       the ten sources, links, licenses, what came from each
  references/
    catalog-rendering.md           A: hydration, server/client boundary, Suspense, error boundaries (27)
    catalog-data-and-routing.md    B: caching, revalidation, fetch races, Server Actions, routing (28)
    catalog-state-effects-forms.md C: state, effects, events, memory leaks, storage, forms (26)
    catalog-ui-and-content.md      D: CSS, images, fonts, browsers, a11y, dates, i18n, SEO (32)
    catalog-performance.md         E: LCP, CLS, INP, bundle, data, third parties (18)
    catalog-security-and-auth.md   F: auth, XSS, CSRF, secrets, cookies, headers (17)
    catalog-build-and-deploy.md    G: env vars, build errors, runtimes, deploy, version skew, upgrades (23)
    tools-and-techniques.md        DevTools, React DevTools, Next.js tooling, Playwright, heap snapshots, bisect
    bug-hunt-checklist.md          app map, rg patterns by category, runtime checks, worst-case data, report
```
