# Design direction

How to decide what a page or site should look and feel like before writing code. The goal is a design that could only belong to this product, built on web conventions so it still feels fast and familiar.

## Contents

1. Ground the design in the subject
2. The design plan
3. Review the plan against the brief
4. Three dials: density, variance, motion
5. Color
6. Typography
7. Layout and composition
8. The first view (hero)
9. Writing a DESIGN.md
10. Working from Figma, a DESIGN.md or a screenshot

## 1. Ground the design in the subject

Distinctive choices come from the subject, not from a style library. A tax tool for freelancers, a ceramics studio, an internal incident dashboard and a children's reading site should not share a palette, type voice or density.

Pin down three things. If the brief does not state them, propose them in one line each and carry on:

- **Subject:** what the product is about, in concrete terms.
- **Audience:** who opens it, on what device, how often. A dashboard used all day wants density and speed; a launch page seen once can afford atmosphere.
- **Primary job:** the one thing the main view must make easy.

Use the subject's own world as raw material: its materials, vocabulary, colors, objects, rhythms and artifacts (receipts, labels, maps, tickets, specimens). Build with real content from the brief. Placeholder copy makes a design look as templated as placeholder styling.

## 2. The design plan

Write this before code. It is a thinking tool, not a deliverable; keep it short.

```
Subject / audience / job: ...
Palette:  background (#… / dark #…), surface, foreground, muted-foreground, border, accent
          -> CSS variables; accent is the only saturated color
Type:     <family> for display, <family or same> for body; scale 14/16/20/28/40/56;
          body measure 60–75 characters; tabular numbers for data
Layout:   one sentence + ASCII sketch at 375 px and 1280 px
Density 1–10   Variance 1–10   Motion 1–10
Memorable thing: ...
Reject: the 2–3 default looks this page will not use, and why
```

ASCII sketches are cheap and catch layout problems before code does:

```
375 px                         1280 px
+-----------------+            +--------------------------------------+
| logo      menu  |            | logo   nav nav nav          [Sign in] |
| H1 two lines    |            | H1 large, left    |  live product     |
| one-line value  |            | value line        |  demo / image     |
| [Primary CTA]   |            | [Primary] [Docs]  |                   |
| product image   |            +--------------------------------------+
+-----------------+            | 3 proof points in one row, no cards  |
```

## 3. Review the plan against the brief

Before writing code, ask of each line of the plan: is this a choice for this brief, or what I would produce for any similar page? A quick test is to imagine a similar prompt (another SaaS, another portfolio) and see whether you would arrive at the same plan. Where you would, change it and say what you changed and why. Then build.

Generated web design currently clusters around a few looks. All are legitimate for some briefs; none should appear only because it is the default:

1. warm cream background with a high-contrast serif and a terracotta accent;
2. near-black background with one acid-green or vermilion accent;
3. broadsheet layout with hairline rules, zero radius and dense columns;
4. the SaaS card kit: identical rounded cards, one radius everywhere, the same soft grey shadow, gradient washes;
5. template chrome: ALL-CAPS tracked eyebrows, `A · B · C` meta strings, `WORD — fragment` labels, near-black `#0B0B0B` for black, monospace for small labels, `→` on every link;
6. purple-to-blue gradients, glassmorphism and glowing blobs behind everything.

## 4. Three dials: density, variance, motion

Set three numbers from 1 to 10 and let them drive concrete choices.

- **Density.** 2–3: marketing and editorial, generous whitespace, one idea per screen. 5: product pages and settings. 8–9: dashboards, tables, admin tools, smaller type (13–14 px), tight rows, more on screen.
- **Variance.** How far the layout departs from a centered stack. Low: predictable grids, symmetric. High: asymmetric splits, overlapping elements, an editorial grid. High variance needs a strong grid underneath or it reads as messy.
- **Motion.** Low: state changes only. Medium: purposeful transitions on overlays and navigation. High: one orchestrated sequence on a rarely seen page. Product UI used daily rarely goes above 4.

## 5. Color

- Name colors by role, not by hue: `background`, `foreground`, `surface`/`card`, `muted`, `muted-foreground`, `border`, `ring`, `primary`, `accent`, `destructive`, `success`, `warning`.
- Most of the page is neutral. Use one accent at controlled saturation, and spend it on the primary action and one or two moments. A second accent needs a reason.
- Tint neutrals slightly toward the accent's hue so the palette feels related; on colored backgrounds, tint borders, shadows and text toward the same hue instead of using grey.
- Design light and dark together. Dark mode is not inverted light mode: lift surfaces by lightness rather than shadows, lower the accent's saturation slightly, and avoid pure white text on pure black.
- Check contrast for every text/background pair in both modes: 4.5:1 for body text, 3:1 for large text, icons and control borders that convey meaning. APCA gives a better perceptual reading for modern UI, but WCAG 2 ratios are still the legal baseline in most places, so meet both where you can.
- Set `color-scheme` on `<html>` so scrollbars and form controls follow the theme, and `theme-color` metadata so the browser chrome matches the page.
- Chart and status colors must be distinguishable with color-blindness and must not rely on hue alone (add labels, patterns or icons).

