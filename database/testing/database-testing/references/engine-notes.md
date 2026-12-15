# Engine notes: MySQL, MariaDB and MongoDB

PostgreSQL has its own reference (`postgres-pgtap-and-rls.md`). This file covers what differs elsewhere.

## MySQL and MariaDB

- **DDL commits implicitly.** A migration with several DDL statements can't be rolled back as a unit; a failure leaves it half applied. Keep migrations small and idempotent, and test re-running a migration after a simulated failure.
- **Transactions in tests:** DDL inside a test's transaction commits it, breaking rollback-based isolation. Keep DDL out of individual tests; use truncation for suites that need it.
- **Pin the version and the flavour.** MySQL 8.0, 8.4 and MariaDB differ in JSON functions, default collation (`utf8mb4_0900_ai_ci` versus older ones), `CHECK` constraint support (MySQL enforces them from 8.0.16) and window functions.
- **Match `sql_mode`** with production. Without `STRICT_TRANS_TABLES`, invalid data is silently truncated or zeroed instead of rejected, and tests pass on data production would reject (or the reverse).
- **Case and accent insensitivity:** default collations make `'Asha' = 'asha'` and often `'e' = 'é'` true. Test unique constraints and lookups with both.
- **Online DDL:** state `ALGORITHM` and `LOCK` in risky migrations so MySQL errors instead of silently taking a blocking path; rehearse large changes with production-sized tables, or use an online schema change tool (gh-ost, pt-online-schema-change) and test the cut-over.
- **Errors to assert:** 1062 duplicate key, 1452 foreign key, 3819 check constraint, 1213 deadlock, 1205 lock wait timeout.
- **Plans:** `EXPLAIN FORMAT=JSON` or `EXPLAIN ANALYZE`; check `key` (index used), `rows` examined and the absence of `Using filesort` or `Using temporary` on hot queries.

## MongoDB

- **Use a real `mongod`:** Testcontainers' MongoDB module, or mongodb-memory-server for Node.js, which downloads and starts a real server binary. Pin the server version to production's.
- **Transactions and change streams need a replica set.** Start a single-node replica set (`MongoMemoryReplSet` in mongodb-memory-server, or the Testcontainers MongoDB module, which starts one) or transaction tests will fail or, worse, be skipped.
- **Indexes are not created by tests unless you create them.** Run the same index creation the app runs at start-up or in migrations, then test that unique indexes reject duplicates (error code 11000) and TTL indexes are set.
- **Schema validation:** if collections use `$jsonSchema` validators, test that invalid documents are rejected (error code 121) and that the validator and `validationLevel` match production.
- **Migrations:** MongoDB has no built-in migrations; projects use tools such as migrate-mongo or app-level scripts. Test data migrations the same way as SQL ones: insert old-shape documents, run, assert new shape, and test that code reading both shapes works during the rollout.
- **Queries:** test with documents missing fields, fields with `null`, arrays (a match on an array field matches any element) and mixed types.
- **Plans:** `explain('executionStats')`; assert the winning plan uses `IXSCAN`, not `COLLSCAN`, and that `totalDocsExamined` is close to `nReturned` for selective queries.
- **Isolation:** drop or clear collections between tests (`deleteMany({})` keeps indexes; `drop()` removes them), or use a database per test file.

```ts
import { MongoMemoryReplSet } from 'mongodb-memory-server'
import { MongoClient } from 'mongodb'

let replSet: MongoMemoryReplSet
let client: MongoClient

beforeAll(async () => {
  replSet = await MongoMemoryReplSet.create({ replSet: { count: 1 } })
  client = await MongoClient.connect(replSet.getUri())
  await createIndexes(client.db('test')) // the app's own index set-up
})

afterAll(async () => {
  await client.close()
  await replSet.stop()
})

it('rejects a duplicate email', async () => {
  const users = client.db('test').collection('users')
  await users.insertOne({ email: 'asha@example.com' })
  await expect(users.insertOne({ email: 'asha@example.com' })).rejects.toMatchObject({ code: 11000 })
})
```
