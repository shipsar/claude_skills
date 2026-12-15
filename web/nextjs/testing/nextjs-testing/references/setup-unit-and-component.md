# Setup, unit and component tests

## Contents

1. Vitest or Jest
2. Vitest setup
3. Jest setup with next/jest
4. Mocking Next.js runtime APIs
5. Mocking the network with MSW
6. Writing component tests
7. What Next.js won't let you unit test

## 1. Vitest or Jest

Both are covered by the Next.js docs. Use whatever the project has. For a new project, Vitest is faster to start and needs less transform setup; Jest with `next/jest` loads the Next.js config (SWC transforms, env, `next.config`) for you. Don't run both.

## 2. Vitest setup

```bash
npm install -D vitest @vitejs/plugin-react jsdom @testing-library/react @testing-library/dom @testing-library/user-event @testing-library/jest-dom vite-tsconfig-paths
```

```ts
// vitest.config.mts
import { defineConfig } from 'vitest/config'
import react from '@vitejs/plugin-react'
import tsconfigPaths from 'vite-tsconfig-paths'

export default defineConfig({
  plugins: [tsconfigPaths(), react()],
  test: {
    environment: 'jsdom',
    setupFiles: ['./vitest.setup.ts'],
    restoreMocks: true,
  },
})
```

```ts
// vitest.setup.ts
import '@testing-library/jest-dom/vitest'
```

- Check versions before installing: the Next.js docs note that current Vitest and jsdom majors need a newer Node.js than Next.js itself (Node 24 line at the time of writing). Match `@types/node` to the Node version you run.
- Run server-only tests in Node: put `// @vitest-environment node` at the top of those files, or split into separate projects in the config (one jsdom, one node).
- `"test": "vitest"` for watch mode; `vitest run` in CI.

## 3. Jest setup with next/jest

```js
// jest.config.js
const nextJest = require('next/jest')
const createJestConfig = nextJest({ dir: './' })

module.exports = createJestConfig({
  testEnvironment: 'jsdom',
  setupFilesAfterEnv: ['<rootDir>/jest.setup.ts'],
  moduleNameMapper: { '^@/(.*)$': '<rootDir>/src/$1' },
})
```

`next/jest` sets up the SWC transform, mocks stylesheets, images and `next/font`, loads `.env` files, and ignores `node_modules` and `.next` from transforms. Add `@testing-library/jest-dom` in `jest.setup.ts`. Use `@jest-environment node` docblocks for server tests.

## 4. Mocking Next.js runtime APIs

jsdom doesn't run the App Router runtime. Hooks from `next/navigation` need explicit mocks in component tests:

```ts
import { vi } from 'vitest'

const push = vi.fn()
vi.mock('next/navigation', () => ({
  useRouter: () => ({ push, replace: vi.fn(), back: vi.fn(), refresh: vi.fn(), prefetch: vi.fn() }),
  usePathname: () => '/products',
  useSearchParams: () => new URLSearchParams('page=2'),
  useParams: () => ({ id: '42' }),
}))
```

- Assert on what the user sees, and on `push` only when navigating is the behaviour under test.
- Navigation itself, pending state, `useLinkStatus` and `onNavigate` behaviour are tested in Playwright against a running app, as the Next.js docs advise.
- For server code, mock `next/headers` (`cookies()`, `headers()`, both async in current versions) and `next/cache` (`revalidatePath`, `revalidateTag`) at the module boundary.
- `next/image` and `next/font` are handled by `next/jest`; in Vitest, mock them only if they fail to render.
- Files that import `server-only` throw outside a server build; test them in the Node environment, and mock `server-only` to an empty module if your runner still trips on it.

## 5. Mocking the network with MSW

Mock HTTP at the edge so your real fetch code, parsing and error handling run:

- `setupServer` from `msw/node` in the test setup; `onUnhandledRequest: 'error'`; reset handlers after each test; close after all.
- Default happy-path handlers in one place; override per test with `server.use(...)` for 4xx, 5xx, empty and slow responses.
- Don't mock `fetch` with `vi.fn()` in component tests; it skips headers, status handling and JSON parsing that real bugs live in.

## 6. Writing component tests

```tsx
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { http, HttpResponse } from 'msw'
import { server } from '@/test/msw'
import { NewsletterForm } from './newsletter-form'

test('shows a friendly error when the email is already subscribed', async () => {
  server.use(http.post('/api/subscribe', () => HttpResponse.json({ code: 'exists' }, { status: 409 })))
  const user = userEvent.setup()
  render(<NewsletterForm />)

  await user.type(screen.getByRole('textbox', { name: /email/i }), 'ana@example.com')
  await user.click(screen.getByRole('button', { name: /subscribe/i }))

  expect(await screen.findByRole('alert')).toHaveTextContent(/already subscribed/i)
  expect(screen.getByRole('button', { name: /subscribe/i })).toBeEnabled()
})
```

Rules (Testing Library and Kent C. Dodds' common-mistakes list):

- Query through `screen`; `getByRole` with a name first, then label, placeholder, text; `getByTestId` last.
- Use `@testing-library/user-event` (`userEvent.setup()` then `await user.click/type`) rather than `fireEvent`.
- `findBy*` for things that appear later; `queryBy*` only to assert absence; no side effects inside `waitFor`.
- Use jest-dom matchers: `toBeInTheDocument`, `toBeVisible`, `toBeDisabled`, `toHaveAccessibleName`, `toHaveValue`.
- Don't wrap `render` or user-event calls in `act()`. An act warning means an update escaped: wait for its visible result.
- Wrap renders in the app's real providers (theme, query client, i18n) via a custom `render` in `test-utils`; create fresh instances per test.
- Cover loading, empty, error and success states; disabled and pending states on submit; keyboard use (Tab, Enter, Escape) for menus, dialogs and forms.

## 7. What you can't unit test

| Code | Why | Test it with |
| --- | --- | --- |
| `async` Server Components | Vitest and Jest don't support rendering them yet (Next.js docs) | Playwright e2e; move their logic into plain functions and unit test those |
| Streaming, Suspense fallbacks, `loading.tsx` | Needs the real server and React runtime | Playwright; `instant()` for Cache Components (see `e2e-playwright.md`) |
| Caching, `revalidate`, `use cache`, ISR | Needs the build and the cache | Playwright against `next build && next start` |
| Client navigation, prefetching, `useLinkStatus` | jsdom has no App Router navigation runtime | Playwright |
| proxy or middleware running in the request pipeline | Needs the server | Unit test logic and matchers; e2e for redirects |

Synchronous Server Components and Client Components render fine in jsdom.
