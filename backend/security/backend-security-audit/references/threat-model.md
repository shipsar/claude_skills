# Threat model and attack surface

A quick threat model makes the hunt targeted. Spend about a tenth of the audit here.

## 1. Inventory

Write a short table for the system in scope:

| Item | Examples to find in code |
| --- | --- |
| Entry points | Route definitions, controllers, GraphQL schema and resolvers, gRPC services, webhook handlers, queue consumers, scheduled jobs, CLI and admin commands, WebSocket handlers |
| Auth mechanisms | Session middleware, JWT verification, API keys, OAuth/OIDC callbacks, service-to-service auth, admin auth |
| Authorization model | Roles, permissions, policies, ownership checks, tenant scoping, row-level security |
| Data stores | Databases, caches, object storage, search indexes, logs |
| Outbound calls | Third-party APIs, internal services, URL fetchers, email/SMS, webhooks sent |
| Sensitive assets | Credentials, tokens, personal data, payment data, health data, admin functions, money movement, secrets and keys |
| Infrastructure | Dockerfiles, IaC, CI workflows, cloud IAM, network exposure |

A useful trick: list every route with its middleware stack, and mark which ones lack authentication or authorization. Routes added recently or outside the normal router are prime suspects.

## 2. Trust boundaries

Draw (or list) where data crosses from less trusted to more trusted:

- internet → edge/gateway → app,
- app → database (queries built from input),
- app → shell, filesystem, template engine, deserializer,
- app → outbound network (URLs influenced by input),
- tenant A's data ↔ tenant B's requests,
- user ↔ admin functions,
- third-party webhooks and APIs → app (their data is untrusted too),
- CI pull requests from forks → CI secrets.

Every crossing needs validation, authentication, authorization or encoding appropriate to the receiving side.

## 3. STRIDE prompts per entry point

| Threat | Ask | Typical backend findings |
| --- | --- | --- |
| **S**poofing | Can someone act as another user or service? | Missing auth, weak JWT checks, unsigned webhooks, trusting `X-User-Id` headers |
| **T**ampering | Can someone change data they shouldn't? | IDOR on update, mass assignment, price from client, unsigned cookies |
| **R**epudiation | Could an action be denied later? | No audit log for admin or money actions |
| **I**nformation disclosure | Can someone read what they shouldn't? | IDOR on read, verbose errors, over-exposed fields, logs with secrets, open buckets |
| **D**enial of service | Can someone exhaust resources? | No rate limits, unbounded queries, ReDoS, huge uploads, zip bombs |
| **E**levation of privilege | Can someone gain powers? | Role from request body, missing function-level checks, injection to RCE, SSRF to metadata |

## 4. Abuse cases

For each important feature, write one or two "as an attacker, I want to…" stories:

- "...apply the same coupon many times in parallel."
- "...read another customer's invoice by changing the id."
- "...make the server fetch `http://169.254.169.254/` through the avatar-from-URL feature."
- "...upload an SVG with script that runs in an admin's browser."
- "...replay a captured webhook to credit my account twice."

These turn into targeted code reviews and later into security tests.

## 5. Source-to-sink tracing

For each sink type, search for its uses and walk back to the inputs:

| Sink | Look for |
| --- | --- |
| SQL / NoSQL | raw queries, string concatenation or interpolation into queries, query objects built from request JSON |
| Shell | `exec`, `system`, `spawn` with `shell: true`, backticks, `subprocess(..., shell=True)` |
| Filesystem | `open`, `readFile`, `sendFile`, `path.join` with user input; archive extraction |
| Templates | rendering user-supplied template strings; disabling auto-escape |
| Outbound HTTP | fetch/request clients called with URLs or hosts from input |
| Deserialization | native object deserializers on untrusted bytes; YAML loaders that construct objects |
| Redirects | `redirect(url)` with a URL from input |
| Authorization decisions | `if user.role == ...`, ownership checks, tenant filters |
| Crypto | random generation, token creation, password hashing, signature checks |

Then do the reverse: for each entry point, follow its inputs forward to every sink they reach.

## 6. Prioritize

Rank areas by (value of the asset × exposure of the entry point). Unauthenticated endpoints touching sensitive data or powerful sinks come first; internal admin-only code paths come later (but still check that "admin-only" is enforced).
