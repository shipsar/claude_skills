# Sources and credits

`web-performance` merges ideas from the performance skills and guides below, ranked by how much they shaped it. All text is written fresh; no source file was copied. Thresholds and API names are facts from Google's documentation.

Snapshots were read on 15 December 2026 at the commits listed.

| # | Skill or guide | Publisher | Link | License | Commit |
| --- | --- | --- | --- | --- | --- |
| 1 | web-quality-skills: `performance` and `core-web-vitals` (with the measurement and INP references) | Addy Osmani | [github.com/addyosmani/web-quality-skills](https://github.com/addyosmani/web-quality-skills) | MIT | afa8da9 |
| 2 | debug-optimize-lcp | Google Chrome DevTools | [github.com/ChromeDevTools/chrome-devtools-mcp](https://github.com/ChromeDevTools/chrome-devtools-mcp/tree/main/skills) | BSD-3-Clause | 111def7 |
| 3 | web-performance-audit | Warp | [github.com/warpdotdev/oz-skills](https://github.com/warpdotdev/oz-skills) | MIT | 6c08c49 |
| 4 | web-vitals library and README | Google Chrome | [github.com/GoogleChrome/web-vitals](https://github.com/GoogleChrome/web-vitals) | Apache-2.0 | 94b3b4b |
| 5 | Core Web Vitals articles: LCP, INP, CLS, optimize LCP, optimize INP, optimize CLS, bfcache | web.dev | [web.dev/articles/vitals](https://web.dev/articles/vitals) | CC BY 4.0 (text), Apache-2.0 (code samples) | n/a |
| 6 | Lighthouse CI | Google Chrome | [github.com/GoogleChrome/lighthouse-ci](https://github.com/GoogleChrome/lighthouse-ci) | Apache-2.0 | n/a |

Also consulted for choosing what to cover: the skills.sh and tessl registries' listings of web performance and Core Web Vitals skills (tech-leads-club, secondsky, oimiragieo), read for scope only.

## What came from each

1. **Addy Osmani, web-quality-skills:** evidence first (field decides, lab explains, label code-only findings as hypotheses), keeping field and lab numbers apart, the starting budget table, the Chrome DevTools MCP route and its note that `lighthouse_audit` excludes performance, CrUX reading rules (origin versus page scope, missing data is not passing), the three INP phases and yielding with `scheduler.yield`, and Speculation Rules caveats.
2. **Chrome DevTools, debug-optimize-lcp:** the four LCP subparts with their healthy shares, starting with the delay subparts, the LCP-element snippet idea, and the warning that compressing an image can just move time into render delay.
3. **Warp, web-performance-audit:** the copyable progress checklist, "quantify impact and skip non-issues", and saying plainly when a page is already fast.
4. **web-vitals:** using the library instead of hand-rolled observers, the attribution build and its size, and the reporting pattern with `sendBeacon`.
5. **web.dev:** thresholds, the 75th percentile rule, the 500 ms input exclusion and session windows for CLS, bfcache eligibility, and font fallback metric overrides.
6. **Lighthouse CI:** the assertion format used in the CI example.

## Where the sources disagreed

- **Preloading the LCP image.** Some guides preload it by default; Chrome DevTools and Addy Osmani's newer guidance preload only when the trace shows late discovery. This skill follows the second.
- **Inlining critical CSS.** Older checklists say always inline; this skill inlines only when the critical CSS is small and the trace shows CSS blocking render.
