#!/usr/bin/env bash
# Quick raw-HTML SEO check for one URL.
# Usage: seo-check.sh [-g] <url>
#   -g  send a Googlebot user agent (a real crawler may still be treated differently by IP)
# Needs: curl, grep, sed, awk. Reads only the HTML the server sends; anything added by
# JavaScript (some canonicals, JSON-LD from tag managers) will not show here.

set -u

UA="Mozilla/5.0 (compatible; seo-check/1.0)"
if [ "${1:-}" = "-g" ]; then
  UA="Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)"
  shift
fi

URL="${1:-}"
if [ -z "$URL" ]; then
  echo "usage: $0 [-g] <url>" >&2
  exit 2
fi
case "$URL" in
  http://*|https://*) ;;
  *) echo "url must start with http:// or https://" >&2; exit 2 ;;
esac

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
HDR="$TMP/headers"
BODY="$TMP/body"

warn() { printf '  ! %s\n' "$1"; }
ok()   { printf '  - %s\n' "$1"; }

# -- fetch ------------------------------------------------------------------
curl -sSL --max-time 30 --max-redirs 10 -A "$UA" -D "$HDR" -o "$BODY" "$URL" || {
  echo "fetch failed for $URL" >&2; exit 1; }
FINAL="$(curl -sSL --max-time 30 --max-redirs 10 -A "$UA" -o /dev/null -w '%{url_effective}' "$URL")"

ORIGIN="$(printf '%s' "$FINAL" | sed -E 's#^(https?://[^/]+).*#\1#')"

echo "URL:   $URL"
echo "Final: $FINAL"

# -- status and redirects ----------------------------------------------------
echo
echo "Status and redirects"
grep -iE '^(HTTP/|location:)' "$HDR" | tr -d '\r' | sed 's/^/  /'
HOPS=$(grep -ciE '^HTTP/[0-9.]+ 30[1278]' "$HDR")
LAST=$(grep -iE '^HTTP/' "$HDR" | tail -1 | awk '{print $2}')
[ "$HOPS" -gt 1 ] && warn "redirect chain: $HOPS hops (aim for one)"
grep -qiE '^HTTP/[0-9.]+ 30[27]' "$HDR" && warn "temporary redirect (302/307) in the chain; use 301/308 for permanent moves"
[ "$LAST" != "200" ] && warn "final status is $LAST"

# -- robots headers ----------------------------------------------------------
echo
echo "Robots"
XRT="$(grep -iE '^x-robots-tag:' "$HDR" | tr -d '\r')"
if [ -n "$XRT" ]; then printf '  %s\n' "$XRT"; else ok "no X-Robots-Tag header"; fi
printf '%s' "$XRT" | grep -qi 'noindex' && warn "X-Robots-Tag contains noindex"

# Flatten HTML to one line so tags split across lines still match.
FLAT="$TMP/flat"
tr '\n\r' '  ' < "$BODY" > "$FLAT"

tag() { grep -ioE "$1" "$FLAT" ; }
attr() { sed -nE "s/.*$1=\"([^\"]*)\".*/\1/Ip" ; }

ROBOTS_META="$(tag '<meta[^>]+name="(robots|googlebot)"[^>]*>')"
if [ -n "$ROBOTS_META" ]; then printf '%s\n' "$ROBOTS_META" | sed 's/^/  /'; else ok "no robots meta (defaults to index, follow)"; fi
printf '%s' "$ROBOTS_META" | grep -qi 'noindex' && warn "robots meta contains noindex"

# -- head tags ---------------------------------------------------------------
echo
echo "Head"
TITLE="$(grep -ioE '<title[^>]*>[^<]*' "$FLAT" | head -1 | sed -E 's/<title[^>]*>//I')"
if [ -n "$TITLE" ]; then ok "title (${#TITLE} chars): $TITLE"; else warn "no <title> in raw HTML"; fi
[ "$(grep -ioE '<title[^>]*>' "$FLAT" | wc -l)" -gt 1 ] && warn "more than one <title>"

DESC="$(tag '<meta[^>]+name="description"[^>]*>' | head -1 | attr content)"
if [ -n "$DESC" ]; then ok "description (${#DESC} chars): $DESC"; else warn "no meta description"; fi

LANG_ATTR="$(grep -ioE '<html[^>]*>' "$FLAT" | head -1 | attr lang)"
if [ -n "$LANG_ATTR" ]; then ok "html lang: $LANG_ATTR"; else warn "no lang on <html>"; fi

tag '<meta[^>]+name="viewport"[^>]*>' >/dev/null || warn "no viewport meta"

H1=$(grep -ioE '<h1[ >]' "$FLAT" | wc -l)
ok "h1 elements: $H1"
[ "$H1" -eq 0 ] && warn "no <h1> in raw HTML"

CANON="$(tag '<link[^>]+rel="canonical"[^>]*>')"
NCANON=$(printf '%s' "$CANON" | grep -c . )
if [ "$NCANON" -eq 0 ]; then
  warn "no canonical in raw HTML (check the rendered page too)"
