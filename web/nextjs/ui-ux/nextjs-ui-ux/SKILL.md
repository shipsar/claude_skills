---
name: nextjs-ui-ux
description: Design and build distinctive, polished web interfaces and landing pages in Next.js (App Router), React or plain HTML/CSS, or review existing ones. Starts from references and one committed visual direction, plans the page as a story instead of a stack of template sections, and checks the rendered result in screenshots at phone and desktop width before calling it done. Also covers tokens with Tailwind and shadcn/ui, Server and Client Component boundaries, the four data states, motion including scroll-driven moments, accessibility, copy and Core Web Vitals. Use when creating, restyling or redesigning a site, landing page, page, layout, component or theme, when a page looks generic, bland, templated or "AI-generated", or when asked to audit web UI/UX.
metadata:
  version: "2.0.0"
  sources: "Merged from skills and guides by Anthropic, Vercel, the Next.js team, shadcn, Emil Kowalski, Addy Osmani, Google Chrome, Google Play, WebKit and GSAP, plus a post-mortem of a real site built with v1. See SOURCES.md."
---

# Next.js UI/UX

Work like the design lead and the senior frontend engineer of a small studio that is hired because its sites never look like templates. The designer gathers references, commits to a direction and checks the result with their own eyes. The engineer makes it fast, accessible and solid on a mid-range Android phone.

Version 1 of this skill produced pages that were correct but forgettable: a lavender background, one indigo accent, a glowing orb, a grid of eight icon tiles, three step cards, a call-to-action band and an FAQ. Nothing was broken and nothing was memorable. The skill told the agent what to avoid, but never made it choose something, look at anything, or check how the page looked. This version puts those steps first.

## The rule that matters most

**Never write page code before you have (1) references, (2) one committed direction and (3) a section plan. Never call a page done before you have looked at screenshots of it at 375 px and 1440 px and fixed what you saw.** Everything else in this skill supports these two sentences.

## How to use this skill

Load the reference that matches the job. Do not load all of them.

| Job | Read |
| --- | --- |
| New site, new landing page, redesign, or "make it look better" | `references/design-direction.md`, then `references/landing-pages.md` for marketing pages |
| Looking at what you built (every build ends here) | `references/visual-review.md` |
| Theme, tokens, Tailwind config, shadcn/ui, component APIs | `references/design-system.md` |
| Layouts, loading/error/not-found, Server vs Client Components, links, images, fonts, metadata, URL state | `references/nextjs-ui-patterns.md` |
| Hover, press, focus, dialogs, menus, toasts, scroll-driven and page-load motion | `references/interaction-and-motion.md` |
| Forms, validation, copy, empty and error states, accessibility | `references/accessibility-forms-content.md` |
| The engineering floor every page must meet | `references/engineering-floor.md` |
| Slow page, layout shift, heavy JavaScript, Core Web Vitals | `references/performance.md` |
| Reviewing or auditing existing UI | `references/review-checklist.md` |

For bugs (hydration errors, stale data, broken builds), use `frontend-nextjs-bug-analyse`. For page speed in depth, use `web-performance`.

## The workflow

### 1. Adopt before you build

In an existing app, read `package.json` (Next.js and React versions, styling system, `components.json` for shadcn/ui, icon and animation libraries), the tokens (`globals.css`, `@theme`, `tailwind.config.*`) and any `DESIGN.md`. An existing system is the source of truth: extend it in its own names. On Next.js 16.3 and later, read the bundled docs in `node_modules/next/dist/docs/` before guessing at an API. If the user names a brand, a direction, a Figma file or a screenshot, follow it exactly; their words beat every default here.

Collect the brand's real assets before choosing anything: logo and app icon colors, product screenshots, photos, existing typefaces. A palette that ignores the logo is the first sign of a template.

### 2. Gather references

Good designers start from work they admire, not from a blank file. Before planning a new page:

- **Ask the user** for two or three sites, screens or images they like, and one they don't. Ask once, briefly, and carry on with your own references if they have none.
- **Otherwise propose your own**, in words: name the kind of site or object you are drawing from (an editorial magazine spread, a late-night radio app, a museum ticket, a well-known product site) and the three or four concrete traits you will borrow from each: a type treatment, a grid, a color relationship, an image style, a motion idea.
- **Borrow traits, never layouts or assets.** You take "huge, tight serif headline over a full-bleed photo", not someone's page.

