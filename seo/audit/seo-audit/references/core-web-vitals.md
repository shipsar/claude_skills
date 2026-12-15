# Core Web Vitals and mobile

Page experience is a real but modest ranking signal: it matters most when competing pages are similar in relevance. It matters a lot for conversions either way. Fix what real users feel.

## Contents
- [The three metrics](#the-three-metrics)
- [Field data vs lab data](#field-data-vs-lab-data)
- [LCP: loading](#lcp-loading)
- [INP: responsiveness](#inp-responsiveness)
- [CLS: visual stability](#cls-visual-stability)
- [Server and network](#server-and-network)
- [Mobile](#mobile)
- [Intrusive interstitials](#intrusive-interstitials)

## The three metrics

Assessed at the **75th percentile** of real page loads, separately for mobile and desktop.

| Metric | Good | Needs improvement | Poor | Measures |
| --- | --- | --- | --- | --- |
| LCP, Largest Contentful Paint | ≤ 2.5 s | ≤ 4.0 s | > 4.0 s | When the main content appears |
| INP, Interaction to Next Paint | ≤ 200 ms | ≤ 500 ms | > 500 ms | How fast the page reacts to taps, clicks and keys, across the whole visit |
| CLS, Cumulative Layout Shift | ≤ 0.1 | ≤ 0.25 | > 0.25 | How much content jumps around unexpectedly |

INP replaced First Input Delay in March 2024. Supporting metrics that help diagnose: TTFB (aim under 0.8 s), FCP, Total Blocking Time (lab only).

Be wary of claims about new or "tightened" Core Web Vitals in SEO blogs. Check web.dev and the Chrome UX Report release notes before repeating one.

## Field data vs lab data

- **Field data** (real users): Chrome UX Report (CrUX), PageSpeed Insights' top section, Search Console's Core Web Vitals report, your own RUM (for example the `web-vitals` library sending to analytics). This is what search uses.
- **Lab data** (one simulated load): Lighthouse, PageSpeed Insights' lower section, WebPageTest, DevTools Performance panel. Use it to find causes and test fixes. Lab has no real interactions, so it can't measure INP; Total Blocking Time is its rough proxy.
- Low-traffic pages may have no field data; CrUX then falls back to origin-level data or nothing. Say so instead of presenting lab numbers as the verdict.
- Single-page apps: classic field data counts only full page loads. Route changes inside the app ("soft navigations") are being measured experimentally; don't assume they count yet.

Run Lighthouse locally when PageSpeed Insights isn't available:

```bash
npx -y lighthouse https://example.com --chrome-flags="--headless=new" --only-categories=performance,seo --output=json --output-path=./lh.json
```

Label results as lab data.

## LCP: loading

Break LCP into four parts to see where the time goes:

1. **TTFB** - server response.
2. **Resource load delay** - time between TTFB and the browser starting to fetch the LCP image or font.
3. **Resource load duration** - downloading it.
4. **Element render delay** - time between the resource arriving and it being painted.

Fixes by part:
- TTFB: cache HTML at the edge or statically generate; avoid slow server data fetches on the critical path; fewer redirects.
- Load delay: the LCP image must be discoverable in the HTML (an `<img>` with `src`/`srcset`, not a CSS background or a JS-inserted element). Add `fetchpriority="high"`; never `loading="lazy"` on it; preload it if it is discovered late.
- Load duration: right-size with `srcset`/`sizes`, modern formats (AVIF, WebP), compression, a CDN.
- Render delay: remove render-blocking CSS and synchronous scripts in the head; inline critical CSS; use `font-display: swap` or `optional` and preload the main font; avoid hiding content until JavaScript runs (A/B testing scripts and client-rendered heroes are common culprits).

## INP: responsiveness

- Break up long tasks (over 50 ms) on the main thread; yield to the browser between chunks (`scheduler.yield()` where supported, or `setTimeout`).
- Give immediate visual feedback, then do the heavy work.
- Reduce JavaScript: code-split, remove unused libraries, defer third-party scripts (tag managers, chat widgets, A/B testing, ads) or load them after interaction.
- Keep the DOM small and avoid layout thrashing (reading layout then writing styles in a loop).
- In React: avoid re-rendering large trees on each keystroke; use transitions for non-urgent updates; virtualize long lists.
- Debounce expensive input handlers.

## CLS: visual stability

- Every image, video, iframe and ad slot has `width` and `height` attributes or an `aspect-ratio`, so space is reserved.
- Reserve space for banners, cookie notices, embeds and late-loading components; or overlay them instead of pushing content.
- Load fonts so the fallback has similar metrics (`size-adjust`, framework font loaders), or use `font-display: optional`.
- Animate with `transform`, not `top`/`height`.
- Don't insert content above existing content after load, except in response to a user action.
- Keep pages eligible for the back/forward cache (no `unload` handlers, no `Cache-Control: no-store` on public pages) so returns are instant.

## Server and network

- HTTP/2 or HTTP/3, Brotli or gzip compression, a CDN close to users.
- Long-lived caching for fingerprinted static assets; short or revalidated caching for HTML.
- `preconnect` to the one or two third-party origins needed early; don't preconnect to everything.
- Don't ship the same polyfills to modern browsers.

## Mobile

Google indexes the **mobile** version of pages (mobile-first indexing). Whatever the mobile page lacks, the index lacks.

- Same main content, headings, structured data, meta robots, canonical, hreflang and internal links on mobile as on desktop. Collapsed content is fine; missing content is not.
- Same images with the same `alt` text; images in supported formats; no lazy loading that waits for user interaction.
- `<meta name="viewport" content="width=device-width, initial-scale=1">`; no fixed-width layouts; no horizontal scrolling.
- Readable text (about 16 px base) and tap targets of at least about 48 × 48 CSS px with spacing.
- Separate mobile sites (`m.example.com`) need bidirectional `rel="alternate"`/`rel="canonical"` annotations and parity; a responsive site is simpler and preferred.
- Don't block mobile crawlers or serve them a lighter page.

## Intrusive interstitials

Full-screen pop-ups that hide the main content right after arrival from search hurt both users and rankings. Acceptable: cookie and legal notices, age gates, login walls for genuinely private content, and banners that take a reasonable part of the screen. Use a small banner for app install prompts instead of a full-screen one.
