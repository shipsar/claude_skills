# Constraints, queries and query plans

## Contents

1. Constraint tests
2. Triggers and functions
3. Query correctness
4. Concurrency and transactions
5. Query plans and indexes
6. Checklist

## 1. Constraint tests

For each rule the database enforces, insert one valid row and each kind of invalid row, and expect the specific error.

```ts
// Vitest against a PostgreSQL container, using node-postgres
it('rejects a second active subscription for the same customer', async () => {
  await db.query(`INSERT INTO subscriptions (customer_id, status) VALUES ($1, 'active')`, [42])
  await expect(
    db.query(`INSERT INTO subscriptions (customer_id, status) VALUES ($1, 'active')`, [42]),
  ).rejects.toMatchObject({ code: '23505', constraint: 'one_active_subscription_per_customer' })
})

it('allows a second subscription once the first is cancelled', async () => {
  await db.query(`INSERT INTO subscriptions (customer_id, status) VALUES (42, 'cancelled')`)
  await expect(db.query(`INSERT INTO subscriptions (customer_id, status) VALUES (42, 'active')`)).resolves.toBeDefined()
})
```

Assert on the error code and constraint name (PostgreSQL SQLSTATE `23505` unique, `23503` foreign key, `23514` check, `23502` not null; MySQL errors 1062 duplicate, 1452 foreign key, 3819 check), not the message text, which changes between versions and locales.

Cover:

- Unique and partial unique indexes, including case sensitivity and collation (`Asha@x.com` versus `asha@x.com`).
- Foreign keys and their `ON DELETE` behaviour (cascade really deletes children; restrict blocks).
- Check constraints at their boundaries.
- Not null on every required column.
- Exclusion constraints (no overlapping bookings).
- Defaults and generated columns.

## 2. Triggers and functions

- Trigger fires on the right events (insert, update of specific columns, delete) and not on others.
- Audit triggers record who and what; updated-at triggers change the timestamp.
- Functions: edge inputs, nulls, permissions (`SECURITY DEFINER` functions run with the owner's rights; test that they check the caller).
- pgTAP has assertions for these (`has_trigger`, `function_returns`, `results_eq`); see `postgres-pgtap-and-rls.md`.

## 3. Query correctness

Seed a small dataset that includes the awkward cases, and compare the query's result with the exact expected rows:

- Rows that must be excluded (other tenant, soft-deleted, wrong status).
- Nulls in joined and filtered columns (an `INNER JOIN` silently drops rows; `NOT IN` with a null returns nothing).
- Duplicates from one-to-many joins inflating counts and sums.
- Time boundaries and time zones (`created_at` at exactly midnight, `timestamp` versus `timestamptz`).
- Ordering with ties (always add a unique tiebreaker for pagination).
- Empty tables and a single row.
- Large values and Unicode in text search and sorting (collation).

For ORM code, test the generated query's results, and log the SQL in tests to catch N+1 patterns (assert a query count for list endpoints where the ORM allows it).

## 4. Concurrency and transactions

Some bugs only appear with two connections at once. Open two connections in the test and interleave them:

- Two transactions reserving the last item in stock: only one succeeds (`SELECT ... FOR UPDATE`, a conditional `UPDATE ... WHERE stock > 0`, or a constraint).
- Counter updates: `UPDATE ... SET n = n + 1` rather than read-modify-write.
- Isolation level assumptions: code that relies on `SERIALIZABLE` handles serialization failures (SQLSTATE `40001`) by retrying.
- Deadlocks: consistent lock order; the code retries on deadlock errors (`40P01` in PostgreSQL, 1213 in MySQL).
- Advisory locks for jobs: a second session can't take the same lock.

## 5. Query plans and indexes

Plan tests need realistic data volume and fresh statistics. On a tiny table the planner prefers a sequential scan and the test proves nothing.

1. Generate production-like volume (see `test-database-setup.md` §4) and run `ANALYZE`.
2. Capture the plan:
   - PostgreSQL: `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) <query>`
   - MySQL: `EXPLAIN FORMAT=JSON <query>` or `EXPLAIN ANALYZE <query>` (8.0.18 and later)
   - MongoDB: `db.collection.find(filter).sort(sort).explain('executionStats')`
3. Assert what matters, loosely: the expected index is used, no sequential or collection scan on the big table, rows examined within a bound. Don't assert the whole plan text; it changes with versions and statistics.

```python
def test_recent_orders_uses_index(big_orders_db):
    plan = big_orders_db.execute(text(
        "EXPLAIN (FORMAT JSON) SELECT id FROM orders WHERE customer_id = 42 ORDER BY created_at DESC LIMIT 20"
    )).scalar()
    plan_text = json.dumps(plan)
    assert "orders_customer_id_created_at_idx" in plan_text
    assert '"Node Type": "Seq Scan"' not in plan_text
```

Also check for unused and duplicate indexes on a production-like copy (`pg_stat_user_indexes`, `sys.schema_unused_indexes`, MongoDB `$indexStats`); every index slows writes.

Keep plan tests in a separate, slower job. The `database/<engine>` issue skills cover deeper query tuning.

## 6. Checklist

- [ ] Every unique, foreign key, check, not null and exclusion rule has a test that hits it.
- [ ] Error assertions use codes and constraint names, not messages.
- [ ] Queries tested with excluded rows, nulls, duplicates, time boundaries and ties.
- [ ] Concurrency-sensitive code tested with two connections.
- [ ] Hot queries have plan checks on production-like data.
- [ ] Triggers and `SECURITY DEFINER` functions tested, including who can call them.
