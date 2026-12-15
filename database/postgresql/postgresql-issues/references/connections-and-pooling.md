# Connections and pooling

## Contents

1. Why connections are expensive in Postgres
2. Too many connections
3. Sizing pools
4. PgBouncer modes and their traps
5. Serverless and edge runtimes
6. Connection errors and timeouts
7. Checklist

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. Why connections are expensive in Postgres

Every connection is a separate OS process with its own memory (several MB at rest, far more while sorting or hashing with `work_mem`). Thousands of mostly idle connections still cost memory, snapshot overhead and context switches. Throughput peaks with a small number of active connections, roughly a small multiple of CPU cores, and falls as you add more. The answer to "we need more connections" is almost always "we need a pooler".

## 2. Too many connections

- **Symptoms:** `FATAL: sorry, too many clients already`, `remaining connection slots are reserved for non-replication superuser connections` (or `... for roles with the SUPERUSER attribute`), app requests time out acquiring a connection, memory pressure on the server.
- **Diagnose:**
  ```sql
  SELECT usename, application_name, client_addr, state, count(*)
  FROM pg_stat_activity WHERE backend_type = 'client backend'
  GROUP BY 1, 2, 3, 4 ORDER BY count(*) DESC;
  ```
  Many `idle`: pools are too big or too many app instances. Many `idle in transaction`: leaked transactions (see `locking-and-transactions.md`). Many `active` waiting on locks: a blocking problem, not a connection problem.
- **Causes:** pool size × app instances > `max_connections`; autoscaling multiplies pools; a new connection per request; connection leaks (not returned to the pool on error); serverless functions each holding a pool; migrations, cron jobs and dashboards all connecting directly.
- **Fix:** put a pooler in front (PgBouncer, Supavisor, RDS Proxy, the host's built-in pooler); shrink per-instance pools; fix leaks (always release in `finally` / use context managers); cap per-role connections (`ALTER ROLE app CONNECTION LIMIT 200`). Raising `max_connections` is a last resort: it needs a restart and costs memory per connection.

## 3. Sizing pools

- Server side: active connections that do real work should stay near `2–4 × CPU cores` for OLTP.
- Application side: `pool_size × instances` must fit under the pooler's or server's limit with room for admin, migrations and replicas.
- Little's law: needed connections ≈ requests per second × average time a connection is held. Shorten the time held (faster queries, no work inside transactions) before adding connections.
- Set an acquire timeout on the application pool (for example 2–5 s) so overload fails fast instead of queuing forever.
- Recycle connections periodically (`max_lifetime` 30–60 min) so they rebalance after failover and don't hold bloated memory.

## 4. PgBouncer modes and their traps

| Mode | Connection returned to pool | Works with |
| --- | --- | --- |
| session | when client disconnects | everything; little benefit for many short clients |
| transaction | at end of each transaction | most apps; best multiplexing |
| statement | after each statement | autocommit only; no multi-statement transactions |

In **transaction mode**, anything that relies on session state breaks or leaks between clients:

- `SET` without `LOCAL` (search_path, timezone, statement_timeout): use `SET LOCAL` inside the transaction or set it per role;
- session advisory locks (`pg_advisory_lock`): use `pg_advisory_xact_lock`;
- `LISTEN/NOTIFY`, temporary tables across transactions, `WITH HOLD` cursors;
- **named prepared statements**: PgBouncer 1.21+ supports them with `max_prepared_statements > 0`; with older versions disable server-side prepares in the driver (for example `prepareThreshold=0` in pgJDBC, `statement_cache_size=0` in asyncpg, Prisma `pgbouncer=true`).

Run migrations and long admin jobs on a direct (or session-mode) connection, not through a transaction-mode pool.

Key PgBouncer settings: `max_client_conn` (clients it accepts), `default_pool_size` (server connections per user/database pair), `reserve_pool_size`, `server_idle_timeout`, `query_wait_timeout`. Check `SHOW POOLS;` and `SHOW STATS;` on the PgBouncer admin console; `cl_waiting > 0` for long means the pool is too small or queries hold connections too long.

## 5. Serverless and edge runtimes

- **Symptoms:** connection count jumps with traffic; cold starts slow; `too many clients` during spikes.
- **Fix:** create the client once outside the handler so warm invocations reuse it; keep the per-function pool at 1–3; always go through a pooler; use the provider's HTTP or WebSocket driver where offered (Neon serverless driver, Supabase/PostgREST, Prisma Accelerate, Cloudflare Hyperdrive) for edge runtimes that can't hold TCP connections.

## 6. Connection errors and timeouts

| Error | Usual cause | Fix |
| --- | --- | --- |
| `connection refused` | server down, wrong host/port, `listen_addresses` | check service, DNS, security group |
| `no pg_hba.conf entry for host` | client IP or auth method not allowed | add a narrow `pg_hba.conf` line; on managed hosts use the allow-list |
| `password authentication failed` | wrong secret, wrong user, SCRAM vs MD5 mismatch | rotate secret, upgrade driver for SCRAM |
| `SSL off` / `SSL required` | `sslmode` mismatch | `sslmode=verify-full` with the host CA |
| `server closed the connection unexpectedly` | idle timeout in a load balancer/NAT, failover, OOM kill | TCP keepalives (`keepalives_idle`), pool `max_lifetime` below the LB idle timeout, check server log for OOM |
| `terminating connection due to administrator command` | `pg_terminate_backend`, failover, restart | retry with backoff; reconnect logic in the pool |
| `canceling statement due to statement timeout` | slow query hit `statement_timeout` | fix the query; raise only for that role |
| `the database system is in recovery mode` / `read-only transaction` | connected to a replica or during failover | route writes to the primary endpoint; use `target_session_attrs=read-write` |

## 7. Checklist

- [ ] A pooler sits between application instances and Postgres.
- [ ] `pool_size × max instances` fits under the pooler or server limit.
- [ ] Clients are created once and reused; connections released on every path.
- [ ] Transaction-mode pooling paired with driver settings for prepared statements; no session state relied on.
- [ ] Acquire timeout, statement timeout, idle-in-transaction timeout and connection max lifetime are set.
- [ ] Separate roles (and limits) for app, migrations, reporting and admin.
- [ ] `sslmode=verify-full` (or the host's equivalent) in production connection strings.
