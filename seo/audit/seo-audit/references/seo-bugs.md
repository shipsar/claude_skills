# Common SEO bugs

Each entry: **symptom** (what people notice), **detect** (how to confirm), **cause** (where it usually comes from), **fix**. Most are template, config or deployment bugs, so one confirmed case usually means many affected URLs.

## Contents

1. Staging `noindex` or robots.txt shipped to production
2. Rendering resources blocked in robots.txt
3. Bot protection or WAF blocks crawlers
4. Every page canonicalizes to the home page (or one URL)
5. Canonical, `og:url` or sitemap points to the wrong origin
6. Canonical points to a redirect, 404 or `noindex` page
7. Redirect chains, loops and wrong redirect types
8. Everything redirected to the home page
9. Soft 404: missing pages return 200
10. Duplicate URLs from protocol, host, slash, case or parameters
11. Faceted navigation and parameter explosion
12. Session IDs or tracking parameters in internal links
13. Content only appears after JavaScript (client-side rendering)
14. `noindex` in initial HTML, removed by JavaScript
15. Links that aren't links
16. Content or links removed in a redesign
17. Duplicate or default titles and descriptions
18. Metadata missing from the server HTML
19. Broken Open Graph images
20. hreflang errors
21. Forced geo-IP or language redirects
22. Structured data invalid or mismatched
23. Sitemap lists the wrong URLs
24. Preview, staging or CDN hostnames indexed
25. `lastmod` changes on every deploy
26. Lazy-loaded or late-discovered LCP image, and layout shifts
27. Paginated pages canonicalized to page 1, or infinite scroll without URLs
28. Universal Links or App Links stopped working
29. Thin or near-duplicate template pages
30. Using retired rich result types
31. Invalid elements break the `<head>`
32. Error pages served with 200 during outages
33. Mixed content and HTTP leftovers
34. Internal search result pages indexable
35. Keyword cannibalization

Start from the symptom table, then jump to the entry.

| Symptom | Likely bugs |
| --- | --- |
| Whole site or section vanished from search | 1, 2, 3, 13, 14 |
| Pages "Crawled/Discovered, currently not indexed" | 6, 9, 10, 11, 18, 27, 29 |
| "Duplicate, Google chose different canonical" | 4, 5, 6, 10, 23 |
| Wrong URL shown in results (staging, http, parameters) | 5, 10, 12, 24 |
| Traffic drop after a release or migration | 1, 2, 4, 5, 7, 8, 15, 16, 32 |
| Junk URLs indexed (search pages, parameters, previews) | 9, 11, 12, 24, 34 |
| Canonical or hreflang in the source but ignored | 6, 14, 31 |
| Two of your URLs swap positions for one query | 35 |
| Updated pages recrawled slowly | 25 |
| Pages indexed with empty or wrong title/snippet | 9, 17, 18 |
| Share previews broken | 19 |
| Wrong country or language shown | 20, 21 |
| Rich results disappeared | 22, 30 |
| Poor Core Web Vitals | 26 |
| Browser warnings, `http://` URLs in canonicals or sitemaps | 33 |
| App links open the browser instead of the app | 28 |

---

### 1. Staging `noindex` or robots.txt shipped to production
- **Symptom:** sudden, site-wide drop; Search Console shows "Excluded by noindex" or "Blocked by robots.txt" growing.
- **Detect:** `curl -s https://site/robots.txt`; `curl -sI https://site/ | grep -i x-robots-tag`; search the HTML for `noindex`.
- **Cause:** environment check inverted or missing (`if (env !== 'production') noindex` where env is unset), CMS "discourage search engines" toggle, copied staging config, a CDN or hosting rule.
- **Fix:** remove it; make indexing the explicit production default and protect staging with auth instead of `noindex`. Add a CI check that fails if production HTML or headers contain `noindex` on key URLs. Request reindexing of key pages.

### 2. Rendering resources blocked in robots.txt
- **Symptom:** pages indexed with little content; "Page resources couldn't be loaded" in URL Inspection.
- **Detect:** match `/_next/`, `/static/`, `/assets/`, `/wp-includes/`, `/api/` against robots.txt rules; URL Inspection screenshot looks broken.
- **Cause:** old rules written to "save crawl budget".
- **Fix:** allow every CSS, JS, image and API path a page needs to render.

### 3. Bot protection or WAF blocks crawlers
- **Symptom:** gradual or sudden deindexing; crawl stats show 403/429/5xx spikes; site works fine in a browser.
- **Detect:** server or CDN logs for verified Googlebot/Bingbot requests and their status codes; URL Inspection live test fails; Search Console crawl stats by response.
- **Cause:** new bot management rules, rate limiting, country blocks, JavaScript challenges, blocking "unknown" user agents.
- **Fix:** allowlist verified search engine crawlers (reverse DNS or published IP ranges); never challenge them; keep `/robots.txt`, sitemaps and `/.well-known/` unchallenged.

