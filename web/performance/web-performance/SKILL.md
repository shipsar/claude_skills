---
name: web-performance
description: Measure, diagnose and fix web performance for any website or web app (plain HTML, React, Next.js, Vue, Nuxt, Astro, SvelteKit and others). Covers separating field data (CrUX, RUM with the web-vitals library) from lab data (DevTools traces, Lighthouse), Core Web Vitals at the 75th percentile (LCP, INP, CLS) with LCP broken into its four subparts and INP into its three phases, TTFB and server and CDN caching, render-blocking CSS and JavaScript, bundle size and code splitting, images, fonts, third-party scripts, long tasks and yielding, layout shifts, bfcache and speculative prerendering, performance budgets and Lighthouse CI regression gates. Use when a site or page is slow, when asked to "speed up the site", "improve Core Web Vitals", "fix LCP, INP or CLS", raise a Lighthouse or PageSpeed score, set a performance budget, or review a pull request for performance regressions.
metadata:
  version: "1.0.0"
  sources: "Merged from performance skills and guides published by Addy Osmani (web-quality-skills), Google Chrome DevTools (debug-optimize-lcp), Warp (web-performance-audit), Google's web.dev and the web-vitals library. See SOURCES.md."
---

# Web performance

Make pages load fast, respond fast and stay still, and prove it with numbers. Measure first, find the one bottleneck that dominates, fix it at the cause, then measure again under the same conditions.

Related skills in this repo: `web/nextjs/ui-ux/nextjs-ui-ux` (performance as part of UI work in Next.js), `web/nextjs/debugging/frontend-nextjs-bug-analyse` (performance bugs in Next.js), `seo/audit/seo-audit` (Core Web Vitals as a search signal) and `react-native/ui-ux/react-native-ui-ux` (mobile app performance). This skill is the deep, framework-neutral one.

## Ground rules

1. **No number, no claim.** Without a runnable page, every finding is a hypothesis. Say so, and give the exact measurement that would confirm it.
2. **Field decides, lab explains.** Real-user data (CrUX, your own RUM) says whether users have a problem. A trace or Lighthouse run says why. Never compare one lab value with a field 75th percentile as if they were the same thing.
3. **Fix the biggest slice.** Break the failing metric into its parts (LCP subparts, INP phases, CLS sources) and work on the largest one. Shrinking an image does nothing if render delay is the real cost.
4. **Don't regress the other two.** A fix for LCP that adds layout shift, or a lazy-load that delays the LCP image, is not a fix.
5. **Report before and after** with the device, network and CPU conditions used. Field data takes weeks of new visits to move; say that rather than claiming a field win.

## Thresholds

Judged at the 75th percentile of page visits, mobile and desktop separately.

| Metric | Good | Needs improvement | Poor | What it measures |
| --- | --- | --- | --- | --- |
| LCP, Largest Contentful Paint | ≤ 2.5 s | ≤ 4.0 s | > 4.0 s | When the main content appears |
| INP, Interaction to Next Paint | ≤ 200 ms | ≤ 500 ms | > 500 ms | How quickly the page responds to taps, clicks and keys across the visit |
| CLS, Cumulative Layout Shift | ≤ 0.1 | ≤ 0.25 | > 0.25 | How much content moves unexpectedly |

Supporting diagnostics, not Core Web Vitals: TTFB (aim under 0.8 s), FCP, Total Blocking Time (lab only, a rough stand-in for INP).

## Workflow

Copy this checklist and tick it off as you go:

```
Performance pass:
- [ ] 1. Scope: which pages, which users (mobile or desktop), which state (logged in or out)
- [ ] 2. Field baseline: CrUX for the URL or origin, or RUM if the site has it
- [ ] 3. Lab baseline: trace or Lighthouse under stated conditions, three runs, use the median
- [ ] 4. Diagnose the worst metric by its parts
- [ ] 5. Fix at the cause, smallest change first
- [ ] 6. Re-measure under the same conditions; check the other two metrics didn't get worse
- [ ] 7. Guard: budget or Lighthouse CI so it can't silently come back
```

1. **Scope.** Pick the templates that carry the traffic (home, listing, product or article, checkout) rather than every URL. Note whether pages differ when signed in.
2. **Baseline.** Read [references/measure-and-budget.md](references/measure-and-budget.md) for which tool to use, how to read CrUX, fixed lab conditions and how to record evidence.
3. **Diagnose** with the reference for the failing metric:
   - LCP: [references/lcp.md](references/lcp.md). Find the LCP element, then which of the four subparts dominates.
   - INP: [references/inp.md](references/inp.md). Find the slow interaction, then which of input delay, processing or presentation dominates.
   - CLS: [references/cls.md](references/cls.md). Find what moved and what moved it.
   - Slow everything, heavy pages, poor TTFB: [references/delivery.md](references/delivery.md) for server, caching, JavaScript, CSS, images, fonts and third parties.
4. **Fix** using the framework-specific notes in [references/frameworks.md](references/frameworks.md) when the site uses Next.js, React, Vue, Nuxt, Astro, SvelteKit or a static generator.
5. **Verify and guard.** Same conditions, same pages. Add a budget and a CI check (see the measure reference).

## When there is only code

Read the code for the usual suspects and label each as "likely", with the trace that would confirm it:

- The likely LCP image is lazy-loaded, set as a CSS background, injected by JavaScript or missing `fetchpriority="high"`.
- Render-blocking scripts or large stylesheets in `<head>`; client-side rendering of above-the-fold content.
- Large dependencies imported whole, no route-level code splitting, barrel files pulling in unused code.
- Images and embeds without width and height or `aspect-ratio`; late banners or ads inserted above content.
- Expensive work in click, input or scroll handlers; state updates that re-render large trees.
- Third-party tags loaded synchronously or before the page is usable.
- Missing compression or long-lived caching for fingerprinted assets.

## Reporting

For each finding give: metric affected, evidence (field or lab, with numbers and conditions), cause at `file:line` or resource URL, the fix, and expected effect. Order by user impact. If a metric is already good, say so in one line and move on; a page with a 1.2 s LCP and zero CLS doesn't need LCP work.

End with the review list in [references/review-checklist.md](references/review-checklist.md) when reviewing a pull request.
