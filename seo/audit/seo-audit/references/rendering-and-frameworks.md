# Rendering, JavaScript and frameworks

How search engines handle JavaScript, how to pick a rendering mode, and how to get SEO right in Next.js and other frameworks.

## Contents
- [How Google renders](#how-google-renders)
- [Rendering modes compared](#rendering-modes-compared)
- [JavaScript SEO rules](#javascript-seo-rules)
- [Raw vs rendered check](#raw-vs-rendered-check)
- [Next.js App Router](#nextjs-app-router)
- [Next.js Pages Router](#nextjs-pages-router)
- [Other frameworks](#other-frameworks)

## How Google renders

1. Googlebot fetches the URL (if robots.txt allows) and reads the raw HTML: links, status code, robots meta, canonical.
2. Pages that return 200 and aren't `noindex` are queued for rendering in an up-to-date headless Chromium.
3. The rendered HTML is parsed again for content and links, then indexed.

Consequences:
- Rendering can be delayed, and it can fail on slow APIs, blocked resources or errors. Server-rendered content is indexed sooner and more reliably.
- If the raw HTML says `noindex`, Google may skip rendering entirely, so JavaScript can't undo it.
- Google's renderer caches resources aggressively and may ignore your cache headers. Use content-hashed file names so new deployments get new URLs.
- Many other crawlers do **not** run JavaScript, or run it rarely: most social preview bots (Facebook, LinkedIn, Slack, X, iMessage), many AI crawlers and some search engines. For them, only server-sent HTML exists.
- The renderer doesn't click, scroll, hover, or keep state across page loads. Content that appears only after interaction, or only in `localStorage`/cookies, may not be seen.
- Content in the shadow DOM is flattened and can be indexed if it renders.

## Rendering modes compared

| Mode | Content in raw HTML | SEO fit | Watch for |
| --- | --- | --- | --- |
| Static generation (SSG) | Yes | Best for stable pages | Stale content; rebuild or revalidate on change |
| Incremental / on-demand revalidation (ISR) | Yes | Best for large catalogs | Cached error pages; stale canonical or price |
| Server-side rendering (SSR) | Yes | Good for fresh or personalized data | Slow TTFB; errors returning 200 |
| Streaming SSR | Yes, in chunks | Good | Metadata or status code decided after streaming starts |
| Client-side rendering (SPA) | No (empty shell) | Weak | Everything in "JavaScript SEO rules" below |
| Dynamic rendering (separate HTML for bots) | For bots only | Legacy workaround; Google no longer recommends it | Divergence from user content looks like cloaking |
| Prerendering service | For bots | Workaround | Same as dynamic rendering |

Pick SSG/ISR/SSR for any page that should rank. Keep client-only rendering for logged-in app screens.

## JavaScript SEO rules

- **Links:** real `<a href="/path">` elements. Not `<div onClick>`, not `<button>`, not `href="javascript:..."`, not `#/route`. Use the History API for routing.
- **Status codes:** an SPA route that doesn't exist must still produce a 404. Either render it on the server with a 404 status, or redirect in JavaScript to a URL that returns 404, or add `<meta name="robots" content="noindex">` with JavaScript as a last resort.
- **Metadata:** title, description, canonical, robots and hreflang belong in the server response. If JavaScript must change them, the result must match what the server sent (one canonical, same value), or the server sends none.
- **Content:** the main text, product data and internal links are in the HTML or render without interaction. Tabs and accordions are fine if the content is in the DOM on load.
- **Lazy loading:** use native `loading="lazy"` for below-the-fold images or IntersectionObserver; never lazy-load the main content or the LCP image; don't rely on scroll events.
- **Errors:** an API failure during server rendering must not produce a 200 page with an empty body or "Something went wrong". Return 5xx (or 503) so the crawler retries, and don't cache it.
- **Hydration mismatches** that remove or swap content after load confuse both users and crawlers; fix them.
- **Personalization and A/B tests:** crawlers see the default variant. Don't test titles or canonicals with client-side scripts; never serve crawlers different content from users.
- **Consent banners and interstitials:** don't block the HTML content behind them; overlay is fine, removing the content from the DOM is not.

## Raw vs rendered check

```bash
# raw HTML as a crawler sees it before JavaScript
curl -sL -A "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)" https://example.com/page > raw.html
grep -c "<a " raw.html                     # links present?
grep -o '<title>[^<]*' raw.html            # title present?
grep -io '<link[^>]*rel="canonical"[^>]*>' raw.html
```

Then compare with the rendered DOM: a headless browser (`npx playwright` or Chrome DevTools "Elements" after load), the Rich Results Test (shows rendered HTML and a screenshot), or Search Console URL Inspection → "View tested page". Anything only present after render depends on JavaScript. A different user agent shouldn't change the content; if it does, investigate cloaking or bot rules.

## Next.js App Router

Next.js exports metadata from `layout` and `page` files and renders it into the `<head>`. Most Next.js SEO bugs come from a wrong `metadataBase`, missing per-page metadata, or status codes.

**Metadata**

```tsx
// app/layout.tsx
import type { Metadata } from 'next'

export const metadata: Metadata = {
  metadataBase: new URL(process.env.NEXT_PUBLIC_SITE_URL ?? 'https://www.example.com'),
  title: { default: 'Example Plants', template: '%s | Example Plants' },
  description: 'Care guides and supplies for houseplants.',
  openGraph: { siteName: 'Example Plants', type: 'website' },
}
```

```tsx
// app/guides/[slug]/page.tsx
import type { Metadata } from 'next'
import { notFound } from 'next/navigation'

type Props = { params: Promise<{ slug: string }> }

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { slug } = await params
  const guide = await getGuide(slug)            // cached fetch, shared with the page
  if (!guide) return {}
  return {
    title: guide.title,                          // becomes "Title | Example Plants"
    description: guide.summary,
    alternates: { canonical: `/guides/${slug}` },
    openGraph: { title: guide.title, description: guide.summary, type: 'article',
                 images: [{ url: guide.image, width: 1200, height: 630, alt: guide.imageAlt }] },
  }
}

export default async function Page({ params }: Props) {
  const { slug } = await params
  const guide = await getGuide(slug)
  if (!guide) notFound()                         // real 404
  return <article>{/* ... */}</article>
}
```

Points to check (APIs differ between versions; read the version in `package.json` and its docs before using one):

- **`metadataBase`** turns relative canonical, Open Graph and alternate URLs into absolute ones. Set it once in the root layout from the production origin. If it is unset or comes from an environment variable that is missing in production, canonicals and `og:image` point to `localhost` or a preview host.
- **`title.template`** applies to child segments only; `title.default` is required with it; `title.absolute` skips it. A page that repeats the brand in its own title produces "Brand | Brand".
- **`alternates.canonical`** must be set per page (usually the page's own path). A canonical in the root layout is inherited by every page, which canonicalizes the whole site to one URL.
- **`alternates.languages`** produces hreflang links, including `x-default`.
- **`robots`** in metadata emits the robots meta tag. Use it per segment for `noindex`, never in the root layout by accident.
- **Streaming metadata:** newer versions can stream `generateMetadata` results after the first bytes for browsers. For bots detected as HTML-limited (configurable with `htmlLimitedBots`), Next.js waits so metadata lands in `<head>`. Check that the crawlers you care about get metadata in the raw HTML.
- **Status codes:** `notFound()` returns 404 with `not-found.tsx`. `redirect()` is temporary (307) by default; use `permanentRedirect()` (308) for moved content. Redirects in `next.config` use `permanent: true` for 308. Redirects in middleware/proxy must set the status explicitly.
- **File conventions:** `app/robots.ts` and `app/sitemap.ts` generate the files; `generateSitemaps` splits large sitemaps; `opengraph-image` and `twitter-image` files (or route handlers with `ImageResponse`) generate share images; `icon` and `apple-icon` for favicons.
- **Errors:** an `error.tsx` boundary renders with a 200 status in some cases once streaming has started. Don't let data-fetching failures fall through to a "not found" message on a 200 page; call `notFound()` or throw before rendering.
- **Search params:** reading `searchParams` makes a page dynamic. Pages that differ only by tracking or sort parameters still need a canonical without them.
- **`trailingSlash`** in `next.config` decides one style; links, canonicals and sitemaps must use the same style.
- **Middleware/proxy locale or geo redirects** can hide pages from crawlers that come from one country. Prefer locale prefixes in URLs and a suggestion banner.
- **Images:** `next/image` sets dimensions and lazy loading. Mark the LCP image for eager, high-priority loading (the prop name has changed across versions; check the docs for yours), and keep meaningful `alt` text.
- **Preview deployments** on hosting platforms usually send `X-Robots-Tag: noindex`, but custom domains pointed at previews may not. Check.
- **JSON-LD:** render a `<script type="application/ld+json">` in the page component with `JSON.stringify(data).replace(/</g, '\\u003c')` to avoid breaking out of the script tag with user content.

## Next.js Pages Router

- Metadata through `next/head` in each page, or a shared SEO component that every page uses. Check for duplicate tags when both a layout and a page add them; use the `key` prop so later tags replace earlier ones.
- Data for SEO pages through `getStaticProps` (with `revalidate`) or `getServerSideProps`; return `{ notFound: true }` for 404 and `{ redirect: { destination, permanent: true } }` for moves.
- Avoid `useEffect`-only data fetching on pages that should rank.

## Other frameworks

- **React SPA (Vite, CRA):** move public, rankable pages to a framework with SSR/SSG (Next.js, Remix/React Router framework mode, Astro), or prerender them at build time. Keep the SPA for the logged-in app. A `react-helmet` title is not enough on its own.
- **Nuxt (Vue):** `useHead`/`useSeoMeta` with SSR on; `routeRules` for prerendering and redirects; `createError({ statusCode: 404 })` for missing pages.
- **Remix / React Router framework mode:** `meta` export per route; `throw new Response(null, { status: 404 })` in loaders; `redirect(url, 301)`.
- **Astro, Eleventy, Hugo:** static by default, so usually healthy; check generated sitemaps, canonicals and trailing-slash settings.
- **SvelteKit:** `<svelte:head>`; `error(404)` in load; prerender rankable routes.
- **Angular:** use SSR/hydration (Angular Universal / `@angular/ssr`) for public pages; `Title` and `Meta` services; set status via the response in server rendering.
- **WordPress and other CMSs:** one SEO plugin at a time (two plugins produce duplicate canonicals and schema); check that "Discourage search engines" is off in production; watch attachment pages, tag archives and author archives for thin duplicates.
- **Shopify:** duplicate product paths (`/collections/x/products/y` vs `/products/y`) are canonicalized by the theme; keep internal links to `/products/y`. Check that theme code didn't remove the canonical tag, and that apps don't inject duplicate JSON-LD.
