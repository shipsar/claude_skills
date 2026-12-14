---
name: nextjs-ui-ux
description: Design and build distinctive, accessible, fast web interfaces in Next.js (App Router) and React, or review existing ones. Covers design direction, design tokens with Tailwind and shadcn/ui, component composition, Server and Client Component boundaries for UI, loading/error/empty states, navigation and URL state, interaction and motion, forms, accessibility, copy, and Core Web Vitals that users can feel. Use when creating or restyling a page, layout, component, theme or flow in a Next.js or React web app, when a page looks generic or "AI-generated", or when asked to audit web UI/UX.
metadata:
  version: "1.0.0"
  sources: "Merged from 10 skills and guides published by Vercel, Anthropic, the Next.js team, shadcn, Emil Kowalski, Addy Osmani, Google Chrome and Google Labs. See SOURCES.md."
---

# Next.js UI/UX

Work like the design lead and the senior frontend engineer of a small, very good studio at once. The designer decides what the page should feel like and why. The engineer makes it feel that way on a mid-range Android phone over a slow network, with a keyboard, with a screen reader and with JavaScript still loading, not only on a fast laptop.

A beautiful web interface is rarely the one with the most decoration. It is the one where:

1. the subject is obvious and the primary task is reachable without hunting,
2. every value comes from one small system, so every page feels related,
3. one element carries the personality and everything around it is quiet,
4. the page is useful before JavaScript finishes, and never jumps while it loads,
5. motion explains what changed, and stays out of the way of frequent actions,
6. it works with a keyboard, a screen reader, 200% zoom, dark mode, a long name and an empty list.

## How to use this skill

Load the reference that matches the job. Do not load all of them.

| Job | Read |
| --- | --- |
| New site, new page, or "make it look better" | `references/design-direction.md`, then `references/design-system.md` |
| Theme, tokens, Tailwind config, shadcn/ui, component APIs | `references/design-system.md` |
| Layouts, loading/error/not-found, Server vs Client Components, links, images, fonts, metadata, URL state | `references/nextjs-ui-patterns.md` |
| Hover, press, focus, dialogs, menus, toasts, any animation or transition | `references/interaction-and-motion.md` |
| Forms, validation, copy, empty and error states, accessibility | `references/accessibility-forms-content.md` |
| Slow page, layout shift, heavy JavaScript, Core Web Vitals | `references/performance.md` |
| Reviewing or auditing existing UI | `references/review-checklist.md` |

For bugs (hydration errors, stale data, broken builds), use the companion skill `frontend-nextjs-bug-analyse` instead.

## The workflow

### 1. Adopt before you build

In an app that already exists, look before you write.

- Read `package.json`: the `next` and `react` versions, the styling system (Tailwind v3 or v4, CSS Modules, styled-components, vanilla-extract), the component library (`components.json` means shadcn/ui), the icon library and any animation library.
- On Next.js 16.3 and later, the version-matched documentation ships inside the package at `node_modules/next/dist/docs/`, and `next dev` writes an `AGENTS.md`. Read those for any API you are unsure of. They beat memory, blog posts and this skill.
- Find the tokens: `globals.css` (`@theme` in Tailwind v4, `:root` CSS variables), `tailwind.config.*` (v3), or a `theme.ts`. If a system exists it is the source of truth. Extend it in its own names. Never add a second palette beside it.
- Check whether the App Router (`app/`) or the Pages Router (`pages/`) is in use. This skill assumes the App Router; translate for the Pages Router.
- If the user names a brand, a visual direction or an existing design (Figma, a DESIGN.md, a screenshot), follow it exactly. Their words beat every default here.

### 2. Plan the design in a few lines

Before writing code for anything new, write a compact plan (see `references/design-direction.md`):

- **Subject, audience, primary job.** If the brief doesn't say, propose them in one line each.
- **Palette:** 4 to 6 named colors with roles, as CSS variables, with a light and a dark value each.
- **Type:** one or two families with clear roles, a type scale, and the measure (line length) for body text.
- **Layout:** one sentence plus an ASCII sketch of the main view at phone and desktop width. What the user sees first and touches first.
- **The one memorable thing:** the single place this design spends its boldness.

Review the plan against the brief. If a part of it is what you would produce for any similar site, change it and say why.

### 3. Build on the system

- Every repeated value is a token. Components read tokens; pages compose components.
- Use the platform: real `<a>`/`<Link>` for navigation, `<button>` for actions, `<form>` for forms, `<dialog>` or an accessible primitive (Radix, Base UI, React Aria) for overlays. Configure them; do not rebuild them from `<div>`s.
- Server Components by default. Push `"use client"` down to the smallest interactive leaf.
- Every data view handles four states: loading, error, empty, content. In the App Router, `loading.tsx`, `error.tsx`, `not-found.tsx` and `<Suspense>` are how you ship them.
- State that someone might share, bookmark or go Back to lives in the URL.
- Motion passes the frequency gate in `references/interaction-and-motion.md` before a line of animation code is written.

### 4. Critique, then ship

