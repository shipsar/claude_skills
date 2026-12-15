# Connections and pooling

Each connection costs the server memory (on the order of 1 MB) and a thread. Most connection incidents come from creating clients repeatedly or from pools sized without counting app instances.

## Contents

1. How drivers connect
2. Too many connections
3. Pool exhaustion and wait timeouts
4. `MongoServerSelectionError` and failover errors
5. Serverless and edge functions
6. Timeouts that matter
7. Connection string checklist

## 1. How drivers connect

- One `MongoClient` per process, created at startup and reused. It is thread-safe and manages a pool per server.
- Default `maxPoolSize` is 100 per server in most drivers; `minPoolSize` defaults to 0.
- Drivers also open monitoring connections to each member (one or two per member, depending on the driver and server version), on top of the pool.
- Total connections at a server ≈ app instances × (pool in use + monitoring). Ten instances with a full pool of 100 is 1,000 connections at the primary.

## 2. Too many connections

**Symptoms.** `connections.current` climbing toward `connections.available`; Atlas connection limit alerts; server memory growing; `connection refused because too many open connections`.

**Diagnose.**

```js
db.serverStatus().connections
// who is connected (group by client app or remote host)
db.currentOp(true).inprog.reduce((m, o) => {
  const k = (o.appName || "unknown") + " " + (o.client || "").split(":")[0]
  m[k] = (m[k] || 0) + 1; return m
}, {})
```

**Causes.**
- A new `MongoClient` per request, per job, or per serverless invocation (and never closed).
- Hot reload in development creating a new client on every reload.
- Pools sized large per instance while autoscaling adds instances.
- Connections leaked by code that opens clients in helpers.

**Fix.** Create the client once (module scope, dependency injection singleton); in development cache it on a global to survive hot reloads. Size `maxPoolSize` so that instances × pool stays under the limit with headroom; most apps need far fewer than 100 per instance. Set `appName` in the connection string so connections can be attributed. On Atlas, the tier sets the connection limit; shared and flex tiers are low.

## 3. Pool exhaustion and wait timeouts

**Symptoms.** `MongoWaitQueueTimeoutError` / `Timed out while checking out a connection from connection pool`; latency spikes while server CPU is low.

**Causes.** Slow queries holding connections; too small a pool for the concurrency; transactions or cursors left open; synchronous work blocking while holding a session.

**Fix.** Fix slow operations first (see `indexing-and-query-performance.md`). Close cursors (iterate to the end or call `close()`); end sessions. Raise `maxPoolSize` only after confirming the server has headroom. Set `waitQueueTimeoutMS` (or `timeoutMS`) so requests fail fast instead of piling up. `maxConnecting` limits how many connections are opened at once (default 2), which smooths connection storms.

## 4. `MongoServerSelectionError` and failover errors

**Symptoms.** `MongoServerSelectionError: Server selection timed out after 30000 ms`, `not primary`, `NotWritablePrimary`, errors for a few seconds during maintenance.

**Causes and checks.**

| Cause | Check |
| --- | --- |
| Network or firewall; IP not on the Atlas access list | Can the host reach the port? Atlas Network Access list |
| Wrong replica set name, or connecting to one member with `directConnection` | Connection string `replicaSet`, members in `rs.status()` |
| DNS SRV lookup failing (`mongodb+srv://`) | `nslookup -type=SRV _mongodb._tcp.<host>` |
| TLS mismatch (certificate, CA, hostname) | Driver logs; `tls=true` and CA settings |
| Election in progress (normal during maintenance, usually a few seconds) | `rs.status()`, server logs |
| No member matches the read preference or tags | Read preference vs available members |
| Auth failure reported late | `authSource`, user and mechanism |

**Fix.** Make retryable reads and writes on (defaults). Handle short failover windows with retries in the app; a well-configured replica set elects a new primary in seconds (`electionTimeoutMillis` default 10 seconds). Lower `serverSelectionTimeoutMS` only if you prefer fast failure to waiting.

## 5. Serverless and edge functions

**Symptoms.** Connection counts spike with traffic; cold starts slow; connections linger after functions finish.

**Fix.**
- Create the client **outside** the handler so warm invocations reuse it.
- Use a small `maxPoolSize` (a handful) per function instance, because each instance serves one request at a time; many concurrent instances multiply connections.
- Set `maxIdleTimeMS` so idle connections close.
- Don't call `client.close()` at the end of each invocation in a reused container.
- Consider the platform's connection limits and, for very spiky workloads, an HTTP data API layer or a service between functions and the database.

## 6. Timeouts that matter

| Option | What it bounds |
| --- | --- |
| `serverSelectionTimeoutMS` (default 30 s) | Waiting for a suitable server |
| `connectTimeoutMS` | Opening a TCP/TLS connection |
| `socketTimeoutMS` | Waiting on a socket read; 0 means no timeout (default in many drivers). Don't set it lower than your slowest legitimate operation |
| `waitQueueTimeoutMS` | Waiting for a pooled connection (driver dependent) |
| `maxTimeMS` (per operation) | Server-side execution time; the server stops the work |
| `timeoutMS` (client-side operation timeout, newer drivers) | Whole operation including retries and selection |
| `maxIdleTimeMS` | Closing idle pooled connections |
| `heartbeatFrequencyMS` | How often monitors check members |

## 7. Connection string checklist

- [ ] One client per process, created once.
- [ ] `appName` set.
- [ ] `maxPoolSize` sized from instances × concurrency, under the server limit.
- [ ] `retryWrites=true` and `retryReads=true` not disabled.
- [ ] `w=majority` (or default) for important data.
- [ ] `readPreference` deliberate; `primary` for read-after-write paths.
- [ ] `tls=true` (or `mongodb+srv`, which defaults to TLS); certificate validation not disabled (`tlsAllowInvalidCertificates`, `tlsInsecure` off).
- [ ] `authSource` correct; credentials from a secret store, not code.
- [ ] Timeouts set deliberately (`maxTimeMS` on queries).
