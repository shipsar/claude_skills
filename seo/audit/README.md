# SEO audit skills

| Skill | What it does |
| --- | --- |
| [`seo-audit`](seo-audit/SKILL.md) | Audit, fix and build websites for search: technical SEO, JavaScript rendering and Next.js, Core Web Vitals, metadata and Open Graph, structured data, hreflang, content and E-E-A-T, keywords, internal links, images, local SEO, AI search and app deep links, plus a catalog of 35 common SEO bugs. Merged from ten sources including Google Search Central, web.dev, Addy Osmani, Corey Haines, Vercel and AgriciDaniel ([sources](seo-audit/SOURCES.md)). |

## Install

Copy the skill folder into your skills directory:

```bash
# for every project on this machine
cp -r seo/audit/seo-audit ~/.claude/skills/

# or for one project
cp -r seo/audit/seo-audit <your-site>/.claude/skills/
```

Then ask Claude, for example "Audit the SEO of https://www.example.com", "Why are our product pages not indexed?", or "Review this PR for SEO regressions".

The quick check script needs only `curl`, `grep`, `sed` and `awk`:

```bash
seo/audit/seo-audit/scripts/seo-check.sh https://www.example.com/some/page
seo/audit/seo-audit/scripts/seo-check.sh -g https://www.example.com/   # with a Googlebot user agent
```

## Layout

```
seo-audit/
  SKILL.md                        workflow, priorities, non-negotiables, folklore to drop
  SOURCES.md                      the ten sources, links, licenses, what came from each
  scripts/
    seo-check.sh                  raw-HTML check of one URL, robots.txt and sitemap
  references/
    technical-seo.md              robots.txt, robots meta, status codes, redirects, canonicals, sitemaps, facets, migrations
    rendering-and-frameworks.md   JavaScript SEO, rendering modes, Next.js App and Pages Router, other frameworks
    core-web-vitals.md            LCP, INP, CLS, field vs lab, mobile, interstitials
    metadata-and-social.md        titles, descriptions, headings, Open Graph, Twitter/X cards, favicons
    structured-data.md            JSON-LD rules, types that still matter, retired types, templates, validation
    international.md              URL structure, hreflang, canonicals, locale redirects, localization
    content-and-keywords.md       intent, keyword research, E-E-A-T, spam policies, links, images, AI search
    local-and-apps.md             Google Business Profile, location pages, Universal Links, App Links, app stores
    seo-bugs.md                   35 common SEO bugs: symptom, detection, cause, fix
    review-checklist.md           fast pass, full checklist, commands, code review greps, report format
```
