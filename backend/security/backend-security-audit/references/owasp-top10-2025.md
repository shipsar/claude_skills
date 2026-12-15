# OWASP Top 10:2025, as backend checks

The OWASP Top 10:2025 categories, with what each means for backend code, how to spot it, and the fix. Category names are OWASP's (CC BY 3.0); the guidance is our own.

## A01:2025 Broken Access Control

The most common serious flaw. Includes IDOR, missing function-level checks, privilege escalation, CORS misconfiguration, and (in this edition) SSRF.

- **Spot it:** handlers that load an object by an id from the request without checking the caller owns it or belongs to its tenant (`findById(req.params.id)`); admin routes protected only by being unlinked; role or user id taken from the request body or a header; tenant id from the client; checks in the frontend only; GraphQL resolvers without per-object checks; `Access-Control-Allow-Origin` reflecting any origin with credentials; outbound fetches to user-supplied URLs.
- **Fix:** deny by default; enforce authorization in one central, testable place (policy functions, middleware plus per-object checks in the service layer); scope every query by owner or tenant from the authenticated identity; test "user B can't access user A's object" for every resource; strict CORS allowlist; SSRF defences (see vulnerability patterns).

## A02:2025 Security Misconfiguration

- **Spot it:** debug mode, stack traces or admin consoles on in production; default credentials; permissive CORS; missing security headers; verbose error pages; public storage buckets; unnecessary ports, services or HTTP methods; XML parsers with external entities enabled; insecure defaults that apply when an env var is missing.
- **Fix:** hardened defaults that are safe when config is absent; config validated at startup; environment-specific settings reviewed; IaC scanning; remove unused features and endpoints.

## A03:2025 Software Supply Chain Failures

- **Spot it:** unpinned or wildly ranged dependency versions; no lockfile; known-vulnerable packages; abandoned packages; install scripts from untrusted packages; typosquat-looking names; CI actions referenced by tag instead of commit SHA; build pipeline that runs untrusted PR code with secrets; unsigned artifacts; base images from unknown publishers.
- **Fix:** lockfiles; automated dependency updates with review; vulnerability scanning (OSV, platform advisories) in CI; minimal dependencies; pinned and reviewed CI actions; least-privilege CI tokens and OIDC; SBOM and artifact signing for production.

## A04:2025 Cryptographic Failures

- **Spot it:** sensitive data sent or stored unencrypted; MD5/SHA-1/plain SHA-256 for passwords; homemade crypto; ECB mode; static IVs or nonces; hardcoded keys; `Math.random()`/`rand()` for tokens; disabled TLS verification (`verify=False`, `rejectUnauthorized: false`); JWTs with weak secrets or `alg` taken from the token.
- **Fix:** TLS everywhere with verification on; passwords hashed with Argon2id, scrypt or bcrypt; vetted libraries with authenticated encryption (AES-GCM, ChaCha20-Poly1305); keys in a KMS or secret manager; CSPRNG for all tokens; constant-time comparison for secrets.

## A05:2025 Injection

- **Spot it:** SQL built with string concatenation or interpolation; ORM raw-query escape hatches with interpolated input; NoSQL queries built from request JSON (operator injection like `{"$ne": null}`); shell commands with input; template rendering of user-provided templates (SSTI); LDAP, XPath, header (CRLF) and log injection; `eval`-like functions.
- **Fix:** parameterized queries and ORM query builders; cast and validate types before NoSQL queries; avoid the shell (call programs with argument arrays); never render user-supplied templates; allowlist identifiers like sort columns; context-aware output encoding.

## A06:2025 Insecure Design

- **Spot it:** flows with no abuse limits (unlimited OTP attempts, coupon stacking, free-trial farming); trust in client-supplied prices or totals; security decisions based on hidden fields; missing threat model for sensitive features; no rate limits on expensive or sensitive flows.
- **Fix:** threat-model features before building; server-side source of truth for prices, permissions and state; rate limits and quotas; step-up authentication for sensitive actions; secure design patterns reused across the codebase.

## A07:2025 Authentication Failures

- **Spot it:** no rate limiting or lockout on login, OTP or password reset; user enumeration through different messages or timings; weak password policy or no breached-password check; session ids not rotated at login; long-lived sessions without revocation; reset tokens that are guessable, long-lived or reusable; JWTs without expiry, audience or issuer checks; MFA bypassable through another endpoint.
- **Fix:** proven auth libraries or providers; rate limits and progressive delays; generic error messages; rotate sessions on login and privilege change; short-lived access tokens with revocable refresh tokens; single-use, expiring, high-entropy reset tokens; verify `exp`, `nbf`, `iss`, `aud` and a fixed algorithm on JWTs; MFA enforced on every path.

## A08:2025 Software or Data Integrity Failures

- **Spot it:** deserializing untrusted data with native object deserializers (Java serialization, Python pickle, PHP `unserialize`, .NET BinaryFormatter, unsafe YAML loaders); unsigned webhooks accepted; auto-update or plugin loading without signature checks; CI/CD pipelines that can be modified by untrusted contributors; trusting cookies or client state without a signature.
- **Fix:** use data-only formats (JSON) with schema validation; verify signatures on webhooks, updates and artifacts; protect CI configuration; sign and verify client-held state.

## A09:2025 Security Logging & Alerting Failures

- **Spot it:** no audit log for logins, permission changes, admin actions, money movement and data exports; failed logins not logged; logs that include passwords, tokens or full personal data; logs writable or deletable by the app; no alerts on suspicious patterns; log injection (unescaped newlines from input).
- **Fix:** structured audit logs for security events with actor, action, target, result and request id; redaction; tamper-resistant central storage; alerts on brute force, privilege changes and anomalies; encode user input in logs.

## A10:2025 Mishandling of Exceptional Conditions

New in 2025: errors and edge cases that leave the system insecure.

- **Spot it:** failing open (an exception in the auth check lets the request through; a policy service timeout means "allow"); stack traces or internal details in responses; resource cleanup skipped on errors; partial transactions leaving inconsistent security state; unchecked return values from security functions; null or undefined treated as "no restriction".
- **Fix:** fail closed: any error in authentication, authorization or validation denies; centralized error handling that returns generic messages and logs details; transactions for multi-step security-relevant changes; explicit handling of every error from security-critical calls; tests for the error paths of security controls.
