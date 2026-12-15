# Server runtime: processes, proxies, pools and the OS

Applies whether you run on VMs, containers or a PaaS; on managed platforms some of this is handled for you, so check what the platform already does before adding layers.

## Process management

- Run the app under a supervisor that restarts it on crash: the container orchestrator or PaaS, or `systemd` on a VM (not `nohup` or `screen`).
- `systemd` unit essentials: `Restart=on-failure`, a dedicated non-root `User=`, `LimitNOFILE=` raised, `Environment`/`EnvironmentFile` from a protected location, `ExecReload` if the app supports it, logs to the journal or stdout.
- One app process per container; for multi-core use, scale processes (cluster mode, multiple containers, Gunicorn/Uvicorn workers, Puma workers) rather than one process trying to use all cores, unless the runtime is natively multi-threaded (Go, JVM, .NET).
- Graceful shutdown on SIGTERM (stop accepting, drain, close, exit) and a grace period longer than the slowest normal request.

## Workers, threads and concurrency

Size from measurements, not folklore:

- **CPU-bound work:** roughly one worker per core.
- **I/O-bound work:** more concurrency (async or threads), limited by downstream capacity (database connections, provider rate limits), not by cores.
- **Little's law:** concurrent requests ≈ requests per second × average latency in seconds. At 500 rps and 200 ms, about 100 requests are in flight; pools and workers must accommodate that with headroom.
- Separate pools (bulkheads) for slow dependencies so they can't consume all workers.
- Set a maximum queue or backlog; reject quickly (503/429) when full instead of queueing forever.

## Database connection pools

- Total connections = pool size × processes × instances. Keep it below the database's limit with room for admin and migrations.
- Bigger pools are not faster beyond a point; the database does most work with a modest number of active connections. Start small (for example, 5–20 per process) and tune with pool-wait metrics.
- Set acquire timeout, idle timeout, max lifetime (to survive failovers and DNS changes), and statement timeout.
- Serverless and many short-lived processes: use an external pooler or the provider's proxy.

## Reverse proxies and load balancers (nginx, Envoy, HAProxy, Caddy, cloud LBs)

- Terminate TLS at the edge proxy or load balancer; keep upstream connections alive (keep-alive pools to the app).
- Set timeouts deliberately: client header/body read, upstream connect, upstream read. They should be longer than normal requests and shorter than the client's patience.
- Limit request body size; limit header size.
- Pass the real client IP and protocol in forwarded headers, and configure the app to trust them only from the proxy.
- Enable compression for text responses (gzip/brotli) unless the CDN already does.
- Serve static files from the CDN or proxy, not the app process.
- Health-check upstreams and remove failing ones; use readiness endpoints.
- Rate-limit and connection-limit abusive clients at this layer for cheap protection.

## Operating system limits

- File descriptors: raise the per-process limit (`nofile`) for servers holding many sockets.
- Ephemeral ports and `TIME_WAIT`: reuse connections (keep-alive, pooled HTTP clients) rather than opening new ones per request.
- Memory: watch for swap (disable or monitor on latency-sensitive hosts); set container memory limits and make the runtime heap aware of them.
- Disk: alert on free space and inode usage; rotate and cap local logs; put temp files on a volume sized for them.
- Time: NTP/chrony running so clocks agree across machines.

## Runtime-specific notes

- **Node.js:** watch event-loop lag; never block the loop with CPU work or sync I/O; set `--max-old-space-size` relative to the container limit; handle `unhandledRejection`; reuse HTTP agents with keep-alive.
- **Python:** for WSGI use Gunicorn with a worker count tuned to CPU and I/O; for ASGI use Uvicorn/Hypercorn workers; never run the dev server in production; beware blocking calls inside async code; set `max_requests` with jitter as a stopgap for slow leaks while you find them.
- **JVM:** set heap via percentage of container memory; pick a GC suited to latency needs; watch GC pause metrics; size thread pools explicitly.
- **Go:** set `GOMAXPROCS` to the container CPU limit (newer Go versions do this automatically; check yours); watch goroutine counts for leaks; always set HTTP server timeouts.
- **Ruby:** Puma workers × threads sized to CPU and DB pool; enable `preload_app` for memory sharing.
- **PHP:** PHP-FPM `pm.max_children` sized to memory; opcache enabled.

## Patching and maintenance

- Base images and OS packages rebuilt and redeployed on a schedule (at least monthly) and promptly for critical vulnerabilities.
- Runtime and framework versions kept within supported releases; plan upgrades before end of life.
- Maintenance tasks (vacuum, index rebuilds, log cleanup, certificate renewal) automated and monitored.
- Changes to servers made through code and pipelines, never by editing a live machine.
