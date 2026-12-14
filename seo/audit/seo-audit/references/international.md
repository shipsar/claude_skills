# International and multilingual SEO

For sites in more than one language or for more than one country. Most problems here make a whole locale disappear from search, or show users the wrong one.

## Contents
- [Choose a URL structure](#choose-a-url-structure)
- [hreflang](#hreflang)
- [Canonicals and hreflang together](#canonicals-and-hreflang-together)
- [Sitemaps with hreflang](#sitemaps-with-hreflang)
- [Redirects and language detection](#redirects-and-language-detection)
- [Content quality across locales](#content-quality-across-locales)
- [Other search engines](#other-search-engines)
- [Checklist](#checklist)

## Choose a URL structure

| Structure | Example | Good for | Cost |
| --- | --- | --- | --- |
| Country domains | `example.de` | Strong country targeting | Separate domains to build and maintain |
| Subfolders | `example.com/de/` | Most sites; shares one domain's strength | Country signal needs hreflang |
| Subdomains | `de.example.com` | Separate teams or infrastructure | Treated more like separate sites |
| Parameters | `example.com?lang=de` | Avoid | Easy to lose, hard to target |

Each language or country version needs its own **URL**. Serving different languages at the same URL based on cookies, `Accept-Language` or IP means crawlers (which mostly crawl from the US without a language header) see only one version.

## hreflang

Tells search engines which URLs are language or regional alternatives of each other, so they show the right one. It does not make a page rank, and it does not stop Google from consolidating near-identical pages.

```html
<link rel="alternate" hreflang="en-US" href="https://www.example.com/us/pricing">
<link rel="alternate" hreflang="en-GB" href="https://www.example.com/uk/pricing">
<link rel="alternate" hreflang="de" href="https://www.example.com/de/preise">
<link rel="alternate" hreflang="x-default" href="https://www.example.com/pricing">
```

Rules:
- **Every version lists every version, including itself.** The set on each page is identical.
- **Return links:** if A lists B, B must list A. One-way annotations may be ignored.
- **Codes:** language in ISO 639-1 (`en`, `de`, `pt`), optional region in ISO 3166-1 alpha-2 (`en-GB`, `pt-BR`), optional script (`zh-Hant`). Region alone is invalid (`hreflang="uk"` means Ukrainian, not the United Kingdom). `en-UK` is invalid; it's `en-GB`. `es-419` (Latin America) isn't supported by Google.
- **URLs:** absolute, final, 200, indexable, canonical. Not redirects, not `noindex`, not blocked.
- **`x-default`:** recommended fallback for users who match no listed version (often a language picker or the global page). Useful, not mandatory; its absence doesn't invalidate the rest.
- **Placement:** in the HTML `<head>`, in HTTP `Link` headers (for PDFs), or in the XML sitemap. Use one method; if two methods disagree for the same language, Google may drop that pair.
- Language-only and language-region versions can coexist (`de` as the general German page, `de-AT` for Austria).

For very large sites with many locales, sitemap hreflang avoids adding kilobytes to every page's HTML.

## Canonicals and hreflang together

- Each language version **canonicalizes to itself**. Pointing the German page's canonical to the English page tells Google the German page is a duplicate, and its hreflang is then ignored.
- The canonical URL must be one of the URLs in the hreflang set.
- Same-language regional pages that are truly identical (`en-US` and `en-CA` with the same text and prices) may be folded together by Google even with hreflang. Make them meaningfully different (currency, prices, shipping, spelling, contact details) or pick one canonical for both and keep the hreflang cluster consistent with that choice.
- Paginated and filtered pages follow the same rules per locale.

## Sitemaps with hreflang

```xml
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"
        xmlns:xhtml="http://www.w3.org/1999/xhtml">
  <url>
    <loc>https://www.example.com/us/pricing</loc>
    <xhtml:link rel="alternate" hreflang="en-US" href="https://www.example.com/us/pricing"/>
    <xhtml:link rel="alternate" hreflang="de" href="https://www.example.com/de/preise"/>
    <xhtml:link rel="alternate" hreflang="x-default" href="https://www.example.com/pricing"/>
  </url>
  <url>
    <loc>https://www.example.com/de/preise</loc>
    <xhtml:link rel="alternate" hreflang="en-US" href="https://www.example.com/us/pricing"/>
    <xhtml:link rel="alternate" hreflang="de" href="https://www.example.com/de/preise"/>
    <xhtml:link rel="alternate" hreflang="x-default" href="https://www.example.com/pricing"/>
  </url>
</urlset>
```

Every `<url>` repeats the full set. `xhtml:link` entries don't count toward the 50,000-URL limit, but they count toward the file size.

## Redirects and language detection

- Never force-redirect by IP or browser language without a way back. Googlebot mostly crawls from the US; a forced redirect hides every other locale from it.
- Better: serve the URL requested, and show a dismissible banner ("View this page in German?"). If you redirect at all, do it only from a neutral root (`/` → `/de/`), with a 302, and keep every locale URL directly reachable.
- Remember the user's choice in a cookie, but never let the cookie change what a locale URL serves.
- Language switchers link to the **equivalent** page in each language, not the home page.

## Content quality across locales

- Translate the main content, not just navigation and buttons. A page with an English body under German chrome is a duplicate with a misleading `lang`.
- Machine translation without review can count as low-quality or scaled content. Have important pages reviewed by fluent speakers.
- Localize what matters for the country: currency, prices, units, dates, phone numbers, addresses, legal text, examples, and keywords (people in each country search with their own words, which may not be the literal translation).
- Thin or untranslated locale pages can lower the perceived quality of the site. Don't launch a locale until its key pages are complete; `noindex` unfinished ones.
- Set `<html lang>` correctly on each version, and keep titles, descriptions, `alt` text and structured data in the page language.

## Other search engines

- Bing treats hreflang as a weak signal and relies more on `<html lang>`, the `content-language` meta tag or header, country domains and location signals. Set `lang` correctly everywhere.
- Yandex supports hreflang. Baidu prefers a separate `.cn` site with Chinese hosting for China.

## Checklist

- [ ] Each locale has its own crawlable URL; no locale is served only by cookies or IP.
- [ ] hreflang sets are complete, identical on every member, self-referencing and reciprocal.
- [ ] Codes are valid (`en-GB` not `en-UK`; no region-only codes).
- [ ] Every hreflang URL returns 200, is indexable and is its own canonical.
- [ ] Only one hreflang method is used, or methods agree.
- [ ] `x-default` points at a sensible fallback (recommended).
- [ ] No forced geo or language redirects on locale URLs; language switcher links to equivalents.
- [ ] Main content is translated and localized; unfinished locales are `noindex`.
- [ ] `<html lang>` matches each page's language.
- [ ] Sitemaps include each locale (with alternates if using sitemap hreflang).
- [ ] Search Console shows each locale's pages indexed; check performance by country.