else
  CHREF="$(printf '%s\n' "$CANON" | head -1 | attr href)"
  ok "canonical: $CHREF"
  [ "$NCANON" -gt 1 ] && warn "$NCANON canonical tags"
  case "$CHREF" in
    http://*|https://*) ;;
    *) warn "canonical is not an absolute URL" ;;
  esac
  case "$CHREF" in
    *localhost*|*127.0.0.1*|*.vercel.app*|*.netlify.app*|*staging*|*preview*) warn "canonical points to a non-production host" ;;
  esac
  [ "$CHREF" != "$FINAL" ] && warn "canonical differs from the final URL (fine only if this page is a duplicate)"
fi

HREFLANG="$(tag '<link[^>]+hreflang="[^"]+"[^>]*>')"
NHL=$(printf '%s' "$HREFLANG" | grep -c . )
if [ "$NHL" -gt 0 ]; then
  ok "hreflang links: $NHL"
  printf '%s\n' "$HREFLANG" | grep -ioE 'hreflang="[^"]+"' | sed 's/^/      /'
  printf '%s' "$HREFLANG" | grep -qiE 'hreflang="en-uk"' && warn "en-UK is invalid; use en-GB"
  printf '%s' "$HREFLANG" | grep -qi "href=\"$FINAL\"" || warn "no self-referencing hreflang for the final URL"
fi

# -- social ------------------------------------------------------------------
echo
echo "Open Graph / Twitter"
for p in og:title og:description og:url og:image og:type twitter:card; do
  V="$(tag "<meta[^>]+(property|name)=\"$p\"[^>]*>" | head -1 | attr content)"
  if [ -n "$V" ]; then ok "$p: $V"; else
    case "$p" in og:title|og:image|og:url) warn "missing $p" ;; *) ok "$p: (none)" ;; esac
  fi
  if [ "$p" = "og:image" ] && [ -n "$V" ]; then
    case "$V" in
      https://*) CODE=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 -A "facebookexternalhit/1.1" "$V"); [ "$CODE" != "200" ] && warn "og:image returns $CODE" ;;
      *) warn "og:image is not an absolute https URL" ;;
    esac
  fi
done

# -- structured data ---------------------------------------------------------
echo
echo "Structured data (raw HTML only)"
NLD=$(grep -ioE '<script[^>]+application/ld\+json' "$FLAT" | wc -l)
ok "JSON-LD blocks: $NLD"
grep -oE '"@type"[[:space:]]*:[[:space:]]*"[^"]+"' "$FLAT" | sed -E 's/.*"([^"]+)"$/\1/' | sort | uniq -c | sed 's/^/     /'
grep -qiE '"@type"[[:space:]]*:[[:space:]]*"(FAQPage|HowTo)"' "$FLAT" && warn "FAQPage/HowTo found: these no longer produce Google rich results"
[ "$NLD" -eq 0 ] && ok "none in raw HTML; confirm in the rendered page before reporting it missing"

# -- links -------------------------------------------------------------------
echo
echo "Links"
NA=$(grep -ioE '<a[^>]+href="[^"#][^"]*"' "$FLAT" | wc -l)
ok "<a href> links in raw HTML: $NA"
[ "$NA" -lt 5 ] && warn "very few crawlable links in raw HTML; navigation may depend on JavaScript"

# -- site files --------------------------------------------------------------
echo
echo "robots.txt and sitemap ($ORIGIN)"
RCODE=$(curl -s -o "$TMP/robots" -w '%{http_code}' --max-time 20 -A "$UA" "$ORIGIN/robots.txt")
ok "robots.txt: $RCODE"
case "$RCODE" in 5*|429) warn "robots.txt returns $RCODE: crawlers may pause the whole site" ;; esac
if [ "$RCODE" = "200" ]; then
  tr -d '\r' < "$TMP/robots" | awk '{l=tolower($0)} l ~ /^[[:space:]]*user-agent:[[:space:]]*\*/ {s=1; next} l ~ /^[[:space:]]*user-agent:/ {s=0} s && l ~ /^[[:space:]]*disallow:[[:space:]]*\/[[:space:]]*$/ {print}' | grep -q . && warn "robots.txt has 'Disallow: /' for all crawlers"
  SM="$(grep -iE '^[[:space:]]*sitemap:' "$TMP/robots" | tr -d '\r' | sed -E 's/^[[:space:]]*[Ss][Ii][Tt][Ee][Mm][Aa][Pp]:[[:space:]]*//')"
else
  SM=""
fi
[ -z "$SM" ] && { warn "no Sitemap: line in robots.txt; trying /sitemap.xml"; SM="$ORIGIN/sitemap.xml"; }
printf '%s\n' "$SM" | head -3 | while read -r s; do
  [ -z "$s" ] && continue
  SCODE=$(curl -s -o "$TMP/sm" -w '%{http_code} %{content_type}' --max-time 30 -A "$UA" "$s")
  N=$(grep -o '<loc>' "$TMP/sm" | wc -l)
  ok "$s -> $SCODE, $N <loc> entries"
done

echo
echo "Done. Lines starting with '!' need a look. Raw HTML only: confirm JavaScript-dependent findings in a rendered view."
