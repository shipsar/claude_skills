# Routing: which specialist applies, and what to load

For each specialist: the signals that it applies, and the files to load in review mode. Paths are relative to this repository's root. When the skill is installed in `~/.claude/skills/` or `.claude/skills/`, the same files are under `<skill-name>/`.

## Contents

1. Always run
2. Backend
3. Databases
4. Web frontend
5. Mobile
6. Search and accessibility
7. Process and docs
8. Choosing for a PR diff

## 1. Always run

| Specialist | Load in review mode |
| --- | --- |
| `backend-security-audit` (for any code that runs on a server, handles auth, secrets or user input; client apps get its secrets and storage checks) | `SKILL.md`, `references/vulnerability-patterns.md`, `references/secrets-config-and-supply-chain.md`, `references/verify-and-report.md` |
| `testing-qa` | `references/review-checklist.md` |

## 2. Backend

Signals: a server framework (`express`, `fastify`, `@nestjs/*`, `hono`, `koa`, Next.js route handlers or server actions, `django`, `flask`, `fastapi`, `rails`, `spring-boot`, `gin`, `echo`, `fiber`, `axum`, `actix-web`, `laravel`), workers and queues (`bullmq`, `celery`, `sidekiq`, `sqs`, `kafka`), cron jobs, serverless functions (`netlify/functions`, `api/` on Vercel, `wrangler.toml`, `serverless.yml`).

| Specialist | When | Load |
| --- | --- | --- |
| `backend-bug-hunter` | Any backend code | `SKILL.md`, then the reference for each risky area: `concurrency-and-transactions.md`, `failure-handling.md`, `data-time-and-queries.md`, `resources-and-caching.md`, `config-deploy-and-logging.md` |
| `senior-code-review` | Any backend code; PR reviews | `references/review-process.md`, `references/backend-checklist.md` |
| `backend-architecture` | Full audits; PRs that add services, APIs, queues, or change boundaries | `references/review-checklist.md` |
| `backend-hosting` | `Dockerfile`, `docker-compose*`, `.github/workflows`, `k8s/`, `helm/`, `terraform/`, `pulumi/`, `fly.toml`, `render.yaml`, `vercel.json`, `wrangler.toml`; release gates | `references/launch-checklist.md`, `references/containers.md`, `references/ci-cd-and-releases.md` |
| `backend-server-ops` | Full audits and release gates of anything deployed; logging, metrics, tracing or alert config in the diff | `references/observability.md`, `references/slos-and-alerting.md` |
| `backend-testing` | Any backend code; tests, Testcontainers, Pact or k6 files in the diff | `references/review-checklist.md` (plus `references/api-tests.md` §2 for new endpoints) |

## 3. Databases

| Specialist | Signals | Load |
| --- | --- | --- |
| `postgresql-issues` | `pg`, `postgres`, `psycopg`, `asyncpg`, `pgx`, Prisma/Drizzle/TypeORM/Sequelize/Knex with `postgresql` provider, Supabase, Neon, `DATABASE_URL=postgres://`, `.sql` migrations with Postgres syntax | `references/review-checklist.md` |
| `mysql-issues` | `mysql2`, `mysqlclient`, `PyMySQL`, `go-sql-driver/mysql`, Prisma provider `mysql`, PlanetScale, `mysql://` URLs | `references/review-checklist.md` |
| `mongodb-issues` | `mongodb`, `mongoose`, `pymongo`, `motor`, `mongo-driver`, Spring Data MongoDB, `mongodb+srv://` | `references/review-checklist.md` |
| `database-testing` | Any database above; any migration, schema, constraint, RLS policy or query change in the diff | `references/review-checklist.md` (plus `references/migration-tests.md` §5 for migrations) |

Migrations folders (`migrations/`, `prisma/migrations/`, `drizzle/`, `alembic/`, `db/migrate/`) in a diff always trigger the matching database review's migration section.

## 4. Web frontend

Signals: `next` in dependencies, `app/` or `pages/` with `layout.tsx`/`page.tsx`, `next.config.*`; or React web (`react-dom`, Vite, Remix, Astro with React).

| Specialist | When | Load |
| --- | --- | --- |
| `frontend-nextjs-bug-analyse` | Any Next.js or React web code | `references/bug-hunt-checklist.md` (and the catalog file for each area touched) |
| `nextjs-ui-ux` | Pages, layouts, components, styles, Tailwind config, design tokens | `references/review-checklist.md` |
| `nextjs-testing` | Any Next.js or React web code; Vitest, Jest or Playwright files in the diff | `references/review-checklist.md` |
| `react-native-humanizer-ui-ux` (copy rules) | User-facing strings, error messages, empty states, emails, notifications | `references/humanizer-review.md` |

Non-React web frameworks (Vue, Svelte, Angular): the Next.js skills' general UI, accessibility, performance and security checks still apply; skip framework-specific items.

## 5. Mobile

Signals: `react-native`, `expo`, `app.json`/`app.config.*` with `expo`, `eas.json`, `ios/` and `android/` folders with React Native, `metro.config.js`.

| Specialist | When | Load |
| --- | --- | --- |
| `frontend-expo-bug-analyse` | Any React Native or Expo code | `references/review-checklist.md` |
| `react-native-ui-ux` | Screens, components, theme, navigation | `references/review-checklist.md` |
| `react-native-testing` | Any React Native or Expo code; Jest, Maestro or Detox files in the diff | `references/review-checklist.md` |
| `react-native-humanizer-ui-ux` | User-facing strings | `references/humanizer-review.md` |

## 6. Search and accessibility

| Specialist | Signals | Load |
| --- | --- | --- |
| `accessibility-audit` | Any UI, web or mobile | `references/review-checklist.md` (PR) or `references/audit-report.md` and `references/wcag-22-checklist.md` (full audit) |
| `seo-audit` | Public web pages meant to be found in search: marketing pages, blogs, docs sites, e-commerce, `robots.txt`, `sitemap.*`, `generateMetadata`, `<head>` changes, redirects. Skip for apps behind a login. | `references/review-checklist.md`; `scripts/seo-check.sh <url>` when a URL is available |

## 7. Process and docs

| Specialist | When | Load |
| --- | --- | --- |
| `git-pr-workflow` | PR reviews; release gates | `references/pull-requests.md` (size, description, risk), `references/branches-and-commits.md` (commit hygiene) |
| `technical-docs` | Behaviour, config, API or setup changed; release gates; full audits | `references/style-and-review.md` (drift audit and checklist) |
| `spec-plan-build` | A spec, issue or acceptance criteria exist for the change | `references/build-and-verify.md` (verify before done; check each criterion has evidence) |

## 8. Choosing for a PR diff

1. List changed files: `git diff --name-only origin/main...HEAD`.
2. Map each file to areas with the signals above (path, extension, imports).
3. Always add security and tests: `testing-qa`, plus the testing skill for each stack the diff touches (`react-native-testing`, `nextjs-testing`, `backend-testing`, `database-testing`).
4. Add database review if any query, model, schema or migration changed.
5. Add accessibility and UI/UX if any component, style or user-facing string changed; add humanizer if copy changed.
6. Add SEO if public page metadata, routing, rendering mode, redirects or `robots`/sitemap changed.
7. Add hosting/ops if Dockerfiles, CI, infra, env vars, logging or alerting changed.
8. Add git/PR and docs checks for every PR.
