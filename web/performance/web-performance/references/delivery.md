# Delivery: server, caching, JavaScript, CSS, images, fonts, third parties

The causes behind slow pages in general, and the fixes, in roughly the order they pay off.

## Contents

1. Server and network
2. Caching
3. JavaScript
4. CSS
5. Images and video
6. Fonts
7. Third-party scripts
8. Resource hints

## 1. Server and network

- Compress text responses with Brotli (or gzip). Check the `content-encoding` header on HTML, JS, CSS, JSON and SVG.
- Serve over HTTP/2 or HTTP/3 from a CDN close to users.
- Remove redirect chains; link straight to the final URL.
- Keep HTML small: no inlined megabytes of JSON state; paginate.
- Measure TTFB per route. A slow route is usually one slow query or one uncached upstream call.

## 2. Caching

| Response | Cache-Control |
| --- | --- |
| Fingerprinted static assets (`app.3f9a1c.js`) | `public, max-age=31536000, immutable` |
| HTML that can be briefly stale | `public, max-age=0, s-maxage=60, stale-while-revalidate=600` (CDN caches, browser revalidates) |
| HTML that is personal | `private, no-cache` |
| Assets without a hash in the name | short `max-age` plus `ETag`, or add hashes |

- Never give long cache lifetimes to un-fingerprinted URLs; users get stuck on old files.
- Check that a CDN actually caches (look for a cache-status header such as `cf-cache-status` or `x-cache`).
- Avoid `Cache-Control: no-store` on HTML unless it must not be stored; it also blocks the back/forward cache.

## 3. JavaScript

- Know what you ship: run the bundler's analyser (`next build` output, `vite-bundle-visualizer`, `webpack-bundle-analyzer`, `source-map-explorer`).
- Split by route; lazy-load heavy components that aren't needed for first paint (editors, charts, maps, video players).
- Import narrowly: `import debounce from 'lodash/debounce'`, not the whole library; avoid barrel files that defeat tree shaking.
- Replace heavy libraries with lighter ones or platform features (Intl for dates and numbers, native `<dialog>`, CSS for animation).
- Load scripts with `defer` or `type="module"`; use `async` only for independent scripts.
- Don't ship polyfills modern browsers don't need; target your real browser support.
- Hydrate less: server components, islands, or static HTML for parts that never change.

## 4. CSS

- Keep CSS that blocks first render small. Inline critical CSS only when it is small (a few KB) and the rest is deferred.
- Remove unused CSS from frameworks and old components.
- Avoid `@import` chains inside CSS; they load one after another.
- Prefer one compiled stylesheet per route over many small blocking ones.

## 5. Images and video

- Responsive images: `srcset` with widths and an accurate `sizes`.
- Modern formats: AVIF or WebP with a fallback through `<picture>` or an image CDN that negotiates format.
- Lazy-load below-the-fold images with `loading="lazy"`; never the LCP image.
- Always set `width` and `height` (or `aspect-ratio`) to prevent layout shift.
- Use `decoding="async"` on non-critical images.
- Replace animated GIFs with muted, looping `<video>`.
- Video: `preload="none"` or `metadata` unless it is the main content; give it a poster image.
- For embeds (YouTube, maps, chat widgets), show a lightweight facade and load the real thing on interaction.

## 6. Fonts

- WOFF2 only; subset to the characters and languages used.
- Variable fonts instead of many weight files.
- `font-display: swap` for body text, `optional` where a fallback is acceptable.
- Preload only the fonts used above the fold, with `crossorigin`.
- Self-host when possible to avoid an extra connection; if using a font service, `preconnect` to it.
- Match fallback metrics to avoid layout shift (see the CLS reference).

## 7. Third-party scripts

- List every tag with its size, main-thread time and owner. Remove what no one uses.
- Load analytics and tag managers after the page is usable; consider server-side tagging.
- Load chat, reviews and social widgets on interaction or when scrolled into view.
- Watch for A/B testing and consent tools that block rendering or hide the page.
- Use `preconnect` only for third parties needed early, and no more than a few origins.
- Set a third-party budget and re-check it when marketing adds tags.

## 8. Resource hints

| Hint | Use it for | Watch out |
| --- | --- | --- |
| `preconnect` | An origin you will fetch from in the first seconds | Each open connection costs; limit to two or three |
| `dns-prefetch` | Origins used later | Cheap, low effect |
| `preload` | A critical resource found late (LCP image in CSS, critical font) | Every preload competes; unused preloads warn in the console |
| `fetchpriority="high"` | The LCP image | One or two per page, not every image |
| `fetchpriority="low"` | Off-screen carousel slides, non-critical scripts | |
| `modulepreload` | Critical ES module dependencies | Don't preload the whole graph |
| Speculation Rules | Prerendering a likely next page | Costs bandwidth and server load; exclude side-effect URLs |
