# Testing server code in Next.js

## Contents

1. Shape the code so it can be tested
2. Server Actions
3. Route Handlers
4. proxy (middleware)
5. Data access and auth helpers
6. Caching and revalidation
7. What to cover for every server entry point

## 1. Shape the code

Framework files should be thin adapters. Put the rules in plain modules:

```
app/orders/actions.ts        -> parses FormData, calls placeOrder(), revalidates, redirects
lib/orders/place-order.ts    -> validation, permissions, pricing, database writes (pure inputs and outputs)
```

`place-order.ts` gets fast unit and integration tests; `actions.ts` gets a few tests of its wiring and one e2e flow. If logic sits inside an `async` Server Component or a Route Handler body, extracting it is usually the first step of adding tests.

## 2. Server Actions

A Server Action is an exported `async` function, so a Node test can call it directly. Mock the request context it reads:

```ts
// @vitest-environment node
import { vi, test, expect, beforeEach } from 'vitest'

vi.mock('next/headers', () => ({
  cookies: async () => ({ get: (name: string) => (name === 'session' ? { value: 'sess_user_1' } : undefined) }),
  headers: async () => new Headers({ 'x-forwarded-for': '203.0.113.7' }),
}))
vi.mock('next/cache', () => ({ revalidatePath: vi.fn(), revalidateTag: vi.fn() }))

import { createComment } from '@/app/posts/[id]/actions'

test('rejects an empty comment without writing anything', async () => {
  const form = new FormData()
  form.set('postId', 'p1')
  form.set('body', '   ')
  const result = await createComment(undefined, form)
  expect(result).toEqual({ ok: false, errors: { body: 'Write something first' } })
})
```

Cover for every action:

- **Auth and authorisation inside the action.** An action is a public HTTP endpoint; a hidden button is not protection. Test signed out, wrong user, wrong role, and another tenant's id.
- **Validation** of every field from `FormData` or arguments, including unexpected extra fields and wrong types.
- **Side effects:** the database row written (against a real test database, see `backend/testing` and `database/testing`), `revalidatePath`/`revalidateTag` called with the right path, `redirect()` thrown with the right URL (Next's `redirect` works by throwing; assert on the thrown error or mock `next/navigation`'s `redirect`).
- **Errors:** what the user sees when the database or a downstream API fails; no stack traces or secrets in the returned value.
- **Idempotency** for actions a user can double-submit (payments, orders).

## 3. Route Handlers

Import the handler and call it with a `Request` (or `NextRequest`):

```ts
// @vitest-environment node
import { GET, POST } from '@/app/api/projects/route'

test('lists only the caller's projects', async () => {
  const res = await GET(new Request('http://localhost/api/projects', { headers: { authorization: 'Bearer test-user-1' } }))
  expect(res.status).toBe(200)
  const body = await res.json()
  expect(body.items.every((p: { ownerId: string }) => p.ownerId === 'user-1')).toBe(true)
})

test('rejects a project without a name', async () => {
  const res = await POST(new Request('http://localhost/api/projects', { method: 'POST', body: JSON.stringify({}), headers: { 'content-type': 'application/json' } }))
  expect(res.status).toBe(422)
})
```

- For dynamic segments, pass the second argument the way your Next.js version defines it (in recent versions `params` is a promise: `{ params: Promise.resolve({ id: '42' }) }`).
- Test status codes, response shape, headers (cache-control, CORS, content-type), auth failures (401 versus 403), validation errors and rate limits. Use `backend/testing/backend-testing` for the full API checklist.
- Webhooks: test signature verification with a valid and an invalid signature, replayed events and out-of-order events.

## 4. proxy (middleware)

Next.js 16 renamed `middleware.ts` to `proxy.ts`; older apps still use `middleware.ts`. Either way:

- Unit test the decision logic as a plain function (`(url, cookies) => redirect | rewrite | next`).
- Test the `matcher` config: paths that must and must not run the proxy (static files, `_next`, API routes, locales). Some Next.js versions ship experimental helpers in `next/experimental/testing/server` to check matchers and read rewrites; check that your version has them before relying on them.
- E2E: signed-out user hitting a protected page is redirected; locale or A/B rewrites land on the right content; security headers are present.

## 5. Data access and auth helpers

- Run query code against the real database engine (Testcontainers or a test database), never a mock of the ORM. See `database/testing/database-testing`.
- Test that every data function used by a page enforces the same permission check the page assumes. Pages that trust "only admins can reach this URL" leak data when a second route reuses the function.
- Mark server-only modules with `import 'server-only'` and test them in the Node environment.
- Check nothing secret crosses to the client: an e2e or build-output test that searches the client bundle (`.next/static`) for known secret names or test values catches `NEXT_PUBLIC_` mistakes and props that pass whole database rows.

## 6. Caching and revalidation

Caching bugs (stale data after a write, one user's data shown to another, pages that never update) show up only in a built app.

- Run e2e against `next build && next start`.
- After a mutation, assert the list or detail page shows the new data (proves `revalidatePath`/`revalidateTag` or `refresh` is wired).
- Sign in as two users in two browser contexts and check personalised pages never cross over.
- For time-based revalidation, test with short revalidate values in a test environment rather than waiting.
- With Cache Components, use the `instant()` helper (see `e2e-playwright.md`) to assert what renders before dynamic content streams in.

## 7. Checklist for every server entry point

- [ ] Signed out, signed in, wrong role, other tenant.
- [ ] Valid, invalid, missing and extra input.
- [ ] Downstream failure: database, cache, third-party API, timeout.
- [ ] Response or return shape, status code and user-facing message.
- [ ] Side effects happen once, and not at all on failure.
- [ ] Revalidation and redirect behaviour.
- [ ] No secrets or internal errors in the response.
