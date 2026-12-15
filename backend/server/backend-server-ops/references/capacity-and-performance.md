# Capacity, load testing and performance

## Diagnosing a slow or overloaded server

Work from the outside in:

1. **Is it everyone or some?** Split latency and errors by endpoint, region, host, version, tenant. One endpoint → look at its code and queries. One host → that host (noisy neighbour, bad disk, stuck process). Everyone → shared resource or dependency.
2. **Where does the time go?** Open slow traces. Is the time in our code, the database, the cache, an external API, or waiting for a pool or lock?
3. **What is saturated?** Check, in this order: connection pools (waiting count), thread or worker pools, event-loop lag, CPU (and CPU throttling in containers), memory and GC, database CPU and locks, disk I/O, network, file descriptors.
4. **What changed?** Deploys, traffic mix, data growth, a big tenant, a dependency.

Common causes and the fix:

| Finding | Likely cause | Fix |
| --- | --- | --- |
| Time in many small DB queries | N+1 | Eager load or batch |
| One slow query | Missing index, bad plan, lock wait | Index, rewrite, shorter transactions |
| Requests waiting for pool connections | Pool too small, leaks, long transactions | Fix leaks and long transactions first; then size the pool |
| High event-loop lag (Node) or blocked threads | CPU work or blocking I/O on the request path | Move to workers, use async clients |
| CPU throttling at low average CPU | Container CPU limit too tight | Raise limit or tune concurrency |
| GC pauses rising | Memory pressure or leak | Find the leak; size heap; reduce allocations |
| Latency spikes at regular intervals | Cron jobs, cache expiry stampede, GC, backups | Spread jobs, jitter TTLs, schedule maintenance off-peak |
| 429s from a provider | Exceeding their quota | Client-side rate limit, caching, backoff |

## Profiling

- Profile in an environment with production-like data and load; profile release builds.
- CPU profiles (flame graphs) show where compute goes; allocation and heap profiles show memory churn and leaks; wall-clock or off-CPU profiles show waiting.
- Tools by runtime: `pprof` (Go), `py-spy` / `scalene` (Python), `--cpu-prof`, `clinic` or the inspector (Node), async-profiler / JFR (JVM), `perf` and eBPF tools (Linux, any runtime). Continuous profilers make this routine.
- Change one thing, measure again, keep the change only if it helps.

## Load testing

- Model real traffic: the mix of endpoints, payload sizes, think time, authenticated versus anonymous, cache hit rates. A test that hammers one cached endpoint proves little.
- Use production-like data volumes; many problems only appear with large tables.
- Ramp up gradually and find the **knee**: the load where latency starts climbing steeply or errors appear. That is your practical capacity.
- Run soak tests (hours at expected peak) to find leaks and slow degradation.
- Run spike tests to check autoscaling speed and load shedding.
- Tools: k6, Gatling, Locust, JMeter, Vegeta, wrk, or managed load-testing services.
- Never point a load test at production or shared third-party APIs without explicit agreement; use stubs for external providers.

## Capacity planning

- Track demand drivers (active users, requests per user, data growth) and resource use per unit of demand (CPU-seconds per request, bytes per record).
- Forecast peak demand (seasonal peaks, launches, marketing campaigns) and multiply by resource per unit.
- Keep headroom: plan to run at no more than about 50–60% of tested capacity at peak, so a zone failure or spike doesn't tip you over.
- Check hard limits early: database connections and storage, cloud service quotas, provider rate limits, IP address space, license counts.
- Autoscaling covers short-term variation, not structural limits (a single database primary, a provider quota).

## Performance budgets

Set a latency budget per hop for key flows and alert when a component exceeds its share. Track per request: number of database queries, number of downstream calls, payload size. Regressions in these counts often show up before latency does.
