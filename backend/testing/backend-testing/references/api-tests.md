# API tests (HTTP and gRPC)

## Contents

1. Running the service in tests
2. The checklist for every endpoint
3. Auth and authorisation matrix
4. Validation and errors
5. Pagination, filtering and sorting
6. Idempotency and concurrency
7. Schemas and backwards compatibility
8. gRPC
9. Examples

## 1. Running the service in tests

Run the real app in-process with its real router, middleware and dependencies (containers), and call it over HTTP or through the framework's test client:

- Node.js: `supertest` against the Express or Fastify app (`app.inject` for Fastify), or `fetch` against a started server.
- Python: FastAPI `TestClient` or `httpx.AsyncClient`, Django `Client`, Flask `test_client`.
- Go: `httptest.NewServer(handler)`.
- Java: Spring `MockMvc` or `WebTestClient`, or REST Assured against a random port.
- .NET: `WebApplicationFactory`.

Replace only other services and third parties, with stub servers configured through environment variables.

## 2. The checklist for every endpoint

- [ ] Happy path: status, body, headers (content-type, cache-control, location on create).
- [ ] Auth: no token, expired token, malformed token, valid token.
- [ ] Authorisation: wrong role, another user's resource, another tenant's resource (see §3).
- [ ] Validation: missing required field, wrong type, out of range, too long, unknown fields, empty body, invalid JSON.
- [ ] Not found and gone.
- [ ] Conflicts: duplicate unique value, stale version (optimistic locking).
- [ ] Idempotency for creates and payments (see §6).
- [ ] Dependency failure: database down or slow, downstream 500 or timeout, mapped to the documented error.
- [ ] Rate limiting, if the endpoint has it.
- [ ] Side effects: rows written, events published, emails queued, and none of them on failure.
- [ ] No internal details in errors: stack traces, SQL, internal hostnames.

## 3. Auth and authorisation matrix

Broken object-level authorisation (one user reaching another's data by changing an id) is the top API security risk in the OWASP API Top 10. Make it a table-driven test:

```ts
const cases = [
  { as: 'anonymous', status: 401 },
  { as: 'member-of-other-tenant', status: 404 }, // or 403, as your API documents
  { as: 'viewer', method: 'PATCH', status: 403 },
  { as: 'owner', status: 200 },
]
```

Run it for every route that takes a resource id. A generic test that walks all routes from the router and checks each requires auth catches new routes added without it.

## 4. Validation and errors

- Use one error format (for example RFC 9457 problem details) and assert it in tests.
- Assert the field-level error says which field and why.
- Fuzz or property-test request bodies for endpoints that parse complex input (Schemathesis for OpenAPI, or property-based generators).

## 5. Pagination, filtering and sorting

- First page, middle page, last page, empty result, page size at the maximum and above it.
- Stable ordering: two rows with the same sort value must not appear on two pages or be skipped (cursor on a unique tiebreaker).
- Filters combine correctly and can't be used to read another tenant's data.
- Inserting a row between page requests doesn't duplicate or skip items with cursor pagination.

## 6. Idempotency and concurrency

- Send the same create or payment request twice with the same idempotency key: one effect, same response.
- Same key, different body: rejected.
- Two requests in parallel with the same key: one wins, the other waits or gets a conflict; never two effects.
- Concurrent updates to one resource: optimistic locking returns a conflict, or the last write wins as documented; counters don't lose updates.

```python
import asyncio

async def test_double_submit_charges_once(client, payments_stub):
    headers = {"Idempotency-Key": "test-key-1", "Authorization": f"Bearer {token}"}
    body = {"amount": 1500, "currency": "INR"}
    r1, r2 = await asyncio.gather(
        client.post("/payments", json=body, headers=headers),
        client.post("/payments", json=body, headers=headers),
    )
    assert {r1.status_code, r2.status_code} <= {200, 201, 409}
    assert payments_stub.charge_count() == 1
```

## 7. Schemas and backwards compatibility

- If you publish an OpenAPI or JSON schema, validate responses against it in API tests, and run a breaking-change diff (oasdiff, openapi-diff, buf breaking for protobuf) in CI.
- Removing or renaming a field, making an optional request field required, or changing a type breaks clients. Contract tests (`contract-tests.md`) tell you which consumers actually use what.

## 8. gRPC

- Start the server in-process on a random port or with an in-memory listener (`bufconn` in Go).
- Assert status codes (`NOT_FOUND`, `PERMISSION_DENIED`, `INVALID_ARGUMENT`), not only messages.
- Test deadlines: the client sets a short deadline and the server stops work.
- Test streaming: cancellation mid-stream, back-pressure, partial failure.
- Run `buf breaking` against the main branch's protos in CI.

## 9. Example: Express with supertest

```ts
import request from 'supertest'
import { buildApp } from '../src/app'
import { createUser, tokenFor } from './factories'

describe('GET /projects/:id', () => {
  it("does not reveal another tenant's project", async () => {
    const app = await buildApp()
    const owner = await createUser({ tenant: 'acme' })
    const outsider = await createUser({ tenant: 'globex' })
    const project = await createProject({ owner })

    const res = await request(app).get(`/projects/${project.id}`).set('Authorization', `Bearer ${tokenFor(outsider)}`)

    expect(res.status).toBe(404)
    expect(res.body).not.toHaveProperty('name')
  })
})
```
