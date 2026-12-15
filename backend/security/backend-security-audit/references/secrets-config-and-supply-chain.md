# Secrets, insecure defaults, dependencies and infrastructure

The code can be perfect and the system still falls because of a leaked key, a default that fails open, a poisoned package or a pipeline that hands secrets to strangers.

## Contents

1. Secrets in the repo
2. Insecure defaults (fail-open configuration)
3. Dependencies and supply chain
4. CI/CD pipelines
5. Containers
6. Cloud and infrastructure-as-code
7. HTTP security headers and transport
8. Logging and monitoring (A09)

## 1. Secrets in the repo

**Search the working tree and history:**

```bash
rg -n -i "(api[_-]?key|secret|token|passwd|password|private[_-]?key|client[_-]?secret|access[_-]?key)\s*[:=]\s*[\"'][^\"'\s]{8,}"
rg -n "AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}|sk_live_[0-9a-zA-Z]{20,}|rk_live_|ghp_[0-9A-Za-z]{36}|github_pat_|xox[baprs]-|AIza[0-9A-Za-z_-]{35}|-----BEGIN (RSA |EC |OPENSSH |)PRIVATE KEY-----|eyJhbGciOi"
rg --files -uu | rg -i "\.env$|\.env\.|\.pem$|\.key$|\.p12$|\.pfx$|id_rsa|credentials|serviceAccount.*\.json|\.npmrc|\.pypirc"
git log -p --all -S "BEGIN PRIVATE KEY" --oneline | head
```

Dedicated scanners do this better: gitleaks, trufflehog, GitHub secret scanning. Recommend one in CI and as a pre-commit hook.

**Rules when you find one:**

- Report the file, line, and type of secret. Don't print the value; mask it (`sk_live_…9f2a`).
- Never use it to test anything.
- A secret that was ever committed is compromised even if deleted later, because history keeps it. The fix is rotation first, then removal from the code, then (optionally) history rewriting.
- Check whether `.gitignore` covers `.env` and key files, and whether `.env.example` contains only placeholders.

## 2. Insecure defaults (fail-open configuration)

The most dangerous pattern is code that *works* when configuration is missing, by falling back to something insecure. In production a missing env var then quietly turns security off.

**Search:**

```bash
rg -n "(process\.env|os\.environ\.get|os\.getenv|ENV\.fetch|System\.getenv|viper\.Get)\w*\(?[\"'][A-Z_]*(SECRET|KEY|TOKEN|PASSWORD|SALT)[A-Z_]*[\"'][^)]*(\|\||,|\?\?)\s*[\"']"
rg -n "DEBUG\s*=\s*True|debug:\s*true|NODE_ENV\s*!==?\s*['\"]production|app\.debug|FLASK_DEBUG|APP_DEBUG=true"
rg -n "verify\s*=\s*False|rejectUnauthorized:\s*false|InsecureSkipVerify:\s*true|NODE_TLS_REJECT_UNAUTHORIZED|CURLOPT_SSL_VERIFYPEER.*false|ssl\._create_unverified_context"
rg -n "cors\(\)|origin:\s*['\"]\*['\"]|Access-Control-Allow-Origin.*\*|allow_origins=\[\"\*\"\]"
rg -n "(admin|root|test|default|changeme|password|123456)['\"]\s*[,)]" -i
```

**Real when:** the fallback applies in production. Examples:

- `const secret = process.env.JWT_SECRET || "dev-secret"`: any attacker who reads the source can forge tokens if the variable is ever unset.
- Auth middleware that skips checks when an `AUTH_ENABLED` flag is missing.
- An error in the permission check that's caught and ignored, so the request continues (fail open).
- Default admin accounts created on first boot with a known password.
- `DEBUG=True` defaults exposing stack traces, consoles or SQL.

**Fix:** fail closed. Required secrets have no default; the app refuses to start without them (validate config at startup with a schema). Security checks that error out deny the request. Debug is off unless explicitly turned on, and never in production builds.

## 3. Dependencies and supply chain

**Check:**

- A lockfile is committed (`package-lock.json`, `pnpm-lock.yaml`, `yarn.lock`, `poetry.lock`, `uv.lock`, `Pipfile.lock`, `go.sum`, `Cargo.lock`, `Gemfile.lock`, `composer.lock`) and CI installs from it (`npm ci`, `pip install --require-hashes`, `--frozen-lockfile`).
- Known vulnerabilities: run the ecosystem's audit tool or OSV-Scanner (`npm audit`, `pnpm audit`, `pip-audit`, `govulncheck`, `cargo audit`, `bundle audit`, `osv-scanner`). Ask before running installs or tools the project doesn't already use. For each hit, check reachability: is the vulnerable function actually called?
- Risky packages: very new, very few downloads, a single maintainer, recently transferred ownership, names one letter off a popular package (typosquats), install scripts (`preinstall`, `postinstall`) that fetch or run code.
- Over-broad version ranges (`*`, `latest`, `>=`) in manifests.
- Abandoned packages on security-critical paths (auth, crypto, parsing).
- Private package names that could be claimed on the public registry (dependency confusion); scoped names and a registry config that pins the scope.

