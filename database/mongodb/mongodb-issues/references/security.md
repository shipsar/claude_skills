# Security

MongoDB breaches usually come from two places: query filters built from untrusted input (operator injection), and databases reachable from the internet without authentication. Check both first.

## Contents

1. NoSQL operator injection
2. Server-side JavaScript
3. Authentication and exposure
4. Users, roles and least privilege
5. TLS and network
6. Encryption and sensitive data
7. Auditing and logs
8. Security checklist

## 1. NoSQL operator injection

**What it looks like.** A login endpoint does `users.findOne({ email: req.body.email, password: req.body.password })`. An attacker sends JSON `{"email": "admin@x.com", "password": {"$ne": null}}` and logs in without a password. Query strings can do the same in frameworks that parse `password[$ne]=` into objects.

Other forms: `$gt: ""` to match anything, `$regex` to probe values character by character, `$where` for code execution (section 2), user-controlled field names in projections or sorts, user-controlled update documents (`$set` of `role: "admin"`), and aggregation stages from input.

**Diagnose.** Search code for request objects passed into query or update positions:

```bash
rg -n "find(One)?\((req\.(body|query|params)|ctx\.request)" .
rg -n "\$where|\$function|\$accumulator" .
rg -n "updateOne\([^)]*req\.body" .
```

**Fix.**
- Validate the shape and **type** of every input with a schema (zod, Joi, class-validator, Pydantic). `email` must be a string, not an object.
- Cast explicitly: `String(req.body.email)`, `new ObjectId(id)` inside a try.
- Reject objects whose keys start with `$` or contain `.` when they come from users (`mongo-sanitize`, `express-mongo-sanitize`, or a small recursive check).
- Mongoose: `mongoose.set("sanitizeFilter", true)` wraps values so operators in input are treated as literals; also understand `strictQuery` in your version.
- Build updates from an allow-list of fields; never `$set: req.body`.
- Compare password hashes in code (bcrypt, Argon2), never in the query.

## 2. Server-side JavaScript

`$where`, `mapReduce` with JavaScript, `$function` and `$accumulator` run JavaScript on the server. With user input they allow code injection and are slow anyway. Rewrite with query and aggregation operators. Disable server-side scripting where it isn't needed with `security.javascriptEnabled: false` (check nothing in use needs it first).

## 3. Authentication and exposure

**Symptoms of exposure.** Databases replaced with ransom notes, unknown connections, `bindIp: 0.0.0.0` with no auth.

**Check.**

```js
db.adminCommand({ getCmdLineOpts: 1 }).parsed   // net.bindIp, security.authorization
db.adminCommand({ connectionStatus: 1 })
```

- `security.authorization: enabled` on every self-managed `mongod` and `mongos`; `security.keyFile` or x.509 for member authentication.
- `net.bindIp` limited to private interfaces; never exposed to the internet. Since 3.6 the default is localhost only; config files often override it.
- Firewall or security group allowing only app hosts on port 27017. On Atlas, keep the IP access list tight (no `0.0.0.0/0`), prefer private endpoints or VPC peering.
- SCRAM-SHA-256 for passwords; strong, rotated credentials from a secret store; LDAP, Kerberos, x.509 or OIDC/workload identity where available.
- Disable or remove default and test users.

## 4. Users, roles and least privilege

```js
db.getSiblingDB("admin").system.users.find({}, { user: 1, db: 1, roles: 1 })
db.getUsers({ showPrivileges: false })
```

- The application user gets `readWrite` on its own database only (or a custom role with exactly the needed actions). Not `root`, `dbOwner` on `admin`, `clusterAdmin` or `readWriteAnyDatabase`.
- Separate users for migrations (needs index and collection management), reporting (read-only, ideally on a secondary or analytics node) and backups (`backup` role).
- Admin users authenticate from admin hosts only; Atlas database users can be scoped to clusters and given temporary access.
- Review users regularly; remove ones belonging to people who left.

## 5. TLS and network

- `net.tls.mode: requireTLS` for clients and members; valid certificates; clients verify the server certificate (no `tlsAllowInvalidCertificates` or `tlsInsecure` in production).
- `mongodb+srv://` turns TLS on by default; plain `mongodb://` doesn't.
- Disable older TLS versions where the server allows choosing.

## 6. Encryption and sensitive data

- Encryption at rest: Atlas encrypts storage by default (customer-managed keys available); self-managed MongoDB Enterprise and Percona Server for MongoDB offer storage engine encryption.
- Field-level protection for highly sensitive data: Client-Side Field Level Encryption (deterministic encryption allows equality queries) or Queryable Encryption (equality and range queries on encrypted fields in recent versions). Keys live in a KMS, never in code.
- Don't store what you don't need (full card numbers, raw government IDs). Hash or tokenize.
- Redact sensitive fields in logs: the slow query log contains filter values. Log redaction (`redactClientLogData`) exists in Enterprise and Percona builds.
- Backups contain the same data: encrypt them and restrict access.

## 7. Auditing and logs

- Auditing (Atlas, Enterprise, Percona Server for MongoDB) records authentication, role changes and chosen operations. Enable it for admin activity at least.
- Ship logs to central storage; alert on authentication failures, user and role changes, and new IPs.
- Atlas activity feed and access tracking show who connected and changed the project.

## 8. Security checklist

- [ ] Every input that reaches a filter or update is validated for type; `$`-prefixed keys rejected; `sanitizeFilter` on in Mongoose.
- [ ] No `$where`, `$function`, `$accumulator` or JavaScript `mapReduce` with user input; `javascriptEnabled: false` where possible.
- [ ] Updates built from allow-listed fields.
- [ ] Authorization enabled; member authentication with keyfile or x.509.
- [ ] Not reachable from the internet; access list or firewall restricted.
- [ ] App user has least privilege; separate users per purpose.
- [ ] TLS required and verified.
- [ ] Secrets not in code, repos, logs or client bundles; connection strings in a secret store.
- [ ] Sensitive fields encrypted or not stored; backups encrypted.
- [ ] Auditing and alerting on admin actions.
