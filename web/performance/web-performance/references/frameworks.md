# Framework notes

Where the general fixes live in common frameworks. Check the version in use and its current docs; these APIs move.

## Next.js (App Router)

- LCP image: `next/image` with `priority` (or `preload` in newer versions) on the hero only; set `sizes` for responsive layouts.
- Fonts: `next/font` self-hosts, subsets and adjusts fallback metrics, which also prevents font CLS.
- Keep components on the server by default; add `'use client'` only at the leaves that need interactivity.
- Stream slow data behind `<Suspense>` so the shell and LCP content don't wait.
- Lazy-load heavy client components with `next/dynamic`.
- Third parties: `next/script` with `strategy="lazyOnload"` or `afterInteractive`; `@next/third-parties` for common embeds.
- Check static versus dynamic rendering in the build output; an accidental `cookies()` or uncached fetch can make a page dynamic and slow its TTFB.
- Measure a production build (`next build && next start`), never `next dev`.
- More: `web/nextjs/ui-ux/nextjs-ui-ux` and `web/nextjs/debugging/frontend-nextjs-bug-analyse`.

## React (Vite, Create React App or custom)

- Route-level `React.lazy` with `Suspense`.
- Server-render or pre-render above-the-fold content when LCP is client-rendered.
- `startTransition` and `useDeferredValue` for responsive input.
- Profile re-renders with React DevTools Profiler before adding `memo`.

## Vue and Nuxt

- Nuxt Image (`<NuxtImg preload>`) for the hero; `@nuxt/fonts` for font loading.
- `defineAsyncComponent` or Nuxt's lazy components (`<LazyX>`) for heavy widgets.
- Nuxt route rules for caching and pre-rendering per route.
- `shallowRef` for large data; avoid deep watchers.

## Astro

- Ships no JavaScript by default; keep islands small and use `client:visible` or `client:idle` instead of `client:load` where possible.
- `<Image>` and `<Picture>` from `astro:assets` set dimensions and formats.

## SvelteKit

- Pre-render static routes; use `+page.server` loads so data arrives with the HTML.
- `enhanced:img` for responsive, modern-format images.

## WordPress and other CMSs

- Page caching plugin or CDN HTML cache; image CDN or a plugin that serves WebP or AVIF with dimensions.
- Audit plugins: each can add scripts and styles to every page.
- Disable unused blocks' assets and emoji scripts; defer non-critical scripts.

## Single-page apps in general

- The first load is the expensive one: split the bundle, render a meaningful shell from the server or at build time.
- Soft navigations (client-side route changes) are not yet part of Core Web Vitals in all tools, but users feel them; measure them with RUM.
