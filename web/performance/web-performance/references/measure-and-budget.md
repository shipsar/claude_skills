# Measure, record and guard

How to get numbers you can trust, write them down so a later run can compare, and stop regressions.

## Contents

1. Kinds of evidence
2. Choosing a tool
3. Reading CrUX
4. Lab conditions that repeat
5. Real-user monitoring with web-vitals
6. Recording evidence
7. Budgets
8. Regression gates in CI

## 1. Kinds of evidence

| Evidence | What it is | Use it to |
| --- | --- | --- |
| CrUX | Real Chrome users, rolling 28 days, per URL or origin, per device type | Decide whether users have a problem and which metric |
| Your own RUM | Your users' sessions, reported by your code | Split by route, device, country, release; get attribution |
| Performance trace | One browser session under conditions you set | Find the cause: subparts, long tasks, network order |
| Lighthouse | A scripted, throttled page load | Reproduce load problems, catch regressions in CI |
| Reading the code | What might go wrong | Form hypotheses when nothing runs |

A `PerformanceObserver` snippet run in your own browser is one lab session, not field data.

## 2. Choosing a tool

Use the first that works; don't block the audit on setup.

1. **Chrome DevTools MCP**, if connected: navigate, record a reload trace with auto-stop, then analyse only the insights tied to the failing metric (for example `LCPBreakdown`, `LCPDiscovery`, `DocumentLatency`, `RenderBlocking`, `ThirdParties`, `CLSCulprits`; names vary by Chrome version, so use the ones the trace lists). Its trace summary can include CrUX for the page. Its `lighthouse_audit` tool covers accessibility, SEO and best practices, not performance, so use the trace for performance.
2. **Chrome DevTools by hand**: Performance panel, record with reload; the Insights sidebar names the same culprits.
3. **Lighthouse CLI**: `npx lighthouse <url> --output=json --output-path=./lh.json --only-categories=performance`. Keep the JSON for before and after.
4. **PageSpeed Insights** (web UI) for a public URL: Lighthouse plus CrUX in one view.
5. **WebPageTest** for filmstrips, multi-step journeys and real devices and locations.
6. **Static reading** of the code, labelled as hypotheses.

## 3. Reading CrUX

- Prefer page-level data. If only origin data exists, say "origin" every time you quote it.
- Quote the p75 and, when shown, the share of good visits.
- Keep phone and desktop apart.
- Missing CrUX means "not enough traffic or not public", never "passing". Staging, localhost, new and private pages have none.
- It lags. A fix deployed today shows up over the next four weeks.
- For automation use the CrUX API or CrUX History API (free, needs a Google Cloud API key). Don't make a key a prerequisite for an ordinary audit.

## 4. Lab conditions that repeat

- Default to mobile: a mid-range phone profile, about 4x CPU slowdown and a slow 4G-like network. Add desktop if the audience is desktop.
- Set viewport, network and CPU before recording; confirm they applied; reset afterwards.
- Cold load for first-visit questions; warm cache for repeat-visit questions. Say which.
- Run at least three times and use the median. Lab numbers move 10 to 20 percent between runs.
- Test signed-in and signed-out separately when the pages differ. Don't reload a page with unsaved user input to get a trace.

## 5. Real-user monitoring with web-vitals

Use Google's `web-vitals` library rather than hand-rolled observers; the metrics have lifecycle rules (back/forward cache restores, hidden tabs, the INP interaction choice) that are easy to get wrong.

```js
import { onLCP, onINP, onCLS, onTTFB } from 'web-vitals/attribution';

function send(metric) {
  const body = JSON.stringify({
    name: metric.name,
    value: metric.value,
    rating: metric.rating,            // 'good' | 'needs-improvement' | 'poor'
    id: metric.id,
    navigationType: metric.navigationType,
    attribution: metric.attribution,  // e.g. the LCP element, the slow interaction target
    page: location.pathname,
  });
  navigator.sendBeacon?.('/vitals', body) || fetch('/vitals', { body, method: 'POST', keepalive: true });
}

onLCP(send); onINP(send); onCLS(send); onTTFB(send);
```

The attribution build costs about 1.5 KB more and tells you which element, resource or interaction caused the value. Aggregate at p75 per route and device. Strip query strings and personal data from what you send.

## 6. Recording evidence

Keep one line per measurement so the next person can compare:

```
page | device/network/CPU | source (field-url, field-origin, lab-trace, lighthouse) | LCP | INP or TBT | CLS | TTFB | date | commit
```

Store large traces and Lighthouse JSON as files and summarise only what matters.

## 7. Budgets

Start from the project's own budget if it has one. Otherwise these are reasonable first guardrails for a content or commerce page on mobile; tune them to your users' devices and networks.

| Budget | Starting point |
| --- | --- |
| LCP (lab, mobile profile) | ≤ 2.5 s |
| Total Blocking Time (lab) | ≤ 200 ms |
| CLS (lab) | ≤ 0.1 |
| JavaScript, compressed, per route | ≤ 300 KB |
| CSS, compressed | ≤ 100 KB |
| Above-the-fold images | ≤ 500 KB |
| Web fonts | ≤ 100 KB, two families at most |
| Third-party bytes | ≤ 200 KB |

Prefer timing budgets for what users feel and size budgets for what developers control.

## 8. Regression gates in CI

- **Lighthouse CI** (`@lhci/cli`) against a preview or production build, three runs per URL, assertions on metrics and resource sizes. Use `warn` while tuning, then `error`.
- **Bundle size** checks (`size-limit`, or the framework's build output) fail the pull request when a route's JavaScript grows past its budget.
- Run against a production build, never the dev server, which is unminified and slower.
- Comment the before and after on the pull request so reviewers see the cost of a change.

Example `lighthouserc.json`:

```json
{
  "ci": {
    "collect": { "url": ["http://localhost:3000/"], "numberOfRuns": 3, "startServerCommand": "npm run start" },
    "assert": {
      "assertions": {
        "largest-contentful-paint": ["error", { "maxNumericValue": 2500 }],
        "total-blocking-time": ["warn", { "maxNumericValue": 200 }],
        "cumulative-layout-shift": ["error", { "maxNumericValue": 0.1 }],
        "resource-summary:script:size": ["warn", { "maxNumericValue": 300000 }]
      }
    }
  }
}
```