## 6. Typography

- Typography carries most of the personality. One family can be enough; if you use two, make them clearly different in role (display and body), not two similar sans-serifs.
- Choose typefaces deliberately for the subject, not the family you reach for on every project. Load them with `next/font` (see `nextjs-ui-patterns.md`), with only the weights and subsets you use.
- Set a real scale (for example a 1.2–1.333 ratio: 14, 16, 20, 24, 32, 40, 56) and use it everywhere. Line height falls as size rises: about 1.5–1.6 for body, 1.1–1.2 for large headings.
- Keep body text under about 75 characters per line (`max-width: 65ch` is a good start). Serif body text can run slightly longer and wants a little more line height.
- Use `font-variant-numeric: tabular-nums` for numbers that are compared or that change (prices, tables, timers, counters).
- Use the real ellipsis `…`, curly quotes, and non-breaking spaces between numbers and units (`10&nbsp;MB`) and inside short phrases that must not break.
- Avoid `text-wrap: balance` on body paragraphs; use it on headings. Use `text-wrap: pretty` on paragraphs to reduce orphans where supported.
- Avoid the commonest typographic tells: one accented word per headline, ALL-CAPS labels above everything, and labels that add nothing.

## 7. Layout and composition

- Visual structure is information. Borders, dividers, numbers, labels and eyebrows should encode something true about the content. Number items only when they are a sequence.
- Group with space first, then background, then a hairline. Reach for a card only when the item is a distinct, movable object (a product, a person, a file).
- Prefer CSS grid and flex with intrinsic sizing (`minmax`, `clamp`, `auto-fit`) over measuring in JavaScript.
- Design mobile and desktop at the same time. Check about 375 px, 768 px, 1280 px and an ultra-wide screen (zoom out to 50% to simulate). Cap content width on ultra-wide screens.
- Respect safe areas on phones with `env(safe-area-inset-*)` for fixed headers, footers and bottom bars, with `viewport-fit=cover`.
- Align every element to something on purpose: a grid line, a baseline, an edge or an optical center. Nudge by a pixel when optics beat geometry (icons in buttons, play triangles).
- Keep the primary action in the same place across pages.

## 8. The first view (hero)

The first view is the first thing anyone sees. Open with the most characteristic thing in the subject's world, in the most fitting form: a clear headline, a real product screenshot or live demo, an image, or an interactive moment. "Big number, small label, supporting stats and a gradient accent" is the default treatment; use it only when it is truly the best option.

- The headline says what the product does for whom, in plain words.
- One primary call to action, with a specific label. A secondary link at most.
- The hero image is the likely Largest Contentful Paint element: give it `priority`/`preload`, real dimensions and `sizes`.
- On product pages, show the product, not an abstract illustration of it.

## 9. Writing a DESIGN.md

For a design that will grow across many pages or be handed to other agents, record it in a `DESIGN.md` at the project root:

1. **Atmosphere:** three or four adjectives and the subject they come from.
2. **Color:** each role with its name, hex (light and dark) and when to use it.
3. **Typography:** families, the scale, weights and their jobs.
4. **Shape and depth:** radii in words and numbers ("buttons 8 px, cards 12 px, never fully round except avatars"), border and shadow rules.
5. **Layout:** grid, max widths, spacing scale, density.
6. **Components:** the core components and their variants.
7. **Motion:** durations, easing, what animates and what never does.
8. **Voice:** tone, button verbs, how errors and empty states speak.
9. **Do not:** the looks and patterns this product rejects.

Keep it short enough to read in two minutes. Update it when the design changes.

## 10. Working from Figma, a DESIGN.md or a screenshot

- When a design exists, implement it; do not redesign it. The screenshot is the visual target, the structured design data (variables, components, auto layout) is the spec.
- Map design variables to existing tokens before creating new ones. Reuse existing components before writing new markup.
- Convert absolute positioning into flex and grid with real responsive behavior; a design frame is one width, the web is all widths.
- Use the exported assets exactly; do not swap icons or images for "similar" ones.
- Compare the rendered page with the design at the same width before calling it done.
