# Audit checklist and report format

## Contents
- [Fast pass (15 minutes)](#fast-pass-15-minutes)
- [Full audit checklist](#full-audit-checklist)
- [Command-line checks](#command-line-checks)
- [Code review checks](#code-review-checks)
- [Typical issues by site type](#typical-issues-by-site-type)
- [Severity](#severity)
- [Report format](#report-format)

## Fast pass (15 minutes)

Run `scripts/seo-check.sh` on the home page and one URL per main template, then answer:

1. Does robots.txt allow the important sections and list a sitemap?
2. Do important pages return 200 with no `noindex` in HTML or headers?
3. Does each page have a self-referencing, absolute canonical on the production host?
4. Do `http://`, the other host and the other trailing-slash style redirect in one hop?
5. Does a made-up URL return 404?
6. Are the main content, links and metadata in the raw HTML?
7. Are titles and descriptions unique and descriptive across templates?
8. Does the sitemap return 200 and list only 200, canonical URLs?
9. Field Core Web Vitals: passing, failing or unknown?
10. Search Console: manual actions, security issues, indexing trend (if available).

If any of 1-6 fails, stop and report that first; it outranks everything else.

## Full audit checklist

**Crawl and index** (`technical-seo.md`)
- [ ] robots.txt: no accidental blocks; resources allowed; sitemap listed; returns 200 (or 404), never 5xx
- [ ] No `noindex` on pages that should rank (meta and `X-Robots-Tag`)
- [ ] Bot protection lets verified crawlers through (logs or URL Inspection)
- [ ] Status codes correct: 404/410 for missing, no soft 404s, 503 only for short maintenance
- [ ] Redirects: one hop, permanent where permanent, to equivalent pages
- [ ] One host, one protocol, one slash style, lowercase; others redirect
- [ ] Canonicals: one per page, absolute, self-referencing, to 200 indexable URLs
- [ ] Sitemap: valid, only canonical indexable URLs, honest `lastmod`, submitted
- [ ] Parameters, facets, internal search and pagination under control
- [ ] Preview, staging and CDN hosts not indexable

**Rendering** (`rendering-and-frameworks.md`)
- [ ] Main content, links and metadata in the raw HTML
- [ ] Navigation uses `<a href>`; no hash routing
- [ ] Error states don't return 200; no `noindex` removed by JavaScript
- [ ] Framework-specific: metadata base URL, per-page canonical, redirect types, not-found handling

**Page experience** (`core-web-vitals.md`)
- [ ] LCP, INP, CLS from field data (or marked unknown); main causes identified
- [ ] Mobile parity with desktop; viewport; tap targets; no intrusive interstitials
- [ ] HTTPS everywhere, no mixed content

**On-page** (`metadata-and-social.md`, `structured-data.md`)
- [ ] Unique, descriptive titles and descriptions per page; titles match headings
- [ ] One clear main heading; logical heading order
- [ ] Open Graph and Twitter tags with absolute, working images
- [ ] Structured data: current types, matches visible content, validates in the rendered page
- [ ] `<html lang>` correct; favicon and site name set

**Content** (`content-and-keywords.md`)
- [ ] Each important page targets one intent that matches the current results
- [ ] No cannibalization among top pages
- [ ] E-E-A-T: named authors with profiles, sources, first-hand evidence, trust pages
- [ ] No thin, doorway or scaled pages; no spam policy risks
- [ ] Images: real `<img>`, descriptive `alt`, sized, compressed

**Architecture and links**
- [ ] Important pages within about three clicks; no orphans
- [ ] Descriptive internal anchor text; links point at final URLs
- [ ] Breadcrumbs on deeper pages

**Special cases**
- [ ] International: hreflang complete and valid; no forced geo redirects (`international.md`)
- [ ] Local: profile complete and consistent; location pages unique; `LocalBusiness` markup (`local-and-apps.md`)
- [ ] Apps: association files valid and unredirected; web equivalents for app routes (`local-and-apps.md`)
- [ ] AI search: answer-engine crawlers handled as the owner wants; content server-rendered (`content-and-keywords.md`)

## Command-line checks

```bash
URL=https://www.example.com/some/page
UA="Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)"

# status and every redirect hop
curl -sIL -A "$UA" "$URL" | grep -iE '^(HTTP/|location:|x-robots-tag:)'

# fake URL must be 404
curl -s -o /dev/null -w '%{http_code}\n' "https://www.example.com/zz-not-a-page-$RANDOM"

# host, protocol and slash variants should 301/308 to one URL
for u in http://example.com/ http://www.example.com/ https://example.com/; do
  curl -s -o /dev/null -w "$u -> %{http_code} %{redirect_url}\n" "$u"; done

# head tags in raw HTML
curl -sL -A "$UA" "$URL" | grep -ioE '<title>[^<]*|<meta[^>]+name="(description|robots)"[^>]*>|<link[^>]+rel="(canonical|alternate)"[^>]*>|<meta[^>]+property="og:[^"]+"[^>]*>'

# robots.txt and sitemap
curl -s https://www.example.com/robots.txt
curl -s https://www.example.com/sitemap.xml | grep -o '<loc>[^<]*' | head -20

# status of a sample of sitemap URLs
curl -s https://www.example.com/sitemap.xml | grep -o '<loc>[^<]*' | sed 's/<loc>//' | head -50 |
  while read -r u; do printf '%s %s\n' "$(curl -s -o /dev/null -w '%{http_code}' "$u")" "$u"; done | sort | uniq -c -w3
```

A user agent string alone doesn't make a request come from Google; a site may treat the real crawler differently (by IP). Use URL Inspection for the final word.

## Code review checks

For pull requests that touch routing, layouts, metadata, middleware, redirects, robots, sitemaps or rendering, grep for:

```bash
rg -n "noindex|nofollow" --glob '!**/node_modules/**'
rg -n "Disallow" public/robots.txt app/robots.* 2>/dev/null
rg -n "canonical" --glob '!**/node_modules/**'
rg -n "metadataBase|NEXT_PUBLIC_SITE_URL|SITE_URL|BASE_URL" --glob '!**/node_modules/**'
rg -n "redirect\(|permanentRedirect|statusCode: 30|status: 30|permanent:" --glob '!**/node_modules/**'
rg -n "onClick=.*(router\.push|navigate\()" --glob '*.{tsx,jsx}'   # navigation without links
rg -n 'href="#"|href=\{?"javascript:' --glob '*.{tsx,jsx,html,vue,svelte}'
rg -n 'loading="lazy"|loading=\{"lazy"\}' --glob '*.{tsx,jsx,html,vue,svelte}'
rg -n "lastmod|new Date\(\)" app/sitemap.* 2>/dev/null
```

Ask for each hit: does this change what crawlers get on production? Format findings as `file:line - problem → fix`, most severe first.

## Typical issues by site type

- **SaaS:** thin feature pages; marketing site in a client-rendered app; docs on a subdomain with weak linking; missing comparison and alternative pages; pricing page blocked or `noindex`; app login pages indexed.
- **E-commerce:** faceted navigation explosion; duplicate product paths; manufacturer descriptions copied; out-of-stock pages 404'd or redirected to home; thin category pages; missing `Product` offers or wrong prices in markup; Merchant Center not connected.
- **Publishers and blogs:** tag and author archives as thin duplicates; cannibalizing posts; outdated content with year-bumped titles; missing author pages; heavy ads harming CLS and INP; pagination canonicalized to page 1.
- **Local businesses:** inconsistent NAP; location pages with only the city swapped; keyword-stuffed profile names; missing `LocalBusiness` markup.
- **Marketplaces and listings:** expired listings (keep, mark unavailable, or 404 with links to similar); user-generated spam; search pages indexed.
- **Multilingual:** see `international.md`; most failures are hreflang and redirects.
- **Apps with websites:** app-only content with no web equivalent; broken association files; full-screen install interstitials.

## Severity

| Level | Meaning | Examples |
| --- | --- | --- |
| Critical | Blocks indexing or traffic for many pages now | Site-wide `noindex`; robots `Disallow: /`; crawlers blocked; canonicals to home; mass soft 404 |
| High | Large loss of signals or traffic on important templates | Missing redirects after migration; client-only rendering; hreflang broken; duplicate host indexed |
| Medium | Measurable improvement, limited scope | Duplicate titles; poor CWV on one template; orphaned sections; invalid structured data |
| Low | Polish or hygiene | Description lengths; image file names; optional markup |

Order by severity × traffic affected × effort. A small fix on the template that carries most traffic beats a big project on a minor section.

## Report format

```markdown
# SEO audit: <site>, <date>

## Summary
<3-5 sentences: overall state, the one or two things that matter most, and what was not checked (no Search Console access, no field data, sample size).>

## Top issues
1. **<issue>** - <severity>. <pages/templates affected>.
   Evidence: <URL, status, header or file:line>.
   Cause: <why it happens>.
   Fix: <specific change>.
   Verify: <how to confirm after the fix>.
2. ...

## Other findings
<grouped by area: crawl/index, rendering, performance, on-page, content, links, international, local, apps; same fields, shorter>

## Quick wins
<small changes with likely visible impact>

## Not measured
<checks that needed data you didn't have; never report them as passing>
```

Rules for the report:
- Every finding has evidence a developer can reproduce.
- Numbers carry their source (field, lab, tool export, estimate) and date.
- No invented scores, ranking factor weights or traffic forecasts.
- Say what to expect after fixes: recrawl and reprocessing take days to weeks; rankings are not guaranteed.
