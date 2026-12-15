# Structured data

Structured data helps search engines understand a page and makes it eligible for some rich results. It is not a ranking boost on its own, and eligibility is not a guarantee of display.

Status below was checked against Google's search gallery on 14 December 2026. Google adds and retires features often: re-check the gallery and the feature's own page before promising a rich result.

## Contents
- [Rules](#rules)
- [Which types still do something in Google](#which-types-still-do-something-in-google)
- [Retired or never-recommend](#retired-or-never-recommend)
- [Templates](#templates)
- [Validation](#validation)
- [Common mistakes](#common-mistakes)

## Rules

- Use **JSON-LD** in a `<script type="application/ld+json">` block. Microdata and RDFa work, but JSON-LD is easier to maintain.
- Mark up only what users can see on the page, and keep the values identical (price, rating, author, dates, availability).
- Use the most specific type that fits, and include every **required** property of the Google feature you target; add recommended ones when you have real data.
- Absolute URLs, ISO 8601 dates with time zone (`2026-11-03T09:00:00+01:00`), `"@context": "https://schema.org"`.
- One consistent entity per thing. Give site-wide entities a stable `@id` (`https://www.example.com/#organization`) and reference it from other blocks instead of repeating it.
- No placeholder values (`[Business name]`, `0`, `"N/A"`), no fake reviews or ratings, no ratings a business writes about itself (self-serving reviews on `LocalBusiness`/`Organization` aren't eligible).
- Structured data that misleads can get a manual action that removes rich results for the whole site.
- JSON-LD added by JavaScript works for Google but not for crawlers that don't render. Server-render it when possible.
- Escape `<` in embedded JSON (`<`) when it contains user or CMS content.

## Which types still do something in Google

Features currently in Google's gallery, grouped by who uses them:

| Site type | Types worth adding | Notes |
| --- | --- | --- |
| Every site | `Organization` (home or about page), `WebSite` (home page, for site name), `BreadcrumbList` | Breadcrumb rich results show on desktop; mobile results show the domain instead |
| Publishers, blogs | `Article` / `NewsArticle` / `BlogPosting`, `ProfilePage` for author pages, `VideoObject`, paywalled-content markup | `author` as `Person` with a `url` to a real profile page |
| E-commerce | `Product` with `Offer` (merchant listings, product snippets), `ProductGroup` for variants, `MerchantReturnPolicy` and shipping details, `Review` / `AggregateRating` from real customers | Also feed Google Merchant Center; it often matters more than markup |
| Local business | `LocalBusiness` subtype (`Dentist`, `Restaurant`, ...) with address, geo, hours, phone | Must match the Google Business Profile |
| Software | `SoftwareApplication` (with `offers` and real ratings) | |
| Events | `Event` | Only public events at a physical location are eligible |
| Jobs | `JobPosting` | Remove or expire filled jobs quickly |
| Recipes | `Recipe` | |
| Education | `Course` list, Education Q&A (flashcards), math solver | |
| Communities | `DiscussionForumPosting`, `QAPage` | `QAPage` is for one question with user answers, not a company FAQ |
| Others in the gallery | `Dataset` (feeds Dataset Search), employer aggregate rating, image metadata (license info), movie carousels, `Speakable` (beta), vacation rental | Niche; add only when it applies |

Types that have no Google rich result can still describe entities clearly for other engines and knowledge graphs (`Person`, `Service`, `Place`, `WebPage`). Add them when they're accurate and cheap to maintain; don't sell them as ranking work.

## Retired or never-recommend

| Type or feature | Status |
| --- | --- |
| `FAQPage` rich results | Retired for all sites on 7 May 2026 (limited to government and health sites since August 2023). Existing markup is harmless; don't add it for Google, and don't call its absence a defect |
| `HowTo` rich results | Removed in 2023 |
| Sitelinks search box (`WebSite` + `SearchAction`) | Removed in November 2024; the markup does nothing in Google |
| Course info, Claim review, Estimated salary, Learning video, Special announcement, Vehicle listing, Practice problem | Rich results retired in Google's 2025 simplifications (claim review markup still feeds Fact Check Explorer; dataset markup still feeds Dataset Search). Check current docs before using |
| `rel="prev"/"next"` | Not structured data, but often bundled with it; not used by Google since 2019 |

## Templates

Write these with real values from the page; drop properties you don't have rather than inventing them.

**Organization** (home or about page)
```json
{
  "@context": "https://schema.org",
  "@type": "Organization",
  "@id": "https://www.example.com/#organization",
  "name": "Example Plants",
  "url": "https://www.example.com/",
  "logo": "https://www.example.com/logo-512.png",
  "sameAs": ["https://www.linkedin.com/company/example-plants", "https://www.instagram.com/exampleplants"],
  "contactPoint": { "@type": "ContactPoint", "contactType": "customer support", "email": "help@example.com" }
}
```

**WebSite** (home page only)
```json
{
  "@context": "https://schema.org",
  "@type": "WebSite",
  "@id": "https://www.example.com/#website",
  "name": "Example Plants",
  "alternateName": "ExamplePlants",
  "url": "https://www.example.com/",
  "publisher": { "@id": "https://www.example.com/#organization" }
}
```

**Article**
```json
{
  "@context": "https://schema.org",
  "@type": "Article",
  "headline": "Repotting a snake plant without killing it",
  "image": ["https://www.example.com/img/repot-16x9.jpg", "https://www.example.com/img/repot-1x1.jpg"],
  "datePublished": "2026-03-02T08:00:00+00:00",
  "dateModified": "2026-11-03T09:30:00+00:00",
  "author": [{ "@type": "Person", "name": "Dana Park", "url": "https://www.example.com/authors/dana-park" }],
  "publisher": { "@id": "https://www.example.com/#organization" }
}
```

**Product with offer**
```json
{
  "@context": "https://schema.org",
  "@type": "Product",
  "name": "Terracotta pot, 20 cm",
  "image": ["https://www.example.com/img/pot-20.jpg"],
  "description": "Unglazed terracotta pot with drainage hole and saucer.",
  "sku": "TP-20",
  "brand": { "@type": "Brand", "name": "Example Plants" },
  "offers": {
    "@type": "Offer",
    "url": "https://www.example.com/products/terracotta-pot-20",
    "priceCurrency": "EUR",
    "price": "14.90",
    "availability": "https://schema.org/InStock",
    "itemCondition": "https://schema.org/NewCondition"
  },
  "aggregateRating": { "@type": "AggregateRating", "ratingValue": "4.7", "reviewCount": "132" }
}
```

**BreadcrumbList**
```json
{
  "@context": "https://schema.org",
  "@type": "BreadcrumbList",
  "itemListElement": [
    { "@type": "ListItem", "position": 1, "name": "Guides", "item": "https://www.example.com/guides" },
    { "@type": "ListItem", "position": 2, "name": "Snake plants", "item": "https://www.example.com/guides/snake-plants" },
    { "@type": "ListItem", "position": 3, "name": "Repotting" }
  ]
}
```

**LocalBusiness**: see `local-and-apps.md`.

## Validation

1. **Rich Results Test** (search.google.com/test/rich-results): renders JavaScript, shows which Google features the page is eligible for, and the errors that block them.
2. **Schema Markup Validator** (validator.schema.org): checks general schema.org syntax, including types Google doesn't use.
3. **Search Console** enhancement reports: errors across all pages of a template, and whether fixes were picked up.

Because `curl` and simple fetchers can't see JSON-LD injected by JavaScript (tag managers, CMS plugins, client components), always confirm in a rendered view before reporting markup as missing.

## Common mistakes

- Markup for content that isn't on the page (a rating with no visible reviews; an FAQ with hidden answers).
- Price, availability or rating in JSON-LD that differs from the visible page, often because one is cached.
- Two plugins or a theme and an app both emitting `Product` or `Organization`, with conflicting values.
- `Organization` with a different name or logo on every page.
- Relative URLs, missing `@context`, `http://schema.org`, trailing commas or unescaped quotes making the JSON invalid.
- `Review` markup on a business's own testimonials page.
- Dates without time zones, or `dateModified` bumped on every deploy without real changes.
- Using retired types for a rich result that no longer exists.
