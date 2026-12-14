# UI/UX skills for Next.js

| Skill | What it does |
| --- | --- |
| [`nextjs-ui-ux`](nextjs-ui-ux/SKILL.md) | Design, build and review distinctive, accessible, fast Next.js and React interfaces. Merged from ten UI/UX skills published by Vercel, Anthropic, the Next.js team, shadcn/ui, Emil Kowalski, Addy Osmani and Google Chrome DevTools ([sources](nextjs-ui-ux/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r web/nextjs/ui-ux/nextjs-ui-ux ~/.claude/skills/

# or for one project
cp -r web/nextjs/ui-ux/nextjs-ui-ux <your-app>/.claude/skills/
```

Then ask Claude to build or review a page, for example "Design the pricing page for my Next.js app" or "Review the UI of app/dashboard".

## Layout

```
nextjs-ui-ux/
  SKILL.md                         core workflow and non-negotiables
  SOURCES.md                       the ten sources, links, licenses, what came from each
  references/
    design-direction.md            subject, design plan, color, type, layout, hero, DESIGN.md, Figma
    design-system.md               tokens, Tailwind v4, dark mode, shadcn/ui, component APIs
    nextjs-ui-patterns.md          Server/Client Components, loading and error UI, images, fonts, metadata
    interaction-and-motion.md      interaction basics, frequency gate, durations, springs, reduced motion
    accessibility-forms-content.md semantics, keyboard, contrast, forms, four states, copy, i18n
    performance.md                 Core Web Vitals, LCP, CLS, INP, bundle, data, re-renders
    review-checklist.md            fast pass, 24 tells of generic UI, grep checks, output format
```
