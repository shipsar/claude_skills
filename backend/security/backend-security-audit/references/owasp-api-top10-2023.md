# OWASP API Security Top 10:2023, as backend checks

APIs fail in their own ways: they expose object ids, whole objects and business flows directly. Use this list alongside the main Top 10 for any REST, GraphQL or RPC service. Category names are OWASP's (CC BY-SA 4.0 for the API project); the checks and fixes are our own words.

## API1:2023 Broken Object Level Authorization (BOLA / IDOR)

The most common and most damaging API flaw. Any endpoint that takes an object id can leak or change another user's data.

- **Spot it:** `GET /orders/:id`, `PATCH /users/:id`, `DELETE /files/:id` where the handler loads by id and only checks that *someone* is logged in. GraphQL `node(id:)` and nested resolvers that skip checks. Bulk endpoints (`ids=1,2,3`) that check the first id only. Ids in query strings, bodies, headers and file paths all count.
- **Test it:** create two users (and two tenants if multi-tenant). As user B, call every object endpoint with user A's ids. Any success is a finding.
- **Fix:** load objects through a scoped query (`WHERE id = ? AND owner_id = ?` or `tenant_id = ?` from the authenticated identity), or call a policy check after loading and before returning or changing. Random ids (UUIDs) reduce guessing but are not authorization.

## API2:2023 Broken Authentication

- **Spot it:** login, token refresh, password reset, OTP and magic-link endpoints with no rate limits; API keys in URLs; tokens without expiry; JWT signature not checked, `alg: none` accepted, or the algorithm taken from the token header; refresh tokens that never rotate; machine-to-machine endpoints with a shared static key; authentication skipped on "internal" routes that are reachable from outside.
- **Fix:** use a proven identity provider or library; strict rate limits and lockout on every credential endpoint; short-lived access tokens with a fixed algorithm and checked `iss`, `aud`, `exp`; rotating refresh tokens with reuse detection; credentials only in headers; mTLS or signed tokens for service-to-service calls.

## API3:2023 Broken Object Property Level Authorization

Combines excessive data exposure and mass assignment: the caller can read or write fields they shouldn't.

- **Spot it (read):** handlers that return the ORM entity or `res.json(user)` directly, exposing `passwordHash`, `role`, `internalNotes`, other users' emails, tokens. GraphQL schemas that expose sensitive fields without field-level rules.
- **Spot it (write):** `Model.update(req.body)`, `Object.assign(entity, body)`, `**request.json` into a model, Rails `permit!`, binding a whole DTO that includes `role`, `isAdmin`, `balance`, `ownerId`, `verified`, `price`.
- **Fix:** explicit response schemas (serializers, DTOs) that list allowed fields per role; explicit input schemas that allow only editable fields; reject unknown fields; field-level authorization for sensitive properties.

## API4:2023 Unrestricted Resource Consumption

- **Spot it:** no rate limits or quotas; unbounded `limit`/`page_size`; no cap on upload size, request body, JSON depth, array length or GraphQL query depth and cost; expensive operations (exports, report generation, image processing, AI calls, SMS and email sends) triggerable without limits; no timeouts on downstream calls.
- **Fix:** per-user and per-IP rate limits; hard caps on page size, body size, file size and query complexity; timeouts everywhere; quotas and spending limits on paid third-party calls; queue heavy work with per-tenant concurrency limits.

## API5:2023 Broken Function Level Authorization

- **Spot it:** admin or staff endpoints (`/admin/*`, `/internal/*`, `DELETE` verbs, export endpoints) that check authentication but not role; role checks only in the UI; different HTTP methods on the same path with different protection (`GET` checked, `PUT` not); legacy versions (`/v1/`) still live without the checks added in `/v2/`.
- **Fix:** deny by default at the router; declare required permissions on every route; one authorization layer that all routes go through; automated test that lists all routes and asserts each has a policy.

## API6:2023 Unrestricted Access to Sensitive Business Flows

The API works as designed, but the design can be automated for harm.

- **Spot it:** flows like checkout of limited stock, ticket purchase, sign-up bonuses, referral credits, coupon redemption, comment posting, booking slots, vote or like counts, with no anti-automation, per-account limits or anomaly checks.
- **Fix:** identify the flows that hurt the business if automated; add per-account and per-device limits, step-up verification, delays, purchase limits, and fraud signals; make bonuses and credits idempotent and tied to verified identities.

## API7:2023 Server Side Request Forgery (SSRF)

- **Spot it:** any feature that fetches a URL the user provides or influences: webhooks, URL previews, image or avatar import by URL, PDF or screenshot rendering, file import from URL, OAuth or OpenID discovery URLs, XML or SVG with external references, redirects followed by the HTTP client.
- **Fix:** see the SSRF section of `vulnerability-patterns.md`. In short: allowlist destinations where possible; resolve the hostname and block private, loopback, link-local (including `169.254.169.254`) and metadata addresses; re-check after redirects or disable them; use a dedicated egress proxy; require IMDSv2 on AWS.

## API8:2023 Security Misconfiguration

- **Spot it:** permissive CORS with credentials; missing TLS or HSTS; verbose errors with stack traces; unnecessary HTTP methods enabled; default credentials on admin tools; debug endpoints (`/debug`, `/actuator`, `/metrics`, `/swagger` with try-it-out against production) exposed publicly; missing security headers on API responses that browsers render.
- **Fix:** hardened config per environment; generic error bodies (RFC 9457 problem details without internals); restrict management endpoints to an internal network or auth; automated config checks in CI.

## API9:2023 Improper Inventory Management

- **Spot it:** old API versions still deployed; staging or beta hosts reachable from the internet with production data; undocumented endpoints; no list of which services expose which routes; third-party integrations nobody owns.
- **Fix:** an API inventory generated from code (OpenAPI from the router, not hand-written); retire old versions with dates; same security controls on every environment that holds real data; ownership for every exposed host.

## API10:2023 Unsafe Consumption of APIs

Your backend trusts responses from third parties more than input from users.

- **Spot it:** data from partner APIs, webhooks or LLM outputs passed straight into SQL, shell, templates, redirects or HTML; following redirects from third-party APIs blindly; no TLS verification on outbound calls; no timeouts or size limits on third-party responses; webhooks accepted without signature checks.
- **Fix:** validate and encode third-party data exactly like user input; verify webhook signatures with a constant-time compare and a timestamp window; TLS verification on; timeouts, size caps and schema validation on responses; treat LLM output as untrusted.

## Quick audit pass for an API

1. List every route (from the router, not docs) with its method, auth requirement and policy.
2. For each route with an object id: BOLA test with two users.
3. For each route that writes: what fields can the caller set? Mass assignment test.
4. For each route that returns objects: what fields leave? Data exposure check.
5. For each admin or destructive route: function-level check.
6. For each expensive or sensitive flow: limits and abuse case.
7. For each outbound fetch: SSRF check.
8. For each third-party input: validation and signature check.
