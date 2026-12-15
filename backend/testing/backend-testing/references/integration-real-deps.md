# Integration tests against real dependencies

## Contents

1. Why real dependencies
2. Testcontainers rules
3. Examples: Node.js, Python, Go, Java
4. Keeping tests isolated
5. Keeping the suite fast
6. Queues, caches and storage
7. Third-party APIs
8. CI and troubleshooting

## 1. Why real dependencies

A mocked repository passes while the SQL has a typo, a transaction deadlocks, a JSON column serialises differently, or a unique constraint is missing. Containers give each test run the real engine at the production version, created fresh and thrown away.

## 2. Testcontainers rules

From the Testcontainers project's and Docker's published best practices:

- **No fixed host ports.** Let Docker pick a free port and ask for it (`getMappedPort(5432)`, `get_exposed_port`). Fixed ports collide in parallel runs and on CI.
- **Use the host the library reports** (`getHost()`), not `localhost`; it differs on remote Docker and some CI.
- **No fixed container names**; they collide too.
- **Copy files into the container rather than bind-mounting** local paths, which break on remote Docker hosts.
- **Pin the image tag to the version you run in production** (`postgres:16.4`, not `postgres:latest`).
- **Wait for readiness with a wait strategy** (log line, port, health check, HTTP endpoint), never a sleep. The ready-made modules already do this.
- **Prefer the library's modules** (PostgreSQL, MySQL, MongoDB, Redis, Kafka, RabbitMQ, LocalStack) over a generic container; they know the right wait strategy and connection string.
- **Start once, share across tests**: one container per test run (singleton or global setup), with data reset between tests. Starting a container per test is slow.
- **Let the library clean up** (Ryuk reaper); don't disable it unless CI requires it, and then remove containers yourself.

## 3. Examples

**Node.js with Vitest and `@testcontainers/postgresql`**

```ts
// test/global-setup.ts
import { PostgreSqlContainer, type StartedPostgreSqlContainer } from '@testcontainers/postgresql'
import { execSync } from 'node:child_process'

let container: StartedPostgreSqlContainer

export async function setup() {
  container = await new PostgreSqlContainer('postgres:16.4').start()
  process.env.DATABASE_URL = container.getConnectionUri()
  execSync('npx prisma migrate deploy', { env: process.env, stdio: 'inherit' }) // apply real migrations
}

export async function teardown() {
  await container?.stop()
}
```

```ts
// vitest.config.ts
export default defineConfig({ test: { globalSetup: ['./test/global-setup.ts'], pool: 'forks' } })
```

**Python with pytest and `testcontainers`**

```python
import pytest
from testcontainers.postgres import PostgresContainer
from sqlalchemy import create_engine

@pytest.fixture(scope="session")
def engine():
    with PostgresContainer("postgres:16.4") as pg:
        engine = create_engine(pg.get_connection_url())
        run_migrations(engine)          # alembic upgrade head
        yield engine

@pytest.fixture
def db(engine):
    conn = engine.connect()
    tx = conn.begin()
    yield conn
    tx.rollback()
    conn.close()
```

**Go with `testcontainers-go`**

```go
func TestMain(m *testing.M) {
	ctx := context.Background()
	pg, err := postgres.Run(ctx, "postgres:16.4",
		postgres.WithDatabase("app"), postgres.WithUsername("app"), postgres.WithPassword("app"),
		postgres.BasicWaitStrategies())
	if err != nil { log.Fatal(err) }
	dsn, _ := pg.ConnectionString(ctx, "sslmode=disable")
	os.Setenv("DATABASE_URL", dsn)
	code := m.Run()
	_ = pg.Terminate(ctx)
	os.Exit(code)
}
```

**Java with JUnit 5 and Spring Boot**

```java
@SpringBootTest
@Testcontainers
class OrderRepositoryTest {
  @Container @ServiceConnection
  static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16.4");
  // static: one container for the class; Spring wires the datasource from @ServiceConnection
}
```

Check the module names and APIs against the library version in the project; these move between releases.

## 4. Isolation

Pick one strategy per suite:

| Strategy | How | Good for | Watch out |
| --- | --- | --- | --- |
| Transaction per test, rolled back | Begin before, roll back after | Fast repository tests | Code that commits or opens its own connections escapes; can't test commit behaviour |
| Truncate between tests | `TRUNCATE ... RESTART IDENTITY CASCADE` on touched tables | API tests where the app commits | Slower; not parallel-safe on one database |
| Database per worker | Create `app_test_<worker>` from a template | Parallel suites | Setup time; template must be migrated |
| Unique data per test | Random tenant or ids, no clean-up | Large parallel suites | Assertions must filter by the test's own ids |

Never let one test rely on data another test created.

## 5. Speed

- One container per run; migrations once; reset data, not the container.
- Run test files in parallel with a database per worker, or tenant-scoped data.
- Use a PostgreSQL template database: migrate once, then `CREATE DATABASE test_n TEMPLATE app_template` per worker.
- For local runs, Testcontainers' reuse feature can keep containers between runs; never rely on it in CI.
- Keep fixtures small: create the rows a test needs through factories with sensible defaults.

## 6. Queues, caches and storage

- **Kafka, RabbitMQ, NATS, SQS (via LocalStack), Pub/Sub emulator:** publish through your real producer, consume with your real consumer, and poll for the outcome (see `async-jobs-and-resilience.md`). Assert headers, keys, ordering where it matters, and that bad messages go to the dead-letter queue.
- **Redis:** test TTLs with short values, invalidation on write, behaviour when the key is missing, and when Redis is down (fall back or fail clearly).
- **Object storage (S3 via LocalStack or MinIO):** upload, presigned URL generation, content type, size limits, deletion.
- **Search (Elasticsearch, OpenSearch):** index mapping applied, refresh before asserting.

## 7. Third-party APIs

- Stub at the HTTP layer with WireMock (container or in-process), MSW or `nock` (Node), `responses` or `respx` (Python), `httptest` (Go).
- Base stubs on real recorded responses, including error bodies, rate limits (429 with `Retry-After`), timeouts and malformed payloads.
- Verify your client sends what the provider expects (headers, auth, idempotency keys).
- Keep a separate, clearly labelled job for the provider's sandbox if you need it; never call production APIs from tests.

## 8. CI and troubleshooting

- The runner needs Docker (GitHub-hosted Linux runners have it; macOS runners generally don't). Testcontainers Cloud or a remote Docker host are alternatives.
- Pull images in a cached step or use a registry mirror to avoid rate limits.
- Common failures:

| Symptom | Likely cause |
| --- | --- |
| Connection refused right after start | No wait strategy; app started before the database was ready |
| Works locally, fails on CI with port in use | Fixed host port |
| Containers left running | Reaper disabled or process killed; add clean-up |
| Tests pass alone, fail together | Shared data; pick an isolation strategy |
| Very slow suite | Container per test, or migrations per test |
