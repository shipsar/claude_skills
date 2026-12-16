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
  SKILL.md                         design-first workflow: references, direction, story, screenshots, ship gate
  SOURCES.md                       sources, links, licenses, what came from each, v2 changes
  scripts/screenshot.mjs           phone and desktop screenshots, plus a section audit
  references/
    design-direction.md            references, three directions, design plan, color, type, layout, imagery
    section-research.md            study the category's best pages, section library, minimum depth
    visual-assets.md               a visual for every section: screens, SVG, licensed photos, 3D
    landing-pages.md               section plan, one message, showing the product, store badges, footer
    visual-review.md               screenshot loop, rubric, ship gate for placeholders
    engineering-floor.md           the rules every page meets (semantics, system, motion, a11y, assets)
    design-system.md               tokens, Tailwind v4, dark mode, shadcn/ui, component APIs
    nextjs-ui-patterns.md          Server/Client Components, loading and error UI, images, fonts, metadata
    interaction-and-motion.md      interaction basics, frequency gate, durations, springs, scroll-driven motion
    accessibility-forms-content.md semantics, keyboard, contrast, forms, four states, copy, i18n
    performance.md                 Core Web Vitals, LCP, CLS, INP, bundle, data, re-renders
    review-checklist.md            fast pass, 34 tells of generic UI, grep checks, output format
```
