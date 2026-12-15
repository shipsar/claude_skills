# Resources, memory, caching and rate limits

Each entry: **Symptoms**, **Detect**, **Cause**, **Fix**. These bugs grow slowly, so they are usually blamed on "traffic" until someone graphs them.

---

## Memory leaks

- **Symptoms:** memory climbs steadily until the process is killed (OOM) and restarts; latency worsens as garbage collection works harder; problem "fixed" by restarts.
- **Detect:** module-level caches or maps with no size limit or TTL; event listeners or subscriptions added per request and never removed; closures holding large objects; timers and intervals never cleared; growing arrays of "pending" items; per-tenant objects never evicted.
- **Confirm:** take two heap snapshots some time apart under the same load and compare which object types grew; track memory per instance over a day.
- **Fix:** bound every in-process cache (LRU with max size and TTL); remove listeners and clear timers on teardown; scope objects to the request; move large caches out of process.

## Connection pool exhaustion

- **Symptoms:** requests wait then fail with "timeout acquiring connection"; database shows few active queries; problem starts under moderate load or after errors.
- **Detect:** connections or sessions not released on error paths (missing `finally`/`with`/`defer`); a transaction left open while calling something slow; pool size × instances exceeding the database's connection limit; serverless functions each opening their own pool.
- **Fix:** acquire and release in one scope that also runs on errors; keep slow calls out of transactions; size pools from the database limit divided by instance count; use a connection pooler (for example, PgBouncer or the provider's proxy) for serverless; set acquire timeouts and alert on pool wait time.

## File handle, socket and stream leaks

- **Symptoms:** "too many open files"; sockets in `CLOSE_WAIT`; slowdowns after many requests.
- **Detect:** files, streams, HTTP response bodies or cursors opened without guaranteed close; new HTTP client created per request (no keep-alive reuse).
- **Fix:** structured cleanup (`with`, `using`, `try-with-resources`, `defer`); always consume or close response bodies; reuse a shared HTTP client with a bounded connection pool.

## Unbounded queues, buffers and fan-out

- **Symptoms:** memory spikes during bursts; latency balloons; work finishes long after anyone cares.
- **Detect:** in-memory job arrays, channels or `Promise.all` over user-sized lists; no concurrency limit when calling downstream for each item.
- **Fix:** bounded queues that push back (reject or 429) when full; concurrency limits (`p-limit`, semaphores, worker pools); batch size caps.

## Large payload handling

- **Symptoms:** OOM on uploads or exports; event loop blocked parsing JSON.
- **Detect:** reading full bodies into memory; base64 files in JSON; no maximum body size.
- **Fix:** cap body sizes at the edge and in the app; stream uploads to object storage (or use pre-signed uploads); stream large responses.

## Cache invalidation bugs

- **Symptoms:** users see old data after saving; data fixes "don't work" until a cache expires.
- **Detect:** writes that don't invalidate or update the matching cache keys; several code paths writing the same data with only some invalidating; caches in several layers (CDN, app, ORM) with different TTLs.
- **Fix:** one place that writes each entity and invalidates its keys; versioned keys (include an updated-at or version in the key); short TTLs as a backstop; read-your-own-writes by skipping the cache right after a write.

## Cache stampede (thundering herd)

- **Symptoms:** database load spikes on a schedule or right after a deploy or cache flush; slow periods aligned with popular keys expiring.
- **Detect:** popular keys with identical TTLs; cache miss path that every concurrent request runs.
- **Fix:** request coalescing (single flight: one request recomputes, others wait); jittered TTLs; serve stale while revalidating; pre-warm after deploys.

## Wrong cache keys

- **Symptoms:** one user sees another user's data; wrong language or currency shown; data mixed between tenants.
- **Detect:** cache keys that omit user, tenant, locale, permissions or query parameters that change the result; CDN caching responses that depend on cookies or `Authorization`.
- **Fix:** include every input that affects the output in the key; never cache personalized responses in shared caches; set `Cache-Control: private`/`no-store` for authenticated responses and `Vary` correctly.

## Caching failures and negatives badly

- **Symptoms:** a brief outage is "remembered" for the TTL; or every miss for a non-existent id hits the database.
- **Detect:** errors or empty results cached with normal TTLs; no negative caching.
- **Fix:** don't cache errors (or cache them very briefly); cache "not found" briefly and deliberately.

## Rate limiting bugs (ours)

- **Symptoms:** one client can starve others; limits don't apply behind a load balancer; legit users blocked.
- **Detect:** limits kept in process memory with many instances; key based on IP behind a proxy that hides it, or on a spoofable header; no limits on expensive endpoints (login, search, export, signup, password reset).
- **Fix:** shared store for counters (or the gateway's limiter); key on authenticated identity where possible and on the real client IP from a trusted proxy header otherwise; return 429 with `Retry-After`; stricter limits on expensive and sensitive endpoints.

## Rate limiting bugs (theirs)

- **Symptoms:** bursts of 429s from a provider; jobs fail all at once at the top of the hour.
- **Detect:** no handling of 429; ignoring `Retry-After`; all workers calling the provider in parallel; cron jobs all scheduled at `:00`.
- **Fix:** client-side rate limiting (token bucket) under the provider's quota; respect `Retry-After`; spread scheduled work with jitter; cache provider responses where allowed.

## CPU hot spots and regex

- **Symptoms:** one request pegs a core; latency spikes for specific inputs.
- **Detect:** regexes with nested quantifiers run on user input (catastrophic backtracking); sorting or diffing large inputs per request; password hashing with too-high cost on a hot path.
- **Fix:** linear-time regex engines or input length caps; precompute; move heavy work off the request path.

## Latency creep

- **Symptoms:** p99 slowly rises over weeks with no single cause.
- **Detect:** growing tables without archival; caches with falling hit rates; more downstream calls per request over time; logs or spans per request growing.
- **Fix:** track per-endpoint query counts and downstream calls; archive or partition old data; review the slowest traces regularly.