### 4. Every page canonicalizes to the home page (or one URL)
- **Symptom:** only the home page indexed; "Alternate page with proper canonical" for everything else.
- **Detect:** canonical on several templates is the same URL.
- **Cause:** canonical set in a root layout or shared head component and inherited by every page; CMS default.
- **Fix:** set the canonical per page from its own path (in Next.js, `alternates.canonical` in each page's metadata, not the root layout).

### 5. Canonical, `og:url` or sitemap points to the wrong origin
- **Symptom:** staging, preview, `localhost`, `http://` or old domain URLs in canonicals or results.
- **Detect:** grep the HTML and sitemap for the hostname; compare with the production origin.
- **Cause:** site URL comes from an environment variable missing in production; Next.js `metadataBase` unset; build-time URL baked in from a preview build; reverse proxy passes the wrong `Host` or protocol.
- **Fix:** one source of truth for the production origin, required at build time (fail the build if missing); trust proxy headers correctly.

### 6. Canonical points to a redirect, 404 or `noindex` page
- **Symptom:** Google ignores the canonical and picks its own.
- **Detect:** fetch each canonical target and check status and robots.
- **Cause:** URL structure changed but canonical builder didn't; trailing-slash mismatch (`/page` canonical when `/page/` is served, or the reverse).
- **Fix:** canonical = final 200 indexable URL, generated by the same function that builds links.

### 7. Redirect chains, loops and wrong redirect types
- **Symptom:** slow crawling, lost signals after a migration, pages not updating in results.
- **Detect:** `curl -sIL url` shows more than one hop, or a 302/307 for a permanent move; crawler redirect report.
- **Cause:** layered rules (CDN + server + framework + CMS); old migrations never cleaned up; framework default `redirect()` is temporary.
- **Fix:** flatten to one 301/308 hop to the final URL; update internal links, canonicals, sitemaps and hreflang to final URLs.

### 8. Everything redirected to the home page
- **Symptom:** after a migration, old URLs lose rankings; Search Console reports soft 404s for them.
- **Detect:** sample old URLs; many land on `/`.
- **Cause:** catch-all redirect instead of a mapping.
- **Fix:** map old URLs one to one to the closest equivalent; 404/410 for ones with no equivalent.

### 9. Soft 404: missing pages return 200
- **Symptom:** "Soft 404" in Search Console; junk URLs indexed; crawl wasted.
- **Detect:** `curl -o /dev/null -w '%{http_code}' https://site/this-does-not-exist-12345` returns 200.
- **Cause:** SPA catch-all route; CMS shows a "not found" template without setting the status; data fetch fails and the page renders empty.
- **Fix:** return 404 (Next.js `notFound()`, server status codes); for client-only apps, redirect to a real 404 URL or add `noindex`. Empty search or filter results: `noindex`.

### 10. Duplicate URLs from protocol, host, slash, case or parameters
- **Symptom:** several versions of a page indexed or crawled; split signals.
- **Detect:** request `http://`, bare/www host, with and without trailing slash, uppercase path, `?utm_source=x`; each should redirect to one URL or canonicalize to it.
- **Cause:** missing host or protocol redirect; router accepts both slash styles; tracking parameters in internal links.
- **Fix:** 301 to one form; consistent internal links; self-referencing canonical that strips parameters.

### 11. Faceted navigation and parameter explosion
- **Symptom:** crawlers spend time on millions of filter URLs; important pages crawled rarely; "Discovered, currently not indexed".
- **Detect:** logs or crawl show many parameter combinations; site search `site:example.com inurl:?`.
- **Cause:** every filter, sort and page size is a crawlable link; calendar or price ranges with infinite values.
- **Fix:** choose which facet pages deserve indexing; canonical or `noindex` the rest, avoid crawlable links to low-value combinations, and consider robots.txt patterns for truly infinite spaces.

### 12. Session IDs or tracking parameters in internal links
- **Symptom:** URLs with `sessionid`, `utm_`, `ref=` in results; duplicate crawling.
- **Detect:** crawl internal links and look for parameters.
- **Cause:** analytics tagging on internal navigation; legacy session handling.
- **Fix:** clean internal links; keep tracking for external campaigns only; canonical without parameters.

### 13. Content only appears after JavaScript (client-side rendering)
- **Symptom:** pages indexed slowly or with thin content; social previews and AI crawlers see an empty shell.
- **Detect:** raw HTML has no main content or links (`curl` the page); rendered DOM does.
- **Cause:** SPA, `useEffect` data fetching, client components fetching data, content behind interaction.
- **Fix:** server-render or statically generate public pages (see `rendering-and-frameworks.md`).

### 14. `noindex` in initial HTML, removed by JavaScript
- **Symptom:** page never indexes although the rendered DOM looks fine.
- **Detect:** raw HTML contains `noindex`; rendered DOM doesn't.
- **Cause:** a default `noindex` that the client replaces after data loads.
- **Fix:** decide indexability on the server. Google may not render a page that starts with `noindex`.

### 15. Links that aren't links
- **Symptom:** deeper pages not discovered; orphans; "Discovered, currently not indexed".
- **Detect:** navigation uses `<div onClick>`, `<button>`, `<a>` without `href`, `href="#"`, or `#/` routes; raw HTML has few `<a href>` elements.
- **Cause:** custom components, design-system buttons used as links, hash routing.
- **Fix:** use `<a href>` (framework `Link` components render one) for navigation.

### 16. Content or links removed in a redesign
- **Symptom:** rankings drop on pages that look "cleaner" after a redesign.
- **Detect:** compare old and new versions (archive copies, staging crawl): text length, headings, internal links, FAQ or specs sections, structured data.
- **Cause:** content moved behind tabs that don't render, removed for design reasons, internal links cut from navigation.
- **Fix:** restore the content and links that answered the query; crawl staging against the old site before launch.

### 17. Duplicate or default titles and descriptions
- **Symptom:** the same title on many pages; Google rewrites titles; low click-through.
- **Detect:** crawl or bulk metadata table; Search Console "Duplicate title" style signals in third-party crawlers.
- **Cause:** layout default title used because the page never sets one; CMS fields empty; `title.template` plus a page title that repeats the brand.
- **Fix:** per-page titles and descriptions from content data; fail the build or lint when a public template lacks them.

### 18. Metadata missing from the server HTML
- **Symptom:** social previews generic; some crawlers see no title or canonical.
- **Detect:** raw HTML lacks the tags the rendered DOM has.
- **Cause:** metadata set client-side (`document.title`, client head managers); streamed metadata reaching bots after the body.
- **Fix:** server-render metadata; configure the framework so non-JS bots receive metadata in `<head>`.

### 19. Broken Open Graph images
- **Symptom:** no image or the wrong image when links are shared.
- **Detect:** `og:image` is relative, `http://`, 404, behind auth or a bot challenge, too large, or wrong dimensions; platform debuggers show errors.
- **Cause:** missing `metadataBase`/site URL; image route fails at runtime; CDN blocks the preview bot; old cached preview.
- **Fix:** absolute public HTTPS URL, 1200 × 630, small file; allow preview bots; refresh the platform cache or change the image URL.

### 20. hreflang errors
- **Symptom:** wrong language or country version in results; locale pages not indexed.
- **Detect:** missing return links, missing self-reference, invalid codes (`en-UK`, region-only codes), hreflang URLs that redirect or are `noindex`, canonical pointing to another language.
- **Cause:** hreflang built from a list that doesn't match published pages; locales with different slugs not mapped; translated pages canonicalized to the source language.
- **Fix:** generate the full set from one mapping of equivalent pages; validate codes; self-canonical per locale (see `international.md`).

### 21. Forced geo-IP or language redirects
- **Symptom:** only one locale indexed (usually the US/English one).
- **Detect:** request locale URLs with a US IP and no `Accept-Language`; they redirect.
- **Cause:** middleware or CDN redirecting by IP or browser language.
- **Fix:** serve every locale URL to everyone; suggest the right version with a banner.

### 22. Structured data invalid or mismatched
- **Symptom:** rich results lost; Search Console enhancement errors; manual action for structured data.
- **Detect:** Rich Results Test on each template; compare JSON-LD values with visible values.
- **Cause:** template outputs empty or placeholder fields; price or stock cached separately; two plugins output conflicting blocks; invalid JSON from unescaped quotes.
- **Fix:** generate JSON-LD from the same data as the visible page; one source per entity; validate in CI.

### 23. Sitemap lists the wrong URLs
- **Symptom:** "Submitted URL marked noindex", "Submitted URL not found (404)", "Page with redirect" in Search Console; low indexed ratio.
- **Detect:** fetch a sample of sitemap URLs and check status, canonical, robots.
- **Cause:** sitemap built from the database instead of from published, canonical, indexable pages; stale cache; drafts included.
- **Fix:** build the sitemap from the same rules that decide indexability; regenerate on publish.

### 24. Preview, staging or CDN hostnames indexed
- **Symptom:** results for `*.vercel.app`, `*.netlify.app`, `staging.`, a CDN hostname or the server IP.
- **Detect:** `site:` search for those hosts; check their responses for `noindex`.
- **Cause:** public preview deployments without `noindex`; custom preview domains; server responding to any `Host`.
- **Fix:** auth or `X-Robots-Tag: noindex` on non-production hosts; redirect unknown hosts to the canonical domain; remove indexed ones with the removals tool after fixing.

### 25. `lastmod` changes on every deploy
- **Symptom:** Google ignores `lastmod`; updated pages recrawled slowly.
- **Detect:** every sitemap entry has the same recent timestamp.
- **Cause:** `lastmod` set to build time.
- **Fix:** use the content's real last-modified date.

### 26. Lazy-loaded or late-discovered LCP image, and layout shifts
- **Symptom:** poor LCP or CLS in field data.
- **Detect:** Lighthouse / PageSpeed shows the LCP element with `loading="lazy"`, a CSS background, or loaded by JavaScript; images without dimensions.
- **Cause:** blanket lazy loading in an image component; hero image as background; carousels; ads and banners injected above content.
- **Fix:** eager, high-priority LCP image in HTML; dimensions on all media; reserved space for late content (see `core-web-vitals.md`).

### 27. Paginated pages canonicalized to page 1, or infinite scroll without URLs
- **Symptom:** older items in a category or archive never indexed.
- **Detect:** canonical on `?page=2` equals page 1; or no paginated URLs exist at all.
- **Cause:** misunderstanding of canonical; infinite scroll implemented with JavaScript only.
- **Fix:** self-referencing canonical per page; real paginated URLs linked with `<a href>`.

### 28. Universal Links or App Links stopped working
- **Symptom:** links from search or email open the website instead of the app.
- **Detect:** fetch `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json`: status, redirects, content type, IDs and fingerprints; `adb shell pm get-app-links <package>`.
- **Cause:** a new redirect (www/apex, HTTPS), WAF challenge, wrong signing key fingerprint, new subdomain not listed.
- **Fix:** see `local-and-apps.md`.

### 29. Thin or near-duplicate template pages
- **Symptom:** many pages "Crawled, currently not indexed"; sitewide quality drop after a programmatic launch.
- **Detect:** compare the unique text and data between pages of the template; count pages with no real unique data.
- **Cause:** location, tag, author, filter or programmatic pages with only a name swapped.
- **Fix:** add genuinely unique data, merge, or `noindex`/remove the weak ones; publish only pages that meet a data threshold.

### 30. Using retired rich result types
- **Symptom:** "our FAQ rich results disappeared".
- **Detect:** check the type against Google's current search gallery.
- **Cause:** FAQ (retired May 2026), HowTo (2023), sitelinks search box (2024) and others no longer show.
- **Fix:** nothing is broken; explain it, and spend the effort on types that still apply (see `structured-data.md`).

### 31. Invalid elements break the `<head>`
- **Symptom:** canonical or hreflang present in the source but Google doesn't see them.
- **Detect:** an element that belongs in `<body>` (`<div>`, `<img>`, `<iframe>`, a script writing markup, an unclosed tag) appears in `<head>` before the SEO tags; view the parsed DOM.
- **Cause:** third-party scripts, tag managers, A/B testing snippets, a misplaced component.
- **Fix:** keep only valid head elements; move SEO tags to the top of `<head>`.

### 32. Error pages served with 200 during outages
- **Symptom:** "Something went wrong" pages indexed or cached; sudden drops after an API incident.
- **Detect:** simulate a data failure in staging; check status codes of error states.
- **Cause:** error boundaries rendering after streaming started; catch blocks returning an empty page; CDN caching error responses.
- **Fix:** return 5xx/503 for server failures; don't cache errors; fail before streaming starts where possible.

### 33. Mixed content and HTTP leftovers
- **Symptom:** browser warnings; images missing on HTTPS; `http://` URLs in canonicals or sitemaps.
- **Detect:** grep for `http://` in HTML, sitemaps and structured data; browser console mixed-content warnings.
- **Cause:** hardcoded URLs in content or templates; CMS site URL setting.
- **Fix:** HTTPS everywhere, protocol-correct URLs in content, 301 from HTTP.

### 34. Internal search result pages indexable
- **Symptom:** thousands of `?q=` or `/search/` pages indexed; spammy queries appear in results under the brand.
- **Detect:** `site:` search for the search path; logs.
- **Cause:** search pages linked or submitted, and indexable.
- **Fix:** `noindex` internal search results (and keep them crawlable so the tag is seen) or disallow them if never linked externally.

### 35. Keyword cannibalization
- **Symptom:** positions fluctuate as two URLs swap for the same query.
- **Detect:** Search Console → query → Pages shows several URLs.
- **Cause:** overlapping articles, category vs blog post, duplicate landing pages.
- **Fix:** merge and redirect, or differentiate intent (see `content-and-keywords.md`).
