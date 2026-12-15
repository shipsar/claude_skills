# Content, keywords, links, images and AI search

Technical work lets a page compete. Content decides whether it wins.

## Contents
- [Search intent](#search-intent)
- [Keyword research](#keyword-research)
- [One page per intent](#one-page-per-intent)
- [Helpful content and E-E-A-T](#helpful-content-and-e-e-a-t)
- [Spam policies to stay clear of](#spam-policies-to-stay-clear-of)
- [Programmatic pages](#programmatic-pages)
- [Internal linking](#internal-linking)
- [External links and authority](#external-links-and-authority)
- [Images and video](#images-and-video)
- [Freshness](#freshness)
- [AI search and answer engines](#ai-search-and-answer-engines)
- [Quick wins](#quick-wins)

## Search intent

Look at the current results for the query before deciding what page to build. The results show what searchers want.

| Intent | Example | Page that wins |
| --- | --- | --- |
| Informational | "why are snake plant leaves curling" | Guide or answer with clear steps, visuals |
| Commercial investigation | "best self-watering pots" | Comparison, review with real testing, buying guide |
| Transactional | "buy terracotta pot 20cm" | Product or category page with price, stock, delivery |
| Navigational | "example plants login" | The exact page, well titled |
| Local | "plant shop near me" | Google Business Profile, location page |

Also note the **format** (list, video, tool, calculator), **freshness** (does the year matter?), and **SERP features** (map pack, videos, product grids, AI Overview). A long article can't win a query where every result is a product grid.

## Keyword research

1. **Scope:** product, audience, country, language, business goal.
2. **Seeds:** the words customers use (support tickets, sales calls, reviews, forums), not internal jargon.
3. **Expand:** modifiers (best, vs, how to, for [audience], near me, price, alternative), questions, long-tail variants. Use Search Console queries the site already gets impressions for.
4. **Classify** by intent and funnel stage (bottom: pricing, vs, buy, hire; middle: how to, guide, review; top: definitions, broad questions).
5. **Size and difficulty:** use a keyword tool's data when available and say which; otherwise mark volume as unknown. Never invent numbers.
6. **Prioritize** by value (how close to revenue), winnability (current position, competitors' strength, the site's authority on the topic) and effort. Pages already ranking 5-20 are usually the fastest wins.
7. **Cluster** related keywords that share intent into one page, and related pages into a topic hub with a pillar page.
8. **Map** each cluster to one URL (existing or new). The map prevents cannibalization.

## One page per intent

**Keyword cannibalization:** several pages of the same site compete for the same query and intent, so none ranks well. Signs: Search Console shows two or more URLs swapping for one query; near-identical titles; a blog post outranking the product page for a buying query.

Fix: pick the strongest URL, merge the useful content into it, 301 the others to it, and update internal links. If the pages serve different intents, sharpen their titles, headings and content so the difference is obvious, and link between them.

## Helpful content and E-E-A-T

Google's systems aim to reward content made for people. E-E-A-T (experience, expertise, authoritativeness, trust) is the lens its quality raters use; it is not a single score, and trust matters most.

Check each important page:
- **Purpose:** clear who it is for and what it helps them do. Would someone bookmark it or share it with a friend?
- **Experience:** evidence of first-hand use: original photos, measurements, tests, screenshots, case details, mistakes made.
- **Expertise:** the author is named, with a profile page stating relevant background; claims are specific and sourced. "YMYL" topics (health, money, legal, safety, news) need real credentials and review.
- **Originality:** adds something the top results don't (data, a method, a tool, a clear opinion). Rewriting the top ten results is commodity content.
- **Completeness without padding:** answers the question early, then covers what a reader needs next. No intros that restate the query, no filler to hit a word count.
- **Trust:** accurate, up to date, transparent about who runs the site, how to contact them, how products are reviewed or affiliate links earn money; secure checkout; clear returns and policies.
- **Readability:** short paragraphs, descriptive subheadings, lists and tables where they help, good contrast, no wall of ads.

Content made with AI is not banned; content made mainly to rank, at scale, without added value is. Review generated drafts for accuracy, specifics and voice. Strip generic phrasing ("in today's fast-paced world", "delve", "unlock", "it's important to note") and empty conclusions.

## Spam policies to stay clear of

Breaking these leads to lower rankings or manual actions. Watch for them in audits, including ones introduced by vendors or plugins:

- **Cloaking:** showing crawlers different content than users.
- **Doorway pages:** many near-identical pages for cities or keywords that funnel to one destination.
- **Scaled content abuse:** mass-producing pages (by AI, templates or spinning) mainly to rank.
- **Site reputation abuse:** a strong site hosting third-party content unrelated to its purpose (for example coupon or casino sections) to exploit its rankings.
- **Expired domain abuse:** buying a domain for its history to host unrelated low-value content.
- **Hidden text and links, keyword stuffing, sneaky redirects.**
- **Link spam:** buying or selling links that pass ranking signals, large-scale exchanges, links in widgets or footers of client sites. Paid and sponsored links need `rel="sponsored"`, user content `rel="ugc"`, untrusted links `rel="nofollow"`.
- **Thin affiliate pages** that copy merchant descriptions without adding value.
- **User-generated spam** in comments, forums and profiles; moderate and add `ugc`.
- **Malicious behavior:** malware, unwanted software, deceptive pages, and scripts that trap users (for example by manipulating the back button). Third-party ad scripts count too.
- **Misleading structured data** and **fake reviews**.

Check Search Console → Security & Manual actions during every audit.

## Programmatic pages

Templates that generate thousands of pages (locations, integrations, comparisons, glossary, product variants) can work or can be doorway pages. They work when each page has unique, useful data a searcher wants (real local inventory, actual integration docs, real prices and specs). They fail when only a city name or keyword changes.

Before launching: define what is unique per page, set a minimum of real data required to publish a page (otherwise `noindex` or don't generate it), launch a sample first and watch indexing, and link the pages from a real hierarchy, not only the sitemap.

## Internal linking

- Link from strong pages (home, popular guides, categories) to the pages that should rank.
- Anchor text says what the target is ("repotting guide for snake plants"), not "click here" or "read more". Vary it naturally.
- Link related articles to each other and up to their hub; hubs link to every member.
- Link to final URLs, not redirects or parameterized variants.
- Find orphans: URLs in the sitemap or analytics that no crawled page links to.
- Navigation and footer links count, but contextual links in body copy carry clearer meaning.
- Don't `nofollow` your own internal links.
- Breadcrumbs on every page below the home page.

## External links and authority

- Links from relevant, respected sites remain a strong signal. Earn them with things worth citing: original data, tools, expert commentary, genuinely useful guides, digital PR.
- Unlinked brand mentions, reviews and consistent profiles across the web help search engines (and AI systems) understand the entity.
- Link out to good sources where it helps the reader; it doesn't leak ranking value in any way worth worrying about.
- Don't buy links. Disavow only after a manual action or when you know of a paid or spam link history.

## Images and video

- Use real `<img>` elements (search engines don't index CSS background images) with descriptive file names (`snake-plant-root-bound.jpg`).
- `alt` text describes the image for someone who can't see it, in context. Decorative images get `alt=""`. No keyword lists.
- Place images near related text, with captions where useful; that text helps search understand them.
- Responsive `srcset`/`sizes`, modern formats (AVIF/WebP with fallbacks where needed), compression, explicit `width`/`height`, `loading="lazy"` below the fold only.
- Image sitemaps or `<img>` in HTML for important images; image license metadata if you sell or license them.
- Video: a dedicated watch page per important video, `VideoObject` markup, a thumbnail, a transcript or description, and a stable, crawlable video file or embed. Key moments with timestamps (`Clip` markup or chapters).

## Freshness

- Update content when the facts change, and show the real "last updated" date.
- Changing only the date (or the year in the title) without meaningful updates is misleading and doesn't help.
- Prune or merge outdated pages: improve them, redirect them to a better page, or remove them with 404/410 if nothing replaces them.

## AI search and answer engines

AI Overviews, AI Mode, ChatGPT search, Perplexity, Copilot and Claude increasingly answer queries directly and cite sources.

What actually matters:
- **Being indexed and snippet-eligible.** Google states its AI features use the same index and core ranking systems as Search, with no special markup or files required. Pages blocked with `nosnippet` or limited with `max-snippet` show less in AI features too.
- **Crawlable by each product's search crawler.** ChatGPT, Perplexity and Claude use their own crawlers and partly Bing's index. Check robots.txt per crawler and verify Bing Webmaster Tools coverage.
- **Server-rendered content,** because many AI crawlers don't run JavaScript.
- **Clear, quotable answers:** a direct answer near the top of a section, specific facts, numbers with sources, definitions, comparison tables, and descriptive headings. This is also just good writing.
- **Entity clarity:** consistent name, description and profiles across the site and the web; `Organization` and `Person` markup.
- **Original information** others don't have. AI answers cite sources that add something.

What doesn't (for Google): `llms.txt`, Markdown duplicates of pages, "AI-specific" schema, splitting content into tiny chunks, writing for bots. Other AI products may read `llms.txt`; add it only if a product the owner cares about documents using it. Measure AI visibility with Search Console's AI-related performance reporting where available and referral traffic from AI products in analytics. Don't promise citations.

## Quick wins

Usually the fastest gains on an established site:
1. Pages ranking 5-20 for valuable queries: sharpen title and heading for the query, answer it better and earlier, add internal links from strong pages, improve the snippet.
2. High-impression, low-click pages: rewrite titles and descriptions to match intent; fix titles Google keeps rewriting.
3. Cannibalizing pages: merge and redirect.
4. Important pages buried deep or orphaned: link them from hubs and navigation.
5. Old posts with links but outdated content: refresh properly.
6. Broken internal links and redirect chains: point links at final URLs.
