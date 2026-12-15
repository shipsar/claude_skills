# Observability: logs, metrics, traces

## Three signals, one id

| Signal | Answers | Cost driver |
| --- | --- | --- |
| Metrics | Is something wrong? How much? Since when? | Number of time series (label cardinality) |
| Traces | Where in the request path is time spent or the error raised? | Number of spans retained (sampling) |
| Logs | What exactly happened for this request? | Volume of bytes |

Tie them together: every log line and span carries the `trace_id`; metrics have exemplars or dashboards link to traces; error reports carry the trace id and release version.

Use OpenTelemetry for instrumentation (SDKs and auto-instrumentation for HTTP servers, clients, databases and queues), exporting to whatever backend you use. It keeps you vendor-neutral.

## What to measure

### The four golden signals (per service and per important endpoint)

- **Latency:** distribution (p50, p95, p99), separately for successes and failures (fast failures hide in averages).
- **Traffic:** requests per second, or jobs per second for workers.
- **Errors:** rate of failed requests (5xx, and also wrong answers and timeouts if detectable).
- **Saturation:** how full the most constrained resource is (CPU, memory, connection pool, thread pool, queue depth).

### RED for request-driven services

Rate, Errors, Duration per endpoint and per dependency call.

### USE for resources

For each resource (CPU, memory, disk, network, pools): Utilization, Saturation (queueing), Errors.

### Backend-specific metrics worth having

- Database: query latency by operation, pool in-use / waiting / wait time, slow query count, replication lag.
- Queues: depth, age of oldest message, processing rate, failure rate, dead-letter depth.
- Cache: hit rate, latency, evictions, memory.
- External APIs: latency, error rate and 429s per provider.
- Jobs: last success time, duration, failures.
- Runtime: GC pauses, event-loop lag (Node), goroutine/thread counts, heap size.
- Business: orders placed, payments succeeded, signups (a drop often signals an outage earlier than infrastructure metrics).

## Logging

- **Structured** (JSON) with consistent field names: `timestamp`, `level`, `message`, `service`, `version`, `env`, `trace_id`, `span_id`, `request_id`, `route`, `status`, `duration_ms`, `user_id` or `tenant_id` (ids, not personal data), `error.type`, `error.message`, `error.stack`.
- **Levels with meaning:** `error` needs attention; `warn` is unusual but handled; `info` records significant business events and request summaries; `debug` is off in production.
- **One error, one log:** log at the layer that handles the error, with context, not at every layer it passes through.
- **Request log:** one summary line per request (route, status, duration, ids) is usually more useful than many lines inside it.
- **Redact centrally:** passwords, tokens, cookies, authorization headers, card numbers, government ids, full emails and phone numbers where not needed.
- **Volume control:** sample noisy success logs; rate-limit repeated errors; set retention per log class.

## Tracing

- Propagate W3C `traceparent` across HTTP, gRPC and message queues (put trace context in message headers and continue it in consumers).
- Span the important units: inbound request, each outbound call, each database query (sanitized statement), cache operations, queue publish/consume, significant internal steps.
- Record attributes that help debugging (route template, status, db operation, retry attempt) but not secrets or personal data.
- Sample: keep 100% of errors and slow traces (tail-based sampling where available) and a fraction of normal ones.

## Metrics hygiene

- Labels must have bounded values: route template (`/orders/:id`, not `/orders/123`), status class, method, dependency name, region. Never user ids, emails, raw URLs, trace ids.
- Use histograms for latency (not averages); choose buckets around your SLO threshold.
- Name with units (`http_server_duration_seconds`, `queue_oldest_message_age_seconds`).
- Counters for events, gauges for levels, histograms for distributions.

## Dashboards

- **Service overview:** SLO status and error budget, golden signals, deploy markers, top errors, dependency health. Someone new to the service should know in ten seconds whether it is healthy.
- **Drill-downs:** per endpoint, per dependency, per resource, per queue.
- Put deploy and flag-change annotations on graphs; most incidents line up with one.

## Error tracking

- Report unhandled and unexpected errors with stack traces, release version, environment, trace id and sanitized request context.
- Group by root cause; assign owners; alert on new error types and regressions after a release.
- Upload source maps or debug symbols so stack traces are readable.
