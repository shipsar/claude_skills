# Performance review checklist

Use on a pull request or a release. Mark each item pass, fail with evidence, or not applicable.

## Loading (LCP, TTFB)

- [ ] The likely LCP element is in the server HTML, not inserted by JavaScript.
- [ ] The LCP image is not lazy-loaded and has `fetchpriority="high"`; other images don't.
- [ ] No new render-blocking script or large stylesheet in `<head>`.
- [ ] New pages that can be cached are cached at the CDN; no new redirect hops.
- [ ] New server work on the critical path (queries, upstream calls) is measured or cached.

## Responsiveness (INP)

- [ ] New event handlers don't do heavy synchronous work; feedback paints before the work.
- [ ] Input-driven filtering or search is debounced or deferred.
- [ ] No new long tasks during startup or hydration (check a throttled trace).
- [ ] Large lists are virtualised or paginated.

## Stability (CLS)

- [ ] Every new image, video, iframe and ad slot reserves its space.
- [ ] Banners and notices overlay or reserve space; nothing pushes content down after load.
- [ ] Skeletons match the final size; fonts have matched fallbacks or `optional`.
- [ ] Animations use `transform` and `opacity`.

## Weight

- [ ] Route JavaScript stays within budget; new dependencies are justified and imported narrowly.
- [ ] Heavy, non-critical components are lazy-loaded.
- [ ] Images are responsive, modern-format and right-sized; fonts are WOFF2 and subset.
- [ ] New third-party tags load after the page is usable and have an owner.

## Evidence

- [ ] Before and after numbers on a production build, with device, network and CPU conditions.
- [ ] Lighthouse CI or bundle-size checks pass, or the budget change is explained.
- [ ] No claim of a field improvement until RUM or CrUX shows it.
