# INP: Interaction to Next Paint

INP looks at the clicks, taps and key presses in a visit and reports one of the slowest: the time from the input until the next frame is painted. It replaced First Input Delay in March 2024. Scrolling and hovering are not counted.

## Contents

1. Find the slow interaction
2. The three phases
3. Fixes by phase
4. Framework patterns
5. Verify

## 1. Find the slow interaction

- Field first: the `web-vitals` attribution build reports the interaction target, its type and the phase timings. Aggregate by target to find the worst offenders.
- In a trace: record while performing the interaction (DevTools Performance panel, or Chrome DevTools MCP with a trace that doesn't reload), then look at the Interactions track and the INP insight the trace lists.
- Reproduce on a throttled CPU (4x or 6x). Most INP problems hide on fast laptops.
- Common culprits: opening menus and dialogs, typing in search or filter inputs, "add to cart", tab switches, accordion toggles, and the first interaction while the page is still hydrating.

## 2. The three phases

| Phase | What it is | Usual cause |
| --- | --- | --- |
| Input delay | Input arrives → its handler starts | Main thread busy with other work: hydration, third-party scripts, timers |
| Processing time | Handlers run | Too much synchronous work in the handler or in the state update it triggers |
| Presentation delay | Handlers done → frame painted | Large style recalculation, layout or paint; huge DOM; work scheduled right after |

Fix the largest phase first.

## 3. Fixes by phase

**Input delay**
- Cut startup work: less JavaScript, smaller hydration (islands, server components, partial hydration).
- Split long tasks (over 50 ms) into smaller ones and yield between them.
- Load third-party tags later, or move them off the main thread where possible.
- Don't run polling timers or heavy analytics on every route change.

**Processing time**
- Show feedback first, then do the work: update the pressed state, yield, then compute.

```js
async function yieldToMain() {
  if (globalThis.scheduler?.yield) return scheduler.yield();
  return new Promise((resolve) => setTimeout(resolve, 0));
}

button.addEventListener('click', async () => {
  button.setAttribute('aria-busy', 'true');   // cheap visual feedback
  await yieldToMain();                         // let that frame paint
  const result = expensiveCalculation();
  render(result);
  requestIdleCallback?.(() => track('click')); // non-urgent work last
});
```

- Process big arrays in chunks, yielding between chunks; choose chunk size from the trace, not a fixed number.
- Debounce input handlers that filter or search; move heavy computation to a Web Worker.
- Avoid layout thrashing: read all measurements first, then write all style changes.

**Presentation delay**
- Keep the DOM small (a few thousand nodes, not tens of thousands); virtualise long lists; use `content-visibility: auto` for long off-screen sections.
- Animate `transform` and `opacity`, not `top`, `height` or `width`.
- Avoid changing a class on `<body>` or `<html>` that restyles the whole page on every keystroke.
- Don't render a large tree in the same frame as the response; render the visible part first.

## 4. Framework patterns

- **React**: mark non-urgent updates with `startTransition` or `useDeferredValue` so typing stays responsive; memoise expensive children only when profiling shows re-renders; keep state close to where it is used so a keystroke doesn't re-render the page.
- **Hydration**: interactions during hydration queue behind it. Reduce client components, use server rendering for static parts, and lazy-load below-the-fold widgets.
- **Vue**: avoid deep watchers on large objects; use `shallowRef` for big data; `v-memo` for long lists.
- **State libraries**: subscribe components to the slice they need, not the whole store.

## 5. Verify

Re-run the same interaction under the same CPU throttling and compare the phase timings, not just the total. Field INP needs new visits to move; watch RUM p75 by target over the following weeks.
