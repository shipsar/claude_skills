# Connections and pooling

## Contents

1. How MySQL handles connections
2. Too many connections (1040)
3. "MySQL server has gone away" (2006) and "Lost connection" (2013)
4. Sizing pools
5. Proxies and serverless
6. Other connection errors
7. Checklist

Each issue: **Symptoms → Diagnose → Causes → Fix.**

## 1. How MySQL handles connections

MySQL uses one thread per connection (thread pool plugins in Percona Server, MariaDB and MySQL Enterprise change this). Idle connections are cheaper than in Postgres, but each still holds per-connection buffers when it runs queries (`sort_buffer_size`, `join_buffer_size`, `read_buffer_size`, temp tables), and throughput falls when `Threads_running` far exceeds CPU cores. Connections idle longer than `wait_timeout` (28,800 s default; often lowered on managed hosts) are closed by the server.

## 2. Too many connections (1040)

- **Symptoms:** `ERROR 1040 (HY000): Too many connections`; `Connection_errors_max_connections` rising; pool acquire timeouts in the app.
- **Diagnose:** `Threads_connected` vs `@@max_connections`; group the processlist by user, host and command (query in `diagnostics-and-monitoring.md`). Many `Sleep` connections: pools too large or too many instances. Many with a running query: slow queries or lock waits holding connections (fix those first). Long `Sleep` inside an open transaction: leaked transactions.
- **Causes:** `pool_size × instances` > `max_connections`; autoscaling or serverless multiplying pools; connection leaks; new connection per request; cron jobs and workers each opening their own pools.
- **Fix:** shrink and cap pools; put a proxy in front (ProxySQL, RDS Proxy, Vitess/PlanetScale's built-in pooling); fix leaks (return connections in `finally`); set `max_user_connections` per application user so one service can't starve others. Raise `max_connections` only with memory headroom (and adjust `table_open_cache` and `open_files_limit`). MySQL keeps one extra connection for users with `CONNECTION_ADMIN`/`SUPER`; 8.0.14+ can also expose an admin port (`admin_address`) for emergencies.

## 3. "MySQL server has gone away" (2006) and "Lost connection" (2013)

- **Causes and fixes:**
  - **Idle timeout:** pool holds a connection longer than `wait_timeout` (or a load balancer/NAT idle timeout, often 350 s on AWS NLB). Set the pool's max idle and max lifetime below the shortest of them, and enable validation on borrow (`SELECT 1` or the driver's ping).
  - **Packet too large:** a big `INSERT` or `BLOB` exceeds `max_allowed_packet` (64 MB default in 8.0). Raise it on server and client, or send smaller batches.
  - **Query killed or timed out:** `KILL`, `MAX_EXECUTION_TIME`, `net_read_timeout`/`net_write_timeout` on slow clients or huge result streams.
  - **Server restart, crash or failover:** check the error log and uptime (`SHOW GLOBAL STATUS LIKE 'Uptime'`); out-of-memory kills (see `scaling-config-and-memory.md`).
  - **Forked processes sharing a connection** (Gunicorn/uWSGI preload, Celery, Resque): create connections after the fork.

## 4. Sizing pools

- Keep `Threads_running` near 1–2× CPU cores at peak for OLTP; more queued work belongs in the application pool's wait queue, not in the server.
- Needed connections ≈ requests per second × average time a connection is held. Cut the time held before adding connections.
- Every pool gets: a max size, an acquire timeout (2–5 s), a max lifetime (below `wait_timeout` and any LB idle timeout, e.g. 5–30 min), idle validation.
- Use separate users and limits for the app, migrations, analytics and admin.

## 5. Proxies and serverless

- **ProxySQL** pools and multiplexes connections, routes reads to replicas, and can rewrite or block queries. Multiplexing turns off for a connection that sets session variables, uses temporary tables, `LAST_INSERT_ID()` in some cases, user locks (`GET_LOCK`) or transactions; keep session state minimal.
- **RDS Proxy** pins a client to a backend connection when session state is set (pinning shows in metrics); avoid `SET` statements outside the initial connection settings.
- **Serverless and edge:** create the client outside the handler, keep the per-instance pool at 1–3, go through a proxy, or use HTTP-based drivers where the host offers them (PlanetScale serverless driver).

## 6. Other connection errors

| Error | Usual cause | Fix |
| --- | --- | --- |
| `1045 Access denied for user` | wrong password, wrong host part (`'app'@'10.%'` vs `'app'@'%'`), auth plugin mismatch | check `mysql.user` host patterns; reset password |
| `Authentication plugin 'caching_sha2_password' cannot be loaded` / `... not supported` | old client or driver | upgrade the driver (8.0 default plugin); 8.4 disables `mysql_native_password` by default and 9.0 removes it |
| `1129 Host is blocked because of many connection errors` | `max_connect_errors` reached | `FLUSH HOSTS` (or `TRUNCATE performance_schema.host_cache` on 8.0.23+); fix the client that fails |
| `2003 Can't connect to MySQL server` | network, port, `bind_address`, security group | check reachability and listener |
| `SSL connection error` | TLS required, wrong CA, old TLS version | `ssl-mode=VERIFY_IDENTITY` with the host CA; TLS 1.2+ |
| `1290 ... running with the --read-only option` | writing to a replica or after failover | route writes to the source endpoint; reconnect on failover |
| `1203 User already has more than 'max_user_connections'` | per-user cap reached | shrink pools; raise cap deliberately |

## 7. Checklist

- [ ] Pool size × max instances fits under `max_connections` (or `max_user_connections`) with headroom.
- [ ] Pools have acquire timeout, max lifetime below `wait_timeout` and LB timeouts, and validation.
- [ ] Clients created once per process, after any fork.
- [ ] Connections and transactions released on every path.
- [ ] A proxy for serverless or very large fleets; session state kept minimal.
- [ ] Separate users and limits per workload.
- [ ] TLS verified in production connection strings; drivers support `caching_sha2_password`.
- [ ] Connection charset is `utf8mb4` (`charset=utf8mb4` in the DSN), not left to defaults.
