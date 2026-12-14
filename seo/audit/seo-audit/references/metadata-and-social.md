# Titles, descriptions, headings and social metadata

## Contents
- [Title tags](#title-tags)
- [Meta descriptions](#meta-descriptions)
- [Headings](#headings)
- [The rest of the head](#the-rest-of-the-head)
- [Open Graph](#open-graph)
- [Twitter / X cards](#twitter--x-cards)
- [Favicons and site name](#favicons-and-site-name)
- [Bulk metadata audit](#bulk-metadata-audit)

## Title tags

The `<title>` is the strongest on-page signal you fully control, and the main source of the blue link in results. Google can rewrite it from the main heading, prominent text, anchor text or `og:title` when it judges the title inaccurate, stuffed, boilerplate, or too long.

Write it:
- unique per page, describing that page;
- with the main topic or keyword near the start, in natural words;
- with the brand at the end (`Repotting a Snake Plant | Example Plants`) unless the page is the home page or brand pages;
- around 50 to 60 characters as a rough guide only. Google truncates by pixel width on the device; a slightly longer accurate title beats a short vague one.

Avoid:
- the same title on many pages ("Home", "Products", the site name only);
- keyword lists ("Plants, Buy Plants, Cheap Plants, Plants Online");
- brand repeated twice from a template plus a page title that already includes it;
- titles that don't match the page's main heading or content (a common cause of rewrites);
- dates or years that go stale ("Best X in 2024" in December 2026).

Title patterns by page type:

| Page | Pattern |
| --- | --- |
| Home | Brand - what it is or does |
| Category | Category name (plural, as people search it) - qualifier \| Brand |
| Product | Product name, key attribute (model, size, color) \| Brand |
| Article / guide | The question or task it answers \| Brand |
| Location | Service in City \| Brand |
| Comparison | X vs Y: the deciding difference \| Brand |

When Google rewrites titles widely or a page has a low click-through rate at a good position, compare the title with the main heading and the query it ranks for (Search Console → Performance → filter by page → Queries).

## Meta descriptions

Not a ranking factor, but often the snippet, so it drives clicks.

- Unique per page, summarizing what the page offers and why to click; specific facts beat adjectives.
- Roughly 120 to 160 characters as a guide; Google cuts by width and often builds its own snippet from page text that better matches the query.
- Don't duplicate one description across a template. A missing description is better than a duplicated generic one.
- Snippet length can be limited with `max-snippet` and parts of the page excluded with `data-nosnippet`.

## Headings

- One clear main heading (`<h1>`) that says what the page is, close to the title in meaning. More than one `<h1>` is valid HTML and not a penalty, but usually a sign of a template mistake.
- `<h2>`-`<h6>` describe sections in order, without skipping levels for styling. Use CSS for size, not heading levels.
- Headings are real text, not images of text.
- Logos and site names are not page headings on inner pages.

## The rest of the head

```html
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Repotting a Snake Plant | Example Plants</title>
  <meta name="description" content="When to repot, which soil and pot size to use, and how to split a crowded snake plant without damaging the roots.">
  <link rel="canonical" href="https://www.example.com/guides/repot-snake-plant">
  <link rel="alternate" hreflang="en" href="https://www.example.com/guides/repot-snake-plant">
  <link rel="alternate" hreflang="de" href="https://www.example.com/de/ratgeber/bogenhanf-umtopfen">
  <link rel="alternate" hreflang="x-default" href="https://www.example.com/guides/repot-snake-plant">
  <meta property="og:...">  <!-- see below -->
  <script type="application/ld+json">...</script>
</head>
```

- `charset` first; `lang` matches the content language.
- Robots meta only when you need something other than the default (`index, follow` is the default; you don't need to state it).
- Meta keywords: ignored by Google and Bing for ranking. Remove or ignore.
- Invalid elements in `<head>` (a `<div>`, an `<img>` or a third-party script that writes body markup) can make parsers end the head early, so tags after it, like `canonical` and `hreflang`, are ignored. Keep metadata near the top and validate the head.

## Open Graph

Controls the preview card on Facebook, LinkedIn, Slack, WhatsApp, iMessage, Discord and many others. These bots usually don't run JavaScript, so tags must be in the server HTML.

```html
<meta property="og:type" content="article">
<meta property="og:url" content="https://www.example.com/guides/repot-snake-plant">
<meta property="og:title" content="Repotting a snake plant without killing it">
<meta property="og:description" content="Soil, pot size, timing and how to divide a crowded plant.">
<meta property="og:image" content="https://www.example.com/og/repot-snake-plant.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="Snake plant being lifted out of a terracotta pot">
<meta property="og:site_name" content="Example Plants">
<meta property="og:locale" content="en_US">
```

- `og:url` equals the canonical URL.
- `og:image` is an **absolute HTTPS URL** that returns 200 publicly (no auth, no bot challenge), ideally 1200 × 630 px (1.91:1), under a few MB, PNG or JPEG. Keep important content away from the edges; some platforms crop to a square.
- Platforms cache previews. After fixing, refresh with each platform's debugger or change the image URL.
- `og:title` can be friendlier than the `<title>` (no brand suffix needed); keep it accurate.
- Article pages can add `article:published_time`, `article:modified_time`, `article:author`.

## Twitter / X cards

```html
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:site" content="@exampleplants">
```

X falls back to Open Graph for title, description and image when its own tags are missing, so `twitter:card` is often all you need. Use `summary` for a small square image.

## Favicons and site name

- Google shows a favicon and a site name next to results. Provide a square favicon (a multiple of 48 × 48 px, or SVG), crawlable and stable: `<link rel="icon" href="/favicon.svg">`.
- Site name comes from the home page: `WebSite` structured data with `name` (and `alternateName`), plus a consistent `og:site_name` and home page title.

## Bulk metadata audit

Crawl or read every template and build a table:

| URL | Template | Title (length) | H1 | Description (length) | Canonical | Robots | og:image status | Issue |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |

Flag: missing, duplicate across URLs, identical to another field, over or under length guides, title and H1 about different things, canonical not equal to the URL or `og:url`, `og:image` not absolute or not 200. Fix templates first, then individual pages.
