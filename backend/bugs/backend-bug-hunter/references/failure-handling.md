# Failure handling: timeouts, retries, partial failure, queues

Each entry: **Symptoms**, **Detect**, **Cause**, **Fix**. In a distributed system every call can succeed, fail, or fail to tell you which. Code that only handles the first two is buggy.

---

## Missing timeouts

- **Symptoms:** requests hang; worker pools fill up; one slow dependency takes the whole service down.
- **Detect:** HTTP clients, database drivers, Redis clients, SDKs and lock waits created with no timeout (many libraries default to none or to minutes).
- **Fix:** set connect and read timeouts on every outbound call; set statement timeouts on queries; set an overall deadline per request and pass the remaining budget down so inner calls time out before outer ones.

## Timeouts that don't nest

- **Symptoms:** the caller gives up, but the callee keeps working and then commits; duplicate work after client retries.
- **Detect:** inner timeout longer than the outer one; gateway timeout shorter than the service's own processing time.
- **Fix:** inner timeouts strictly shorter than outer ones; propagate deadlines; make long operations asynchronous (accept, return a job id, process in the background).

## Retry storms

- **Symptoms:** a short dependency blip becomes a long outage; traffic to a struggling service multiplies; load stays high after the cause is gone.
- **Detect:** retries with no backoff or a fixed delay; no jitter; no cap on attempts; retries at several layers (client, SDK, service mesh, gateway) that multiply (3 × 3 × 3 = 27 calls).
- **Fix:** exponential backoff with jitter and a small attempt cap; retry at one layer only; a retry budget (for example, retries may add at most 10% extra load); circuit breakers that stop calling a dependency that is failing and probe it slowly; load shedding at the server.

## Retrying the wrong things

- **Symptoms:** duplicated side effects; validation errors retried forever; 4xx floods.
- **Detect:** retry on every exception; retry on 400/401/403/404/409/422; retry on non-idempotent POST without an idempotency key.
- **Fix:** retry only on transient errors (timeouts, connection resets, 429, 502/503/504, deadlock and serialization failures), honour `Retry-After`, and only when the operation is idempotent or carries an idempotency key.

## Swallowed errors

- **Symptoms:** "it says success but nothing happened"; silent data loss; bugs found weeks later.
- **Detect:** empty `catch`, `except: pass`, `catch (e) { log(e) }` followed by normal return, `.catch(() => {})`, errors converted to `null`/`false` and never checked, Go `_ = err`.
- **Fix:** handle the error meaningfully or let it propagate. If you catch, either recover for real, or add context and rethrow. Return an error status to the caller. Errors that are expected and ignorable must be named and narrow (catch `NotFound`, not everything).

## Lost error context

- **Symptoms:** logs say "something went wrong" with no cause; stack traces end at the wrapper.
- **Detect:** `throw new Error("failed")` inside a catch without the original as cause; string-formatting the error and losing its type; returning generic 500s with no correlation id.
- **Fix:** wrap with cause (`new Error(msg, { cause })`, `raise ... from e`, `fmt.Errorf("...: %w", err)`); log once at the boundary with request id and cause chain; return a safe message plus a request id to the client.

## Wrong status codes

- **Symptoms:** clients retry things they shouldn't, or don't retry things they should; monitoring misses failures.
- **Detect:** errors returned as `200` with `{ "error": ... }`; all failures as `500`; validation failures as `500`; overload as `500` instead of `429`/`503`.
- **Fix:** 4xx for client errors (with a machine-readable code), 5xx for server failures, 429/503 with `Retry-After` for overload. Use one error format across the API.

## Partial failure across steps

- **Symptoms:** payment taken but order not created; resources created in one system and not the other; stuck "processing" records.
- **Detect:** multi-step workflows across services or external APIs with no recovery path when a middle step fails.
- **Fix:** model the workflow as a state machine persisted in the database; make every step idempotent and resumable; use a saga with compensating actions for cross-service work; add a sweeper that finds stuck records and resumes or alerts.

## Cascading failure and no bulkheads

- **Symptoms:** one slow dependency or endpoint makes every endpoint slow.
- **Detect:** one shared connection pool or thread pool for all dependencies; no concurrency limit per dependency; no fallback.
- **Fix:** separate pools or concurrency limits per dependency (bulkheads); circuit breakers; serve degraded responses (cached or partial) when a non-critical dependency is down.

## Queue consumer bugs

- **Poison message:** one bad message fails forever and blocks or loops. Fix: cap attempts, then move to a dead-letter queue with the error attached; alert on DLQ depth; make replay possible.
- **Visibility or ack timeout shorter than processing:** the message is redelivered while still being processed, so it runs twice. Fix: set the timeout above the 99th percentile processing time, extend it while working, and keep the handler idempotent.
- **Ack before work:** message acknowledged, then the worker crashes, so the work is lost. Fix: ack after the effect is committed.
- **Unbounded in-memory buffering:** consumer prefetches thousands of messages and runs out of memory. Fix: bounded prefetch and concurrency.
- **Backlog with no visibility:** fix with metrics for queue depth and oldest-message age, and alerts on both.

## Webhook handling bugs

- **Symptoms:** missed or doubled events; provider disables the webhook after repeated timeouts.
- **Detect:** slow processing inside the webhook request; no signature verification; no dedupe on event id; assuming events arrive in order.
- **Fix:** verify the signature, store the raw event, return 2xx quickly, process asynchronously and idempotently, fetch the latest object state from the provider when order matters.

## Graceful shutdown

- **Symptoms:** errors and lost work on every deploy.
- **Detect:** process exits on SIGTERM without draining; health check still says healthy while shutting down; in-flight jobs killed.
- **Fix:** on SIGTERM, fail the readiness check, stop accepting new work, finish or requeue in-flight work within the grace period, close pools, then exit.

## Startup and health checks

- **Symptoms:** traffic sent to instances that can't serve; restart loops; one dependency outage restarts the whole fleet.
- **Detect:** liveness checks that call the database or other services; no readiness check; no startup probe for slow boots.
- **Fix:** liveness checks only "is this process alive"; readiness checks "can I serve now"; dependency failures make the instance not-ready, not dead.
