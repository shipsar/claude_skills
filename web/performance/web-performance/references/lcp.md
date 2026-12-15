# LCP: Largest Contentful Paint

LCP is when the largest image, video poster or text block in the viewport finishes rendering. On most mobile pages it is an image.

## Contents

1. Find the LCP element
2. The four subparts
3. Fixes by subpart
4. Mistakes that look like fixes

## 1. Find the LCP element

- In a trace, the LCP marker and the `LCPBreakdown` insight name the element.
- In your own browser console, for this session only:

```js
new PerformanceObserver((list) => {
  const last = list.getEntries().at(-1);
  console.log('LCP', Math.round(last.startTime), last.element, last.url || '(text)');
}).observe({ type: 'largest-contentful-paint', buffered: true });
```

- In the field, the `web-vitals` attribution build reports the element selector and resource URL.

An empty `url` means a text element: the cost is in fonts, CSS or rendering, not an image download. The LCP element can differ between mobile and desktop, so check both.

## 2. The four subparts

Every LCP time splits into four back-to-back parts:

| Subpart | From → to | Healthy share |
| --- | --- | --- |
| Time to first byte | Navigation start → first byte of HTML | about 40% |
| Resource load delay | First byte → the browser starts fetching the LCP resource | under 10% |
| Resource load duration | Start → end of the LCP resource download | about 40% |
| Element render delay | Resource done → element painted | under 10% |

The two "delay" parts should be close to zero. If either is large, start there. Text LCP has no load delay or duration; it is TTFB plus render delay.

## 3. Fixes by subpart

**Time to first byte too high**
- Cache HTML at a CDN or edge where the page allows it; use `stale-while-revalidate` for pages that can be briefly stale.
- Remove redirect chains (http to https to www to trailing slash). Each hop is a full round trip.
- Find slow server work: database queries, uncached API calls, blocking session lookups. See `backend/server/backend-server-ops` and the database skills.
- Stream HTML so the `<head>` and above-the-fold markup leave before slow data is ready.
- Consider 103 Early Hints for critical preconnects or preloads when the server is slow to produce HTML; measure, because wrong hints waste bandwidth.

**Resource load delay too high** (the most common problem)
- Put the LCP image in the initial HTML as a normal `<img src>`, not a CSS background, `data-src`, or JavaScript-inserted element.
- Never lazy-load it: no `loading="lazy"` on above-the-fold images, and don't wrap the hero in a lazy-loading component.
- Add `fetchpriority="high"` to the LCP `<img>`.
- Add `<link rel="preload" as="image" fetchpriority="high">` only when the image can't be in the HTML (CSS background, responsive art direction) and the trace shows it was found late. For responsive images, preload with `imagesrcset` and `imagesizes`.
- Serve it from the same origin as the page, or `preconnect` to the image CDN early.

**Resource load duration too high**
- Right-size it with `srcset` and `sizes`; a 2400 px image in a 400 px slot is the usual waste.
- Use AVIF or WebP with a fallback; compress to a sensible quality (around 60 to 80 for photos).
- Serve from a CDN with long cache lifetimes on fingerprinted URLs.
- Reduce competition: fewer high-priority requests in the same window, no eager loading of off-screen images.

**Element render delay too high**
- Remove render-blocking CSS and scripts in `<head>`: inline the small critical CSS, `defer` scripts, load the rest after first paint.
- Render the LCP content on the server or at build time; don't wait for client JavaScript and a data fetch to show it.
- Break up long tasks that run before first paint (hydration of large trees, analytics, A/B testing that hides the page).
- Remove anti-flicker snippets that hide the page until an experiment script loads, or cap them tightly.
- For text LCP, make the web font not block text (`font-display: swap` or `optional`), and preload only the one font file the LCP text uses.

**Back and forward navigation**
- Keep pages eligible for the back/forward cache: no `unload` handlers, no `Cache-Control: no-store` on HTML that doesn't need it, close open connections on `pagehide`. Check in DevTools, Application, Back/forward cache.

**Next navigation**
- For predictable journeys, the Speculation Rules API can prerender a likely next page. Start with `"eagerness": "moderate"` or `"conservative"`, exclude logout, cart and anything with side effects, and gate analytics on `document.prerendering`. Chromium only; other browsers ignore it.

## 4. Mistakes that look like fixes

- Compressing the hero image when the trace shows a 1.5 s resource load delay. The saved time moves to the delay.
- Preloading several images "just in case". Preloads compete with each other and with the LCP image.
- Adding `loading="lazy"` to every image with a lint rule, including the hero.
- Measuring LCP on a warm desktop cache and calling it fixed for mobile users.
- Swapping a hero image for a carousel whose first slide is injected by JavaScript.
