# Technical SEO

Crawling, indexing, status codes, redirects, canonicals, sitemaps, duplicates, large sites and migrations. Check these first: nothing else matters for a page that can't be crawled or indexed.

## Contents
- [How a page gets into search](#how-a-page-gets-into-search)
- [robots.txt](#robotstxt)
- [Robots meta and X-Robots-Tag](#robots-meta-and-x-robots-tag)
- [Status codes](#status-codes)
- [Redirects](#redirects)
- [Canonical URLs and duplicates](#canonical-urls-and-duplicates)
- [XML sitemaps](#xml-sitemaps)
- [URL design](#url-design)
- [Pagination, facets and infinite scroll](#pagination-facets-and-infinite-scroll)
- [Site architecture](#site-architecture)
- [HTTPS and hosts](#https-and-hosts)
- [Crawl budget and bots](#crawl-budget-and-bots)
- [Site migrations](#site-migrations)

## How a page gets into search

Discovery → crawl → render → index → serve. Each step can fail on its own:

| Step | Needs | Typical failure |
| --- | --- | --- |
| Discover | A link from a crawled page, or the sitemap | Orphan page; link is a `button` or `onClick`; not in sitemap |
| Crawl | Allowed by robots.txt; server answers; not blocked by a firewall | `Disallow`; 403 from bot protection; 5xx; timeouts |
| Render | CSS/JS/API allowed and fast; content appears without user action | Blocked JS; content only after click or scroll; client-only data |
| Index | 200 status, no `noindex`, canonical points to itself, content is not a near duplicate, quality is enough | Soft 404; canonical elsewhere; "Crawled, currently not indexed" |
| Serve | Relevant, helpful, page experience acceptable | Intent mismatch; thin content; better competitors |

Use Search Console's **Page indexing** report and **URL Inspection** (live test) when available. They name the exact reason ("Excluded by noindex", "Alternate page with proper canonical", "Duplicate, Google chose different canonical", "Soft 404", "Blocked by robots.txt", "Crawled, currently not indexed", "Discovered, currently not indexed"). Bing Webmaster Tools has equivalents and also feeds several AI assistants.

`site:` searches are rough. Use them to spot obvious junk (staging hosts, parameter URLs, internal search pages), not to count indexed pages.

## robots.txt

- Lives at the root of each host and protocol: `https://www.example.com/robots.txt` covers only that host. Subdomains need their own.
- Controls **crawling**, not indexing. A disallowed URL can still appear in results (without a snippet) if other pages link to it.
- Google reads up to 500 KiB of it. Rules are case-sensitive paths. The most specific matching rule wins; on a tie, `Allow` wins. `*` and `$` are supported wildcards.
- A crawler follows only the most specific `User-agent` group that matches it. If you add a `User-agent: Googlebot` group, Googlebot ignores the `*` group, so repeat any rules it still needs.
- If robots.txt returns **4xx** (except 429), Google treats the site as having no restrictions. If it returns **5xx or 429**, or times out, Google stops crawling the site for a while and then falls back to its last cached copy. A broken robots.txt can stall a whole site.
- Add `Sitemap: https://...` lines (absolute URLs).

Check:
- No `Disallow: /` left from staging. No accidental blocks on `/_next/`, `/static/`, `/assets/`, `/wp-content/`, `/api/` routes that pages need to render.
- Private areas (`/admin`, `/account`, `/cart`, internal search) are disallowed or `noindex`, whichever matches the goal: disallow to save crawling, `noindex` to remove from results. Not both on the same URL.
- AI crawlers are handled per product, not with one blanket rule. Search crawlers (for example `OAI-SearchBot`, `Claude-SearchBot`, `PerplexityBot`) affect whether a site can be cited in those products' answers; training crawlers (for example `GPTBot`, `ClaudeBot`, `Google-Extended`) do not affect search. `Google-Extended` does not change Google Search ranking or inclusion. Ask the owner which stance they want; names change, so check each vendor's current documentation.

Test with Search Console's robots.txt report, or by reading the file and matching the URLs you care about by hand.

## Robots meta and X-Robots-Tag

```html
<meta name="robots" content="noindex, follow">
<meta name="googlebot" content="noindex">
```
```
X-Robots-Tag: noindex
```

- `noindex` removes a page from results; it only works if the page is crawlable.
- `nofollow` on a whole page stops link discovery from it. Rarely wanted.
- Snippet controls: `nosnippet`, `max-snippet:N`, `max-image-preview:large|standard|none`, `max-video-preview:N`, and the `data-nosnippet` attribute on an element. These also govern how much of a page Google's AI features can show.
- `unavailable_after: <date>` for pages with an end date.
- The header form works for non-HTML files (PDFs, images) and can be set by a server or CDN. Check response headers, not only HTML: a CDN or platform rule can add `X-Robots-Tag: noindex` to every page.
- When several directives conflict, the most restrictive one wins.

## Status codes

| Code | Meaning to a search engine | Use when |
| --- | --- | --- |
| 200 | Content to consider for indexing | The page exists |
| 301 / 308 | Permanent move; signals move to the target | URL changed for good |
| 302 / 307 | Temporary; the original usually stays indexed | A/B tests, short-term moves, logged-in redirects |
| 304 | Not modified | Conditional requests, fine |
| 404 | Not found; drops from the index over time | Page never existed or is gone |
| 410 | Gone; in practice treated almost like 404 | Removed on purpose |
| 401 / 403 | Not accessible; not indexed | Private content. A 403 to crawlers on a public page is a bug |
| 429 / 5xx | Server overloaded or broken; crawling slows down | Never on purpose, except 503 for maintenance |
| 503 + `Retry-After` | Temporary outage; indexed pages are kept for a short while | Planned maintenance of hours, not weeks |

- **Soft 404:** a page that says "not found", "no results" or is nearly empty, but returns 200. Search Console flags it and it wastes crawling. Return a real 404, or for genuinely empty listing pages, `noindex`.
- An "out of stock" product is not a 404. Keep it at 200 with clear availability if it will return; 404/410 or redirect to the closest replacement if it is gone for good.
- Long 5xx or 503 periods (days) get pages dropped. Monitor error rates for the crawler.

## Redirects

- Server-side 301/308 for permanent moves. Google treats an instant `<meta http-equiv="refresh" content="0">` as permanent and follows JavaScript redirects, but both are slower and less reliable; use them only when the server can't.
- **One hop.** Update old redirects so A → C rather than A → B → C. Crawlers follow a handful of hops and then give up.
- Redirect to the **equivalent** page. Mass-redirecting removed pages to the home page is treated as a soft 404.
- Keep migration redirects for at least a year, ideally permanently.
- Update internal links, canonicals, hreflang and sitemaps to the final URL. A redirect is a repair, not a link target.
- Redirects based on language, country, device or cookies must not hide content from crawlers. Prefer a banner suggesting the other version over a forced redirect (see `international.md`).

Check every redirect rule source: framework config, middleware, `.htaccess`/nginx, CDN rules, hosting platform, CMS plugin. Conflicting layers cause loops.

## Canonical URLs and duplicates

A canonical is a **strong hint**, not an order. Google picks its own canonical from several signals: redirects, `rel="canonical"`, sitemap inclusion, internal links, HTTPS, and URL cleanliness. Make them all agree.

```html
<link rel="canonical" href="https://www.example.com/shoes/red-sneaker">
```

Rules:
- Absolute URL, in the `<head>` (or an HTTP `Link` header for non-HTML files), exactly one per page.
- Points to a 200, indexable URL: not a redirect, not a 404, not a `noindex` page, not blocked in robots.txt.
- Self-referencing on every unique page. Parameter, sort and tracking variants point to the clean URL.
- Paginated pages (`?page=2`) canonicalize **to themselves**, not to page 1.
- Translated pages canonicalize to themselves, not to the source language (see `international.md`).
- Don't combine `noindex` and a canonical pointing elsewhere on the same page; they send opposite signals.
- Cross-domain canonicals are allowed for syndicated content, but the partner must actually add them.

Common duplicate sources: `http` vs `https`, `www` vs bare host, trailing slash, uppercase letters, `index.html`, tracking parameters (`utm_*`, `gclid`, `fbclid`), sort and filter parameters, session IDs, printer versions, staging or preview hosts, CDN or IP hostnames, the same product in several category paths.

When Google picks a different canonical than declared ("Duplicate, Google chose different canonical than user"), the signals disagree or the pages are near duplicates. Find which signal points elsewhere; don't just repeat the tag.

## XML sitemaps

```xml
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url>
    <loc>https://www.example.com/guides/repotting</loc>
    <lastmod>2026-11-03</lastmod>
  </url>
</urlset>
```

- At most 50,000 URLs or 50 MB uncompressed per file; use a sitemap index for more. UTF-8. Absolute URLs exactly as you want them indexed.
- Only canonical, indexable, 200 URLs. No redirects, 404s, `noindex` pages, parameter variants or URLs blocked by robots.txt.
- `lastmod` in W3C date format, updated only when the main content, structured data or important links change. Google uses it only if it is consistently accurate; setting every URL to the build time teaches Google to ignore it.
- `changefreq` and `priority` are ignored by Google. Harmless, but not worth effort.
- Put it at the root (a sitemap covers URLs at or below its own folder unless submitted in Search Console), reference it in robots.txt, and submit it in Search Console and Bing Webmaster Tools.
- Extensions: image, video, news (Google News: only articles from the last two days, at most 1,000 URLs), and `xhtml:link` hreflang alternates.
- Serve it with an XML content type and a 200 status, without login, cookies walls or bot challenges.
- Compare sitemap URLs with indexed URLs per section. A section with a low indexed ratio points to quality, duplication or rendering problems in that template.

Sample the sitemap: fetch at least one URL per template and record status, final URL after redirects, canonical and robots directives. A 200 home page with 404 subpages usually means broken rewrites or routing.

## URL design

- Readable, lowercase, words separated by hyphens: `/guides/repotting-snake-plants`.
- Stable. Don't put dates, IDs or categories in URLs unless they never change.
- Parameters only for things that don't need to be indexed, in a consistent order.
- No session IDs or tracking parameters in internal links.
- Fragments (`#section`) are ignored for indexing; never use them for separate pages.
- Non-ASCII paths are fine when UTF-8 encoded consistently.

## Pagination, facets and infinite scroll

**Pagination**
- Each page has its own URL (`?page=2` or `/page/2`), a self-referencing canonical, and plain `<a href>` links to the next and previous pages.
- Don't `noindex` page 2+ if they are the only path to older items; crawlers need them for discovery.

**Faceted navigation (filters and sorts)**
- Decide which filter combinations deserve to rank (for example "red running shoes") and give them clean, linked, indexable URLs with unique titles and copy.
- Everything else: canonical to the unfiltered page, `noindex`, or keep it out of crawlable links (filters applied with forms or JavaScript without new URLs). For very large sites, disallowing parameter patterns in robots.txt saves crawl budget, but then those URLs can't pass their canonical.
- Never let filters create infinite combinations (calendars, price sliders, stacked parameters).

**Infinite scroll and "load more"**
- Back it with paginated URLs that work without JavaScript, update the URL as the user scrolls, and link the pages.

## Site architecture

- Important pages within about three clicks of the home page.
- Every indexable page is linked from at least one other indexable page. Pages only in the sitemap are orphans and rank poorly.
- Hubs (categories, topic pillars) link down to details; details link up and across to siblings.
- Breadcrumbs reflect the hierarchy and link each level.
- Footers and mega menus shouldn't link to hundreds of pages from every page; it flattens the signal.

## HTTPS and hosts

- Every URL on one HTTPS host. HTTP and the other host 301 to the canonical host in one hop.
- Valid certificate on every host that receives traffic, including the bare domain.
- No mixed content (HTTP images, scripts or iframes on HTTPS pages).
- HSTS is good practice once HTTPS is solid.
- CDN hostnames, IP addresses, old domains and preview deployments either redirect or are `noindex`/blocked.

## Crawl budget and bots

Crawl budget matters for sites with hundreds of thousands of URLs or fast-changing inventory; smaller sites rarely need to think about it.

- Cut waste: parameter explosions, faceted combinations, redirect chains, soft 404s, duplicate hosts.
- Keep the server fast and error-free for crawlers. Slow responses and 5xx reduce crawling.
- Server logs show the truth: which URLs search engine crawlers request, how often, and what they get back. Verify crawlers by reverse DNS or published IP ranges.
- Firewalls, bot managers and rate limiters are a frequent hidden cause of indexing drops. Check that search engine crawlers get 200, not 403, 429 or a challenge page.
- Bing and Yandex support IndexNow for pushing URL changes; Google does not use it.

## Site migrations

Domain changes, HTTPS moves, URL restructures, platform or framework rewrites, and redesigns all count. Plan them as a project:

1. **Baseline:** crawl the old site; export top pages by traffic, links and revenue; save Search Console data, titles, canonicals, structured data and internal link counts per template.
2. **Map:** one-to-one redirect map from every old URL that has traffic, links or indexation to its closest new equivalent. Avoid mapping everything to the home page.
3. **Stage:** crawl staging (behind auth, not with a `noindex` you might forget to remove). Compare titles, content, canonicals, structured data, hreflang, internal links and rendering with the baseline.
4. **Launch:** deploy redirects with the new site; remove staging blocks; update sitemaps (submit both old and new for a while); use Search Console's Change of Address tool for domain moves; update external profiles and key backlinks where possible.
5. **Watch:** crawl the old URL list and confirm every one redirects in one hop to a 200. Check Search Console daily for a couple of weeks, then compare traffic at roughly one week, one month and three months.

Expect some fluctuation for weeks. A drop that persists usually traces to missing redirects, lost content, changed internal linking, or a rendering change.