**Fix:** keep dependencies few; automated update PRs (Dependabot, Renovate) with CI; vulnerability scanning in CI that fails on high and critical; review new dependencies like code.

## 4. CI/CD pipelines

GitHub Actions specifics (similar ideas apply to GitLab CI, CircleCI and others):

**Search:**

```bash
rg -n "pull_request_target|workflow_run" .github/workflows
rg -n "uses:\s*[^@]+@(v?[0-9]+(\.[0-9]+)*|main|master)\s*$" .github/workflows
rg -n "\$\{\{\s*github\.event\.(issue|pull_request|comment|review|head_commit)\.[^}]*(title|body|head_ref|message|name)" .github/workflows
rg -n "permissions:|write-all|contents:\s*write|id-token:\s*write" .github/workflows
```

**Findings to look for:**

- `pull_request_target` or `workflow_run` that checks out and runs the pull request's code. That runs untrusted code with repository secrets and a write token.
- Script injection: `${{ github.event.pull_request.title }}` or similar interpolated directly into `run:` steps. An attacker sets a PR title to a shell command. Fix: pass through an `env:` variable and quote it.
- Third-party actions pinned to a tag or branch instead of a full commit SHA; a moved tag can run new code with your secrets.
- Default token permissions too broad; set `permissions:` at the top to the minimum (`contents: read`) and grant more per job.
- Long-lived cloud keys stored as secrets where OIDC federation would work.
- Self-hosted runners used by public repositories.
- Secrets printed in logs (`set -x`, `echo $SECRET`), or artifacts that contain `.env` files.

## 5. Containers

- Base images from official or verified publishers, pinned by digest for production.
- Runs as a non-root user (`USER` in the Dockerfile); read-only root filesystem where possible; no `--privileged`; no Docker socket mounted.
- No secrets in `ENV`, `ARG` or copied files; they end up in image layers. Use build secrets (`--mount=type=secret`) and runtime injection.
- `.dockerignore` excludes `.git`, `.env`, keys and local data.
- Image scanned for vulnerabilities in CI (Trivy, Grype, platform scanners).
- Minimal runtime image (distroless, slim, alpine where compatible) with no compilers or shells unless needed.

## 6. Cloud and infrastructure-as-code

**Search Terraform, CloudFormation, Pulumi, Kubernetes manifests and Helm charts for:**

- IAM policies with `"Action": "*"` or `"Resource": "*"`, `iam:PassRole` on `*`, or admin attached to application roles.
- Storage buckets public (`acl = "public-read"`, block public access off) without intent.
- Security groups or firewall rules open to `0.0.0.0/0` on database, cache, SSH or admin ports.
- Databases publicly accessible, unencrypted, or without backups.
- Instance metadata service v1 allowed (AWS: `http_tokens = "required"` missing).
- Kubernetes pods running privileged, as root, with host networking or host paths, without resource limits, or with service accounts that have cluster-wide rights.
- Secrets stored in plain manifests or ConfigMaps instead of a secret store.
- Logging and audit trails off (CloudTrail, cloud audit logs, load balancer access logs).

Scanners: Checkov, tfsec/Trivy config, KICS, kube-bench, kubescape. Recommend, don't install without asking.

## 7. HTTP security headers and transport

For responses that browsers render (HTML, and APIs called from browsers):

| Header | Purpose |
| --- | --- |
| `Strict-Transport-Security: max-age=31536000; includeSubDomains` | Force HTTPS |
| `Content-Security-Policy` | Limit script and resource sources |
| `X-Content-Type-Options: nosniff` | Stop MIME sniffing |
| `Referrer-Policy: strict-origin-when-cross-origin` | Don't leak URLs with tokens |
| `X-Frame-Options: DENY` or CSP `frame-ancestors` | Clickjacking |
| `Cache-Control: no-store` on authenticated responses | Keep private data out of shared caches |

Also: cookies `Secure`, `HttpOnly`, `SameSite`; TLS 1.2+ only; no sensitive data in URLs (they're logged everywhere); `Server` and `X-Powered-By` headers removed (low severity on their own).

## 8. Logging and monitoring (A09)

- Authentication events, authorization failures, admin actions, payment events and input validation failures on sensitive endpoints are logged with user, IP, time and request id.
- Logs never contain passwords, tokens, full card numbers, session cookies or unnecessary personal data. Look for `log(req.body)`, `console.log(req.headers)`, `logger.info(user)`.
- Alerts exist for bursts of failed logins, access-denied spikes, and unusual admin activity.
- Logs are tamper-resistant and retained long enough to investigate.