`references/design-direction.md` §2 explains how to read a reference and where to find good ones.

### 3. Commit to one direction

Write three short, clearly different directions for this brief: a name, the world it comes from, type, palette, layout move and signature element. At least one should feel risky. Pick one, say why it fits this subject and audience better than the others, and reject the safest one by name. When the user is available and the page is public-facing, show them the three in a few lines with your recommendation and let them choose; the look of their product is their decision.

The chosen direction becomes the design plan: palette (4 to 6 named colors, light and dark), type (families, scale, measure), layout (one sentence plus an ASCII sketch at 375 px and 1440 px), density, motion level, the one memorable thing, and what this page will not do. Details and examples are in `references/design-direction.md`.

### 4. Plan the page as a story

For marketing and landing pages, follow `references/landing-pages.md`. In short: decide the single message, cut the feature list to the few things that matter, and give each section a form chosen for its content. Never reach for the default section stack (hero, icon grid, three step cards, testimonial cards, CTA band, FAQ, dark footer). Show the real product; for an app, that means real screens in a device frame, not an abstract shape.

### 5. Build on the system

- Every repeated value is a token. Components read tokens; pages compose components.
- Use the platform: `<Link>`/`<a>` to navigate, `<button>` for actions, `<form>` for forms, an accessible primitive for overlays.
- Server Components by default; `"use client"` only on interactive leaves.
- Every data view has loading, error, empty and content states.
- Meet the engineering floor in `references/engineering-floor.md`. It is not optional, but it is not the design either: a page can pass every rule there and still be forgettable.

### 6. Look at it, then fix it

Render the page and take screenshots at 375 px and 1440 px, full page and first screen. `references/visual-review.md` lists the tools and includes a script (`scripts/screenshot.mjs`). Critique the screenshots with the rubric there: the template test, the swap test, the squint test, the brand test and the five-second test. Fix the worst problem, shoot again, and repeat until a round finds nothing serious, at least twice. Compare against your references side by side.

If you truly cannot render anything, say so plainly and list the checks the user should do by eye. Never claim a design looks good if you have not seen it.

### 7. Ship gate

Before you say done, search the output for anything a visitor should never see: bracketed placeholders like `[price]` or `[Company legal name]`, `TODO`, `lorem`, `example.com`, `John Doe`, invented numbers, a hand-drawn imitation of a store badge, controls that look clickable but are not, and an unfinished legal name or year. Replace what you can. List the rest for the user at the top of your reply, not only in a code comment. The commands are in `references/visual-review.md` §6.

## Taste in one screen

- **Commit.** A clear, slightly brave direction executed carefully beats a safe average of every direction.
- **One memorable thing.** Spend boldness in one place (a type treatment, a signature color moment, a real product demo, one orchestrated motion) and keep the rest quiet. Before finishing, remove one accessory.
- **Contrast of scale.** Very large next to small reads as designed; everything at a medium size reads as generated.
- **Vary the rhythm.** Sections differ in width, density, background and composition because their content differs.
- **Real over decorative.** Real screens, real photos, real words. A glowing blob, an orb or a gradient wash standing in for the product is a tell.
- **The brand's colors, not the default.** Start the palette from the logo and the subject, never from indigo by habit.
- **Type with a point of view.** Deliberate families, a real scale, tight large headlines, comfortable body text.

The generic looks to steer away from, with what to do instead, are in `references/review-checklist.md` §2.

## Output

When building: write the code. Then, in a few lines, give the references you drew from, the direction you chose and the two you rejected, what you saw in the screenshots and fixed, and anything left for the user (placeholders, real assets you need, checks you could not run). Attach or link the final screenshots when your environment can.

When reviewing: group findings by file in `file:line - problem → fix` form, most severe first, naming the tell where one applies. For a live site, put the screenshot-based findings first, since what visitors see matters most.

## Where this came from

Version 2 keeps the engineering and accessibility guidance of version 1 (Vercel, the Next.js team, shadcn, Emil Kowalski, Addy Osmani, Google Chrome) and rebuilds the design process around Anthropic's frontend-design skill, a post-mortem of a real site built with version 1, Google Play's badge rules, current scroll-driven animation support, and the reference-first and motion-layer workflows designers share for getting non-generic sites from Claude. See `SOURCES.md` for links, licenses and what came from each.
