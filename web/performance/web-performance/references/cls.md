# CLS: Cumulative Layout Shift

CLS adds up unexpected layout shifts in the worst five-second window of a visit. Shifts within 500 ms of a user's click, tap or key press don't count; shifts caused by scrolling or by content arriving later do.

## Contents

1. Find what moved and why
2. Causes and fixes
3. Things that don't cause CLS
4. Verify

## 1. Find what moved and why

- The element that moved is the victim. The cause is usually something above it that appeared, grew or changed size. Find the cause, not the victim.
- DevTools Performance panel: the Layout shifts track and the `CLSCulprits` insight name the shifted nodes and likely causes (late images, web fonts, injected iframes).
- Field: the `web-vitals` attribution build reports the largest shift target and when it happened (during load or later).
- Quick session check:

```js
new PerformanceObserver((list) => {
  for (const e of list.getEntries()) {
    if (!e.hadRecentInput) console.log('shift', e.value.toFixed(3), e.sources?.map((s) => s.node));
  }
}).observe({ type: 'layout-shift', buffered: true });
```

- Test the whole visit: scroll, wait, open things. Lighthouse only sees the load.

## 2. Causes and fixes

**Images and video without reserved space**
- Give every `<img>` and `<video>` `width` and `height` attributes (the browser computes the aspect ratio), or set `aspect-ratio` in CSS.
- For responsive images, keep `height: auto` with the attributes set.

**Embeds, iframes and ads**
- Reserve the slot with `min-height` sized to the most likely ad or embed size.
- Don't collapse an empty ad slot after it was shown; show a placeholder instead.
- Place late-loading embeds below the fold when possible.

**Content inserted above existing content**
- Cookie banners, promo bars and "app install" banners: overlay them (fixed or sticky positioning) or reserve their space from the first paint.
- Don't insert content above what the user is reading unless they asked for it.
- For "load more" and infinite lists, append below; keep a stable placeholder of the right height while loading.

**Web fonts**
- A fallback font with different metrics reflows text when the web font arrives. Use `size-adjust`, `ascent-override`, `descent-override` and `line-gap-override` on a local fallback to match metrics (frameworks like `next/font` do this automatically).
- `font-display: optional` avoids the swap entirely for non-critical fonts.
- Preload the one or two fonts used above the fold.

**Client-rendered content and skeletons**
- Skeletons must match the final size. A 40 px skeleton replaced by a 200 px card is a shift.
- Server-render above-the-fold content, or reserve its space.
- Avoid hydration mismatches that re-render a different layout on the client.

**Animations**
- Animate `transform` and `opacity`; changing `top`, `left`, `width`, `height` or `margin` moves other content.

**Back/forward cache**
- Pages restored from the back/forward cache don't re-run the load, so late inserts don't happen again. Keeping pages eligible helps CLS too.

## 3. Things that don't cause CLS

- Changes within 500 ms after a user input (opening an accordion they clicked).
- `transform` animations.
- Content that changes size inside a fixed-size container without moving anything else.
- View transitions; the browser animates a snapshot.

## 4. Verify

Re-run the trace and walk the same journey (load, scroll, wait for late content). Check every template on mobile, where narrower columns make reflow bigger. Confirm LCP didn't get worse if you changed font loading or image placement.
