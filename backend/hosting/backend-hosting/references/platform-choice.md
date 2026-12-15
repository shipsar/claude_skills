# Choosing a hosting platform

## The options

| Platform type | Examples | Best for | Costs and limits |
| --- | --- | --- | --- |
| Edge workers / isolates | Cloudflare Workers, Deno Deploy, Vercel Edge Functions | Low-latency global APIs, request routing, auth at the edge, lightweight logic | Runtime limits (CPU time, memory, no arbitrary native modules), must reach databases efficiently (regional placement, pooling) |
| Serverless functions | AWS Lambda, Google Cloud Functions, Azure Functions, Vercel/Netlify functions | Spiky or low traffic, event handlers, glue code, scheduled jobs | Cold starts, execution time limits, connection storms to databases, per-invocation cost at high steady load |
| Managed containers (serverless containers) | Google Cloud Run, AWS App Runner / ECS on Fargate, Azure Container Apps | Most web APIs and workers; any language; scale to zero or steady load | Less control than Kubernetes; per-platform quirks for networking and jobs |
| PaaS | Render, Fly.io, Railway, Heroku, Azure App Service, Elastic Beanstalk, Google App Engine | Small teams who want git-push deploys and managed add-ons | Price at scale, platform-specific limits, less network control |
| Kubernetes (managed) | EKS, GKE, AKS, DigitalOcean Kubernetes | Many services, a platform team, need for custom networking, sidecars, operators | High operational cost; needs real expertise for upgrades, security and networking |
| VMs | EC2, Compute Engine, Azure VMs, Hetzner, DigitalOcean droplets | Special hardware or OS needs, legacy apps, cost-sensitive steady load with ops skills | You patch, scale, secure and monitor everything |

## Decision guide

Answer these, then pick the simplest row that satisfies all of them.

1. **Traffic shape:** spiky or near zero most of the time → serverless or scale-to-zero containers. Steady and high → containers or VMs (per-request pricing gets expensive).
2. **Latency:** global users who need very low latency for simple logic → edge. Most APIs are fine in one region near the database.
3. **Runtime needs:** long-running requests, WebSockets, background processes, large memory, native libraries, GPUs → containers or VMs (check function and edge limits first).
4. **Database location:** compute should sit near its primary database. A global edge function that calls a single-region database on every request often ends up slower than a regional server.
5. **Team:** no dedicated ops people → PaaS, managed containers or serverless. A platform team and many services → Kubernetes can be worth it.
6. **Compliance and networking:** private networking to existing systems, data residency, fixed egress IPs → check the platform supports them before choosing.
7. **Cost:** estimate monthly cost at expected and 10× load, including database, egress, logs and NAT gateways, which often exceed compute.

Default for a typical product team: managed containers or a PaaS for the API and workers, a managed relational database, managed Redis if needed, object storage for files, a managed queue, a CDN in front.

## Serverless specifics

- Keep handlers small; initialize clients outside the handler so warm invocations reuse them.
- Databases: use a connection pooler or a data API made for serverless; cap concurrency so you can't open more connections than the database allows.
- Cold starts: smaller bundles, fewer heavy imports, provisioned or minimum instances for latency-critical paths.
- Timeouts: function timeout below the caller's; long work goes to a queue or workflow service.
- Background work after the response must use the platform's mechanism (for example, `waitUntil` on edge runtimes) or a queue; otherwise it may be cut off.
- Idempotency: event sources retry; handlers must tolerate duplicates.

## Edge specifics

- Treat each request as isolated; don't keep request state at module level (it can leak between requests).
- Stream large bodies instead of buffering.
- Use the platform's bindings for storage, queues and other services instead of calling its public REST API from inside.
- Use the platform's crypto APIs for secure random values and constant-time comparisons.
- Keep compatibility dates or runtime versions current and test upgrades.
- Use smart placement or regional hints to run near the database when most work is database calls.

## Kubernetes specifics (if you must)

- Use a managed control plane; keep it upgraded on a schedule.
- Every workload: resource requests and limits, liveness, readiness and startup probes, a PodDisruptionBudget, at least two replicas across zones for anything critical, non-root security context, read-only root filesystem where possible.
- Package with Helm or Kustomize; deploy with GitOps (Argo CD, Flux) or a pipeline, never `kubectl apply` by hand to production.
- NetworkPolicies to default-deny; secrets from an external secret manager; image pull from a private registry with scanning.
- Autoscale pods (HPA on CPU, concurrency or custom metrics) and nodes (cluster autoscaler or Karpenter-style provisioning).

## Moving platforms

- Containerize first; a container runs on almost every option above.
- Run the new platform in parallel; shift traffic gradually with DNS weights or a load balancer; keep the old one ready to take traffic back.
- Move the database last and separately, with replication and a planned cutover window.
