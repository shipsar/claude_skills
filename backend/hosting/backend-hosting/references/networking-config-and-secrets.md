# Networking, configuration, secrets and infrastructure as code

## Traffic path

```
client ─► DNS ─► CDN / WAF ─► load balancer (TLS) ─► app instances ─► private network ─► database, cache, queue
```

### DNS

- Managed DNS with infrastructure as code; low TTLs (60–300 s) before planned migrations, normal TTLs otherwise.
- CAA records to restrict which authorities may issue certificates.
- Watch for dangling records pointing at deleted resources (subdomain takeover risk); delete DNS when you delete the resource.

### TLS

- TLS everywhere, including between internal services where the network isn't fully trusted.
- Automated certificate issuance and renewal (managed certificates or ACME); alert on expiry anyway.
- TLS 1.2 minimum, 1.3 preferred; HSTS on public web origins.

### CDN and WAF

- Put a CDN in front of public traffic for static assets, caching, TLS termination and DDoS absorption.
- Cache only what is safe to share; authenticated responses `Cache-Control: private` or `no-store`.
- A WAF with managed rules and rate limiting for login, signup, password reset and other abuse-prone endpoints.
- Lock the origin so it only accepts traffic from the CDN or load balancer (allowlisted ranges, authenticated origin pulls, or private connectivity).

### Load balancers

- Health checks against the readiness endpoint.
- Connection draining / deregistration delay at least as long as typical requests.
- Timeouts aligned with the app (load balancer idle timeout above the app's keep-alive, or the reverse per platform guidance, to avoid sporadic 502s).
- Trust forwarded headers (`X-Forwarded-For`, `X-Forwarded-Proto`) only from the load balancer, and configure the framework's proxy trust accordingly.

### Private networking

- Databases, caches and queues have no public IPs; reach them over a private network, VPC peering or private endpoints.
- Security groups / firewall rules: default deny; allow only the specific source and port.
- Egress: know what your app calls out to; restrict where practical; beware NAT gateway costs.
- Admin access through an identity-aware proxy or bastion with short-lived credentials, not open SSH.

## Configuration

- Config comes from the environment (env vars or a config service), not from files baked per environment into the image.
- Validate all config at startup with a schema; exit with a clear message if something required is missing or malformed.
- Separate **config** (URLs, limits, feature flags) from **secrets** (credentials, keys).
- Document every setting: name, meaning, default, which environments set it.

## Secrets

- Store in a secret manager (AWS Secrets Manager or Parameter Store, Google Secret Manager, Azure Key Vault, HashiCorp Vault, Doppler, 1Password, platform secrets such as Wrangler secrets).
- Inject at runtime; the app reads them at startup or fetches on demand with caching.
- Prefer identities over secrets: workload identity / IAM roles / managed identities so the app gets short-lived credentials without a stored key.
- Rotate on a schedule and immediately on suspected exposure; design so rotation needs no code change (support two valid keys during rotation).
- Scan the repo and CI logs for secrets (gitleaks, trufflehog, platform secret scanning); block pushes containing them.
- Never print secrets in logs, error messages, health endpoints or client bundles. Frameworks that expose env vars with a public prefix (`NEXT_PUBLIC_`, `VITE_`) must never be used for secrets.

## Identity and access (cloud IAM)

- Every service has its own identity with only the permissions it needs (specific actions on specific resources).
- Humans use SSO with MFA; production access is time-limited and logged.
- No shared root or admin keys; root account locked away with MFA.
- Separate accounts or projects for production and non-production.
- Review permissions regularly; remove unused ones.

## Infrastructure as code

- Terraform/OpenTofu, Pulumi, CDK, CloudFormation, Bicep, or the platform's own config files: pick one per layer and use it for everything.
- Remote state with locking and encryption; never commit state files (they contain secrets).
- `plan` on every PR, reviewed by a human; `apply` from CI, not laptops.
- Modules for repeated patterns; pinned provider and module versions.
- Scan IaC for misconfigurations (Checkov, tfsec/Trivy, cfn-guard, Conftest/OPA) in CI.
- Tag or label every resource with owner, environment, service and cost center.
- Detect drift (scheduled `plan`) and fix by code, not by console.
