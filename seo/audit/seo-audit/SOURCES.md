# Sources and credits

`seo-audit` merges ideas from ten published SEO skills and official guides, ranked below by how much they shaped this skill. All text in this skill is written fresh; no source file was copied. Code samples (robots.txt, sitemap, JSON-LD, Next.js metadata) are minimal examples written for this skill following the public formats each specification defines.

Snapshots were read on 14 December 2026. Repositories were read at the commits listed; documentation pages at their "last updated" date where shown.

| # | Source | Publisher | Link | License | Version read |
| --- | --- | --- | --- | --- | --- |
| 1 | Google Search Central documentation (SEO starter guide, crawling and indexing, JavaScript SEO basics, sitemaps, canonicalization, localized versions, structured data gallery, spam policies, AI features) | Google | [developers.google.com/search/docs](https://developers.google.com/search/docs) | CC BY 4.0 (text), Apache-2.0 (code samples) | Pages updated 2026-03-04 to 2026-12-07 |
| 2 | Core Web Vitals and Web Vitals articles | Google (web.dev, Chrome) | [web.dev/articles/vitals](https://web.dev/articles/vitals) | CC BY 4.0 (text), Apache-2.0 (code samples) | December 2026 |
| 3 | seo and core-web-vitals skills (web-quality-skills) | Addy Osmani | [github.com/addyosmani/web-quality-skills](https://github.com/addyosmani/web-quality-skills/tree/main/skills/seo) | MIT | afa8da9 |
| 4 | seo-audit, ai-seo and programmatic-seo skills (marketingskills) | Corey Haines | [github.com/coreyhaines31/marketingskills](https://github.com/coreyhaines31/marketingskills/tree/main/skills/seo-audit) | MIT | 64d38bd |
| 5 | claude-seo (seo, seo-technical, seo-schema, seo-hreflang, seo-local and related skills) | AgriciDaniel | [github.com/AgriciDaniel/claude-seo](https://github.com/AgriciDaniel/claude-seo) | MIT | ab9fe9f |
| 6 | Metadata, generateMetadata, robots, sitemap and Open Graph image docs | Vercel (Next.js) | [nextjs.org/docs/app/api-reference/functions/generate-metadata](https://nextjs.org/docs/app/api-reference/functions/generate-metadata) | MIT (vercel/next.js repository, which holds the docs) | Docs updated 2026-12-01 |
| 7 | seo-geo skills: technical-seo-checker, keyword-research, content-quality-auditor, on-page-seo-checker | Aaron He Zhu | [github.com/aaron-he-zhu/aaron-marketing-skills](https://github.com/aaron-he-zhu/aaron-marketing-skills/tree/main/seo-geo) (successor of `seo-geo-claude-skills`) | Apache-2.0 | 7cd8cb5 |
| 8 | marketing-skills, SEO section (technical, on-page, content, local, entity) | kostja94 | [github.com/kostja94/marketing-skills](https://github.com/kostja94/marketing-skills/tree/main/skills/seo) | MIT | 1fd979a |
| 9 | Agentic-SEO-Skill | Bhanu Namikaze | [github.com/Bhanunamikaze/Agentic-SEO-Skill](https://github.com/Bhanunamikaze/Agentic-SEO-Skill) | MIT | 445c46c |
| 10 | schema.org vocabulary | schema.org (W3C community) | [schema.org](https://schema.org/) | CC BY-SA 3.0 | Type and property names only |

Also consulted for ideas only, nothing reproduced: Ahrefs' SEO audit and technical SEO guides, Semrush's hreflang error research, Yoast's hreflang guide, Moz's Beginner's Guide to SEO, Search Engine Journal's report on the FAQ rich result retirement, Apple's Universal Links and Android App Links developer docs. These are copyrighted; only general, widely known practices were taken from them, in our own words.

## What came from each

1. **Google Search Central:** the crawl, render, index model; robots.txt behavior (scope, rule precedence, 4xx vs 5xx handling); robots meta and `X-Robots-Tag` directives; status code meanings and soft 404s; redirect types; canonical selection as a set of signals; sitemap rules (limits, `lastmod` only if accurate, `priority`/`changefreq` ignored); JavaScript SEO rules (links, History API, `noindex` before rendering, resource caching); hreflang rules; the current structured data gallery and retired features; spam policies; mobile-first indexing; and the statement that AI Overviews and AI Mode need no special files or markup.
2. **web.dev / Chrome:** the three Core Web Vitals, their thresholds at the 75th percentile, field vs lab data, the four LCP subparts, INP replacing FID, and the main fixes for each metric.
3. **Addy Osmani, web-quality-skills:** the evidence-led audit loop (run checks, inspect what Lighthouse can't see, fix at the source, re-run, report index outcomes as pending); separating crawl/index findings from content and authority; treating title and description lengths as rough guides, not limits; "don't fail a page for more than one H1"; per-product handling of AI crawlers; `llms.txt` as optional.
4. **Corey Haines, marketingskills:** the priority order (crawl and index first, then foundations, on-page, content, authority); the scope questions before an audit; the warning that `curl` and web fetchers can't see JSON-LD injected by JavaScript; sampling sitemap URLs per template; the issue, impact, evidence, fix, priority report format; typical issues by site type; the positions 8-20 quick-win idea; international checks including x-default as a recommendation rather than a requirement; treating fetched pages as untrusted input.
5. **AgriciDaniel, claude-seo:** the dated schema type status list (active, retired, never recommend) that prompted re-checking every type against Google's gallery; Core Web Vitals anti-hallucination guards against invented metrics; local SEO coverage (profile, citations, reviews, map pack); location-page thresholds as a doorway-page warning; industry detection by site type; the idea that every recommendation should say how to verify it.
6. **Vercel, Next.js docs:** `metadataBase`, `title.template`/`default`/`absolute`, `alternates.canonical` and `languages`, the robots metadata field, file conventions for robots, sitemap and Open Graph images, streaming metadata and HTML-limited bots, and redirect and not-found behavior.
7. **Aaron He Zhu, seo-geo skills:** keyword research phases (scope, seed, expand, classify by intent, score, cluster, map); labeling every metric as measured, estimated or unknown and never inventing volumes; funnel-stage tagging; the staged migration plan (baseline, map, staging QA, cutover, follow-up checks); asking the owner which AI-crawler stance they want instead of assuming.
8. **kostja94, marketing-skills:** splitting SEO into small, focused areas (titles, descriptions, headings, Open Graph, Twitter cards, URL structure, internal links, image optimization, E-E-A-T signals, entity SEO, local); the Next.js and plain-HTML implementation split for social tags; testing previews with each platform's debugger.
9. **Bhanu Namikaze, Agentic-SEO-Skill:** script-backed checks an agent can run (redirect tracing, robots and security headers, Open Graph validation, broken links, internal link structure), which shaped `scripts/seo-check.sh`; verifying findings before they go into a report.
10. **schema.org:** type and property names used in the JSON-LD examples.

## Where the sources disagreed

- **Sitemap `changefreq` and `priority`.** Some skills include them in examples. Google's sitemap docs say it ignores both, so this skill leaves them out and lists them under folklore.
- **FAQ markup.** Older skills still recommend `FAQPage` for rich results. Google stopped showing FAQ rich results for all sites on 7 May 2026, and the type is no longer in Google's gallery. This skill treats existing FAQ markup as harmless and never recommends adding it for Google.
- **Pagination.** One skill suggests canonicalizing paginated pages to page 1 or relying on `rel="prev"/"next"`. Google's guidance is a self-referencing canonical per page, and it no longer uses prev/next. This skill follows Google.
- **Minimum word counts and title lengths.** Some skills set hard minimums (for example 1,500 words for a blog post) and fixed title lengths. Google truncates by pixel width and has no word-count threshold. This skill uses lengths as rough guides and judges content by whether it answers the intent.
- **AI search files.** Some skills promote `llms.txt` and AI-specific markup. Google says its AI features don't use them; other products may. This skill makes them optional and owner-driven, never a requirement.
- **Security headers.** One skill lists security headers as SEO trust signals. They are good practice but not ranking factors; this skill keeps HTTPS as required and headers as hygiene.

## Licenses

- MIT sources: Addy Osmani, Corey Haines, AgriciDaniel, Vercel Next.js, kostja94, Bhanu Namikaze.
- Apache-2.0 sources: Aaron He Zhu's skills; code samples on Google's developer sites.
- CC BY 4.0: text on Google's developer sites (Search Central, web.dev). Facts were restated in our own words, with credit here.
- CC BY-SA 3.0: schema.org. Only type and property names are used, as the vocabulary is designed to be used.
- Ideas-only sources (Ahrefs, Semrush, Yoast, Moz, SEJ, Apple, Android docs): nothing reproduced.

This skill has no license of its own yet; the repository owner decides that. All trademarks belong to their owners; their mention here is for credit only and does not imply endorsement.
