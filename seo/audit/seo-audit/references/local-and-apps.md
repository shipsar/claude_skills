# Local SEO, app deep links and app store listings

## Contents
- [Local SEO](#local-seo)
- [Location pages](#location-pages)
- [LocalBusiness markup](#localbusiness-markup)
- [Reviews](#reviews)
- [Apps with a website: deep links](#apps-with-a-website-deep-links)
- [App banners and interstitials](#app-banners-and-interstitials)
- [App store optimization](#app-store-optimization)

## Local SEO

For businesses that serve customers at a location or in an area. The map pack is ranked mostly on **relevance** (does the business match the search), **distance** (from the searcher or the named place) and **prominence** (reviews, links, mentions, overall reputation).

**Google Business Profile** (and Apple Business Connect, Bing Places)
- Claimed and verified, one profile per real location. No profiles for virtual offices or co-working addresses without staffed presence.
- Business name is the real name, without added keywords or cities (stuffing names is a common reason for suspension and is reportable by competitors).
- The most specific primary category, plus accurate secondary ones.
- Address shown for storefronts; hidden for service-area businesses, with service areas listed.
- Hours (including holiday hours), phone, website link to the matching location page (with UTM tags if you want to measure it), services or products, real photos, attributes.
- Posts and Q&A kept current; respond to reviews.

**NAP consistency:** the business name, address and phone number are identical across the website, the profiles, major directories and data aggregators for that country, and industry sites. Inconsistencies (old addresses, tracking phone numbers, abbreviations) weaken trust. Fix the biggest directories first.

**Local relevance on the site:** a page per location with real local information, the location named in titles and headings naturally, an embedded map or directions, and local links (sponsorships, local press, partners).

## Location pages

- One page per real location, linked from a locations hub and from the matching profile.
- Unique content: address, hours, phone, staff, photos of that place, services offered there, parking and access, local reviews, nearby areas served. Not a template with the city name swapped (that is a doorway page).
- Service-area pages for cities you don't have an office in need genuinely local substance (projects done there, local regulations, prices); otherwise keep them few or combine them.
- Indexable, in the sitemap, with `LocalBusiness` markup.

## LocalBusiness markup

Use the most specific subtype (`Dentist`, `Plumber`, `Restaurant`, `Store`, ...). Values must match the profile and the page.

```json
{
  "@context": "https://schema.org",
  "@type": "Florist",
  "@id": "https://www.example.com/locations/berlin-mitte#business",
  "name": "Example Plants Berlin Mitte",
  "url": "https://www.example.com/locations/berlin-mitte",
  "image": "https://www.example.com/img/berlin-shop.jpg",
  "telephone": "+49 30 1234567",
  "address": {
    "@type": "PostalAddress",
    "streetAddress": "Beispielstraße 12",
    "addressLocality": "Berlin",
    "postalCode": "10115",
    "addressCountry": "DE"
  },
  "geo": { "@type": "GeoCoordinates", "latitude": 52.5321, "longitude": 13.3849 },
  "openingHoursSpecification": [
    { "@type": "OpeningHoursSpecification", "dayOfWeek": ["Monday","Tuesday","Wednesday","Thursday","Friday"], "opens": "09:00", "closes": "19:00" },
    { "@type": "OpeningHoursSpecification", "dayOfWeek": "Saturday", "opens": "10:00", "closes": "16:00" }
  ],
  "parentOrganization": { "@id": "https://www.example.com/#organization" }
}
```

Multi-location brands: one block per location page, each with its own `@id`, all pointing to the parent organization.

## Reviews

- Ask every customer, in a consistent way; don't select only happy ones ("review gating") and don't pay or reward for reviews unless the platform allows it and it's disclosed.
- Reply to reviews, especially negative ones, briefly and factually.
- Never post fake reviews or remove real ones by pressure; platforms and regulators act on both.
- Showing reviews on your site is fine; `Review` markup about your own business on your own site isn't eligible for review stars.

## Apps with a website: deep links

When a product has both a website and a mobile app, search results link to **web pages**. Deep links make those links open the app when it is installed. Rankings still come from the web pages, so they must be complete and indexable on their own.

**iOS Universal Links**
- Host `apple-app-site-association` (no file extension) at `https://<domain>/.well-known/apple-app-site-association`, served over HTTPS with status 200, `application/json` content type, and **no redirects**.
- It lists the app IDs and the path patterns (`components`) the app handles. Add the `applinks:<domain>` entitlement in the app.
- Apple's CDN caches the file; changes can take time. Test on a device by long-pressing a link in Notes or Messages.
- Common failures: the file redirects (www to apex, or to a login), wrong content type, wrong team or bundle ID, a subdomain not listed in the entitlement, a bot protection challenge on `/.well-known/`.

**Android App Links**
- Host `assetlinks.json` at `https://<domain>/.well-known/assetlinks.json` with the package name and the SHA-256 fingerprint of the **release** signing certificate (with Play App Signing, the key from the Play Console, not the upload key).
- Intent filters in the manifest with `android:autoVerify="true"` for each host.
- Verify with `adb shell pm get-app-links <package>` or the Play Console deep links report.
- Common failures: debug or upload key fingerprint instead of the Play signing key; a redirect or non-200 on the file; a host missing from the manifest.

**Both**
- Every app route that matters has an equivalent web URL with the same content, so links work for people without the app and pages can rank.
- Exclude paths the app doesn't handle (checkout on web only, admin, marketing pages) so they keep opening in the browser.
- Keep `/.well-known/` reachable by everyone: no auth, no geo or bot blocking, no rewrites to HTML.
- Custom URL schemes (`myapp://`) aren't indexable and shouldn't appear in public links.

## App banners and interstitials

- Use a small banner for "Open in app" prompts: Apple's Smart App Banner (`<meta name="apple-itunes-app" content="app-id=123456789, app-argument=https://www.example.com/current/path">`) or a slim custom banner.
- Full-screen app install interstitials that cover content on arrival from search hurt rankings and users.

## App store optimization

App stores are search engines of their own. Briefly:

- **Apple App Store:** the app name (30 characters) and subtitle (30) are the strongest text signals; the hidden keyword field (100 characters, comma-separated, no spaces needed, don't repeat words from the name) adds terms. The long description isn't used for search ranking on iOS. Localize metadata per storefront.
- **Google Play:** title (30 characters), short description (80) and the full description (up to 4,000) are all indexed; write naturally, without stuffing.
- **Both:** screenshots and preview video drive conversion (the first two or three screenshots matter most); ratings, review replies, download velocity and retention influence ranking; update regularly; A/B test with product page optimization (iOS) and store listing experiments (Play); link the app to the website (Apple's associated domains, Play's website field and verified developer).
- Character limits and features change; check Apple's and Google's current documentation before relying on a number.
