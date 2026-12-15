# Async work, jobs and resilience

## Contents

1. Waiting for async outcomes
2. Queue consumers and producers
3. Background jobs and schedulers
4. Webhooks (incoming and outgoing)
5. Retries, timeouts and circuit breakers
6. Fault injection
7. Checklist

## 1. Waiting for async outcomes

Never sleep a fixed time. Poll for the outcome with a deadline and a clear failure message:

```ts
export async function eventually<T>(fn: () => Promise<T>, { timeoutMs = 5000, intervalMs = 50 } = {}): Promise<T> {
  const deadline = Date.now() + timeoutMs
  let lastError: unknown
  while (Date.now() < deadline) {
    try { return await fn() } catch (e) { lastError = e }
    await new Promise((r) => setTimeout(r, intervalMs))
  }
  throw lastError
}

await eventually(async () => {
  const row = await db.invoice.findUniqueOrThrow({ where: { orderId } })
  expect(row.status).toBe('sent')
})
```

Libraries do the same: Awaitility (Java), `tenacity` or `pytest`'s polling helpers (Python), `vi.waitFor` (Vitest), `require.Eventually` (Go testify).

When the code under test runs a job runner in-process, prefer a hook that runs jobs synchronously or drains the queue in tests (for example "run all enqueued jobs now"), and keep a few tests that go through the real broker.

## 2. Queue consumers and producers

- Publish through the real producer to a real broker in a container; consume with the real consumer; assert the final state.
- **At-least-once delivery means duplicates.** Deliver the same message twice: one effect.
- **Out of order:** deliver "order updated" before "order created": handled or parked, not crashed.
- **Poison message:** malformed or unprocessable payload goes to the dead-letter queue after the configured attempts, with the reason; the consumer keeps processing others.
- **Partial failure:** the handler fails after writing to the database but before acknowledging: the retry must not double-write (use an idempotency key or the outbox and inbox patterns).
- **Outbox:** a database transaction that rolls back publishes nothing; one that commits publishes exactly one message.
- Contract for the message shape: see `contract-tests.md` §6.

## 3. Background jobs and schedulers

- Unit test the job body as a function.
- Inject the clock so a test can move time forward to "the 1st of the month at 00:00 in the customer's time zone".
- Test the job when there is nothing to do, a lot to do (batching, pagination through the work), and when it is interrupted halfway and restarted (resumes, doesn't redo finished work).
- Two instances running the same job at once (two pods, overlapping cron): a lock or unique constraint keeps one effect.
- Long jobs: they check for cancellation and respect timeouts.

## 4. Webhooks

**Incoming (you receive):**
- Valid signature accepted; invalid, missing and expired-timestamp signatures rejected.
- Replayed event (same id) has one effect.
- Unknown event type ignored with a 2xx so the sender stops retrying (or as the provider documents).
- Slow work is queued; the endpoint returns quickly.

**Outgoing (you send):**
- Payload signed; the receiver's failure triggers retries with backoff; after the last attempt the delivery is marked failed and visible.
- A receiver that hangs doesn't tie up your workers (timeout).
- URLs pointing at internal addresses are refused (SSRF protection).

## 5. Retries, timeouts and circuit breakers

Use a stub server (WireMock, Toxiproxy, MSW, `httptest`) that can delay, drop or fail responses.

- **Timeouts:** a downstream that never answers makes your call fail within the configured timeout, and the request returns a clear error. Every outbound call has a timeout.
- **Retries:** only on retryable errors (timeouts, 502, 503, 429 honouring `Retry-After`), never on 4xx validation errors; bounded attempts; backoff with jitter; only for idempotent operations or with idempotency keys.
- **No retry storms:** retries at one layer only; total time across retries fits inside the caller's deadline.
- **Circuit breaker:** after the threshold of failures, calls fail fast; after the cool-down, one trial call; recovery closes the breaker.
- **Fallbacks:** the degraded response is what the product expects (cached data with a flag, a clear error), not an empty success.

## 6. Fault injection

Microsoft's playbook describes fault injection as deliberately introducing faults (latency, errors, crashed processes, expired certificates, lost network) to check the system degrades and recovers as designed. In practice:

1. Define the steady state with metrics (success rate, latency, queue depth).
2. Write a hypothesis: "If Redis is unavailable, checkout still succeeds with p95 under 800 ms."
3. Inject the fault: Toxiproxy between the service and the dependency in integration tests; stop a container; in staging or Kubernetes use a chaos tool (Chaos Mesh, LitmusChaos, AWS Fault Injection Service, Azure Chaos Studio).
4. Observe metrics and logs; compare with the hypothesis.
5. Limit the blast radius and have a way to stop the experiment. Run in production only with the owners' agreement and safety controls.

Start in CI with the cheap version: Toxiproxy latency and connection resets in integration tests for each dependency.

## 7. Checklist

- [ ] Every async test waits for an outcome with a deadline; no fixed sleeps.
- [ ] Duplicate, out-of-order and poison messages handled.
- [ ] Jobs are idempotent and safe to run twice at once.
- [ ] Webhook signatures and replays tested.
- [ ] Every outbound call has a tested timeout.
- [ ] Retries are bounded, backed off, only for retryable errors.
- [ ] At least one fault injection test per critical dependency.
