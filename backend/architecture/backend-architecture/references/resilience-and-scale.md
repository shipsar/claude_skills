# Resilience and scale

## Scaling, in the order to try

1. **Measure.** Find the actual bottleneck with traces and metrics. Most "scaling" problems are one slow query or one N+1.
2. **Fix the hot path.** Indexes, query shape, fewer round trips, batching, removing work from the request path.
3. **Cache** expensive reads (see `data-and-consistency.md`).
4. **Scale vertically** (bigger instance or database). Cheap in engineering time, often enough for years.
5. **Scale stateless compute horizontally** behind a load balancer, with autoscaling on a signal that tracks load (CPU, concurrency, queue depth).
6. **Move work off the request path** into queues and workers.
7. **Read replicas** for read-heavy load (accept replica lag; read your own writes from the primary).
8. **Partition data** (by tenant, region or key) only when one primary can't take the writes.

Each step costs more complexity than the one before. Stop at the first that meets the numbers.

## Statelessness

- No local sessions, uploads or caches that a request depends on finding again on the same instance.
- Sessions in a shared store or signed tokens; files in object storage; jobs in a queue.
- Config from the environment; logs to stdout (twelve-factor style).
- Any instance can be killed at any time without losing work.

## Resilience patterns

| Pattern | Problem it solves | Key detail |
| --- | --- | --- |
| Timeouts + deadline propagation | Hung calls exhaust resources | Inner timeouts shorter than outer; pass remaining budget down |
| Retry with backoff and jitter | Transient failures | One layer only, capped attempts, idempotent operations, retry budget |
| Circuit breaker | Hammering a failing dependency | Open after failure threshold, half-open probes, fast fallback |
| Bulkhead | One dependency's slowness spreading | Separate pools or concurrency limits per dependency or tenant |
| Load shedding | Overload collapse | Reject early (429/503) when queues or latency exceed limits; prioritize important traffic |
| Backpressure | Producers outrunning consumers | Bounded queues; slow or reject producers when full |
| Fallback / graceful degradation | Non-critical dependency down | Serve cached, default or partial results; hide the feature |
| Queue-based load leveling | Spiky load on a fragile backend | Buffer in a queue, process at a steady rate |
| Idempotency | Duplicates from retries | Keys, dedupe tables, upserts |
| Health endpoints | Routing to broken instances | Liveness (process ok) separate from readiness (can serve) |

## Dependencies

For each external dependency (database, cache, queue, third-party API), write down:

- what happens to user requests when it is slow, and when it is down;
- the timeout, retry policy and circuit breaker settings;
- whether there is a fallback;
- its own rate limits and SLA, and whether ours depends on it being better than it is.

Critical-path availability multiplies: three serial dependencies at 99.9% each give at most about 99.7%.

## Availability and recovery

- Spread instances across availability zones. Use managed databases with automatic failover for anything that needs high availability.
- Define RTO and RPO per data store and test them with real restores.
- Multi-region active-passive or active-active only when the availability target or data residency requires it; it multiplies cost and consistency complexity.
- Practise failure: kill instances, block a dependency in staging, run game days. Recovery that has never been tried doesn't work.

## Performance budgets

- Set latency budgets per hop for the key flows (gateway 10 ms, service 50 ms, database 20 ms...).
- Track p50, p95, p99 and the number of downstream calls and queries per request.
- Run load tests that model realistic traffic mixes before launches and big changes; find the knee of the curve and keep peak load well below it.

## The well-architected lenses

Cloud providers publish frameworks with the same core concerns (AWS Well-Architected, Azure Well-Architected, Google Cloud Architecture Framework). Use their pillars as a completeness check:

- **Operational excellence:** deploys are automated and reversible; the system is observable; runbooks exist.
- **Security:** identity and least privilege, data protection, detection, incident response.
- **Reliability:** failure isolation, recovery, scaling, tested backups.
- **Performance efficiency:** right resource types, measured, load-tested.
- **Cost optimization:** cost per request or per tenant known; idle resources removed; right-sized.
- **Sustainability:** utilization high, waste low, efficient regions and instance types.

The review checklist in `review-checklist.md` follows these pillars.
