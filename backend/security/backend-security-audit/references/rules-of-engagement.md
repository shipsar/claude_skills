# Rules of engagement

Ethical hacking is defined by permission and care. These rules keep the audit useful and safe.

## Before starting

- Confirm the user owns the code and systems in scope, or has written authorization from the owner.
- Write the scope down: repositories and paths, services, environments (local, staging), and what's out of scope (production, third-party services, other teams' systems).
- Agree the method: static review of source and config (default), plus optional dynamic testing against a local or staging instance the user runs.
- Agree how findings are shared: privately, to the user only.

## Allowed by default

- Reading source code, configs, IaC, manifests, lockfiles, CI workflows, Dockerfiles, docs.
- Running static analysis and dependency audit tools locally on the code (Semgrep, CodeQL, Bandit, gosec, Brakeman, npm/pip/cargo audit, OSV-Scanner, Trivy, gitleaks, trufflehog). Install tools only with the user's agreement.
- Writing unit or integration tests that demonstrate a vulnerability against the code in a local test environment.
- Sending requests to a local instance of the app.

## Needs the user's explicit go-ahead

- Any request to a shared, staging or production environment.
- Dynamic scanners (ZAP, Burp, nuclei, sqlmap, ffuf) even against staging: they generate load and can change data.
- Creating test accounts or data in shared environments.
- Anything that could trigger alerts, rate limits, account lockouts or emails to real people.

## Never

- Attacking systems not owned by the user or not in scope, including third-party APIs the app calls.
- Denial-of-service testing outside a dedicated, agreed environment.
- Exfiltrating, modifying or deleting real data.
- Using discovered credentials or tokens to access anything.
- Social engineering, phishing or physical testing.
- Leaving backdoors, test accounts or payloads behind.
- Publishing findings or opening public issues.

## Handling sensitive discoveries

- **Live secrets in code or history:** report file, line, type of secret and that it appears live; recommend immediate rotation and history cleanup; never print the full value (show at most a short prefix).
- **Personal data in logs, fixtures or dumps:** report location and data type, not the data.
- **Evidence of an existing compromise** (unknown admin users, web shells, suspicious code): stop, tell the user immediately, and recommend their incident process.

## Proof-of-concept standards

- Minimal: demonstrate the flaw, not the maximum damage. Reading one test record proves an IDOR; dumping a table doesn't add anything.
- Reproducible: a test case or exact request against a local instance.
- Harmless: no destructive payloads (`DROP`, `rm`, fork bombs), no outbound callbacks to infrastructure you don't control; use benign markers (`SELECT 1`, a canary string).
- Removed or contained after use; tests that demonstrate vulnerabilities should become regression tests that assert the fix.