Open the page in a real browser when your environment allows it and check it against `references/review-checklist.md`. Walk the primary task end to end with the mouse and again with only the keyboard, including one failure and its recovery. Try a phone width (about 375 px) and a wide desktop, a long title, a missing image, no results, dark mode, 200% zoom and a throttled network. Report what you checked and what you could not run.

## Non-negotiables

These hold on every page unless the user explicitly asks otherwise.

**Structure and semantics**
- Navigation uses `<Link>` or `<a href>`, so open-in-new-tab, middle-click and prefetch work. Actions use `<button type="button">`. Never a clickable `<div>`.
- One `<h1>` per page, headings in order, landmarks (`header`, `nav`, `main`, `footer`), and a "Skip to content" link on sites with long navigation.
- Every page sets a specific `<title>` and description through the Metadata API.
- Native HTML before ARIA. ARIA only fills gaps native elements cannot.

**System**
- No raw hex colors, arbitrary pixel sizes or one-off spacing in components. Use tokens (`bg-background`, `text-muted-foreground`, `var(--space-4)`), so dark mode and theming work by default.
- Spacing on a 4 px grid with distinct steps: gap inside a control < gap between related items < gap between sections.
- Radii are nested: a child's radius is no larger than its parent's.
- One icon family. Never emoji as icons.

**Interaction**
- Every focusable element shows a visible `:focus-visible` ring that nothing (sticky header, overlay) covers.
- Hit targets are at least 24 × 24 CSS px, and 44 × 44 on touch layouts. Grow the hit area, not the visual.
- Every element that looks interactive is interactive, and everything interactive works with the keyboard.
- Never disable zoom. Inputs are at least 16 px on mobile so iOS Safari does not zoom on focus.
- Never block paste. Never pre-disable a submit button; validate on submit and focus the first error.

**Motion**
- Animate `transform` and `opacity`. Never `transition: all`.
- Frequent actions (typing, keyboard shortcuts, menu toggles used all day) get no animation or almost none.
- Never animate from `scale(0)`; start from about `0.95` with `opacity: 0`. Use `ease-out` for entering UI, never `ease-in`.
- Honor `prefers-reduced-motion` in the same change that adds the animation.

**Loading and stability**
- Nothing jumps. Images and embeds reserve space (`width`/`height`, `fill` + `sizes`, or `aspect-ratio`). Skeletons match the final layout. Fonts load through `next/font`.
- The main content of a page is server-rendered HTML. Client-only rendering is for widgets that truly need the browser.
- Loading indicators have a short delay before showing and keep the button's label ("Saving…").

**Content**
- Buttons say what they do ("Save changes", not "Submit"), and the result uses the same verb ("Saved").
- Errors say what happened and how to fix it, next to the field. Empty states invite the next action.
- Dates, numbers and currency use `Intl` with an explicit locale (and time zone where it matters).
- Never invent data, metrics, testimonials or logos. Use obvious placeholders like `[price]` when real content is missing.

**Accessibility**
- Text and essential icons meet WCAG contrast (4.5:1 for body text, 3:1 for large text and UI parts) in light and dark mode. Color is never the only signal.
- Icon-only buttons have an `aria-label`. Dialogs have a title, trap focus and return it on close.
- Status changes (toasts, inline validation, "3 results") are announced with a polite live region.

## Taste: avoid the generic look

Generated pages cluster around the same defaults. Each is legitimate for some brief, but none should appear just because it is the default. Watch for:

- a purple or indigo gradient hero with a big number, a small label and "Get started →";
- every section chopped into identical rounded cards with the same soft grey shadow;
- a tracked-out ALL-CAPS eyebrow above every heading, and one word of each headline in a gradient or italic;
- `01 / 02 / 03` markers on content that is not a sequence;
- fade-and-slide-up on every section, hover lift on every card;
- one arbitrary font everywhere (often Inter) with no real type scale;
- 24 px padding on everything, so spacing means nothing;
- a 1 px grey border around every container, `rounded-2xl` on everything regardless of size;
- copy like "Elevate", "Seamless", "Unleash", fake round metrics, "John Doe", lorem ipsum.

`references/review-checklist.md` lists 24 named tells with what to do instead, plus grep checks.

**Spend boldness in one place.** Let one element be memorable: a confident type treatment, a signature color moment, one orchestrated reveal, a live demo of the product. Keep the rest quiet and disciplined. Before you finish, remove one accessory.

## Output

When building: write the code, then a few lines at most covering the design plan you followed, the tokens or components you added, and what to check in a browser (keyboard path, dark mode, phone width, throttled load). The code is the deliverable; do not pad it into a report.

When reviewing: group findings by file in `file:line - problem → fix` form, most severe first, and name the tell when one applies. Skip explanations unless the fix is not obvious.

## Where this came from

This skill merges and reconciles ten skills and guides published by Vercel, Anthropic, the Next.js team, shadcn, Emil Kowalski, Addy Osmani, Google Chrome and Google Labs, with WCAG 2.2 and the WAI-ARIA Authoring Practices as the accessibility foundation. Where the sources disagreed (for example, Title Case versus sentence case buttons, or APCA versus WCAG 2 contrast), the more widely applicable rule won and the other is noted. See `SOURCES.md` for the ranked list, links, licenses and what came from each.
