# Backend testing review checklist

Use this to review a PR's tests or a service's whole suite. Report findings as severity, file and line, what is wrong, and the fix.

## Coverage of what matters

- [ ] Every new or changed endpoint has API tests for happy path, auth, authorisation (other user, other tenant), validation and dependency failure (`api-tests.md` §2).
- [ ] Business rules have unit tests with edge cases (boundaries, time, money, empty and huge inputs).
- [ ] Every query, transaction and repository change is tested against the real database engine.
- [ ] Every consumer relationship has a contract test; deploys are gated by can-i-deploy.
- [ ] Message handlers tested for duplicates, ordering and poison messages.
- [ ] Every outbound call has a tested timeout and retry policy.
- [ ] A bug fix comes with a test that failed before the fix.
- [ ] Hot paths changed? A performance check with thresholds is planned or run.

## Quality

- [ ] Assertions on outcomes (responses, stored rows, published messages), not on internal calls.
- [ ] No mocks of the service's own database, repository or domain code in integration tests.
- [ ] No SQLite or in-memory fakes standing in for the production engine.
- [ ] Containers: pinned image versions, dynamic ports, wait strategies, started once per run.
- [ ] Tests isolated: own data, any order, parallel-safe.
- [ ] No `sleep` for async work; polling with deadlines.
- [ ] No real third-party calls; stubs based on real responses, including errors.
- [ ] Injected clock and seeded randomness where outputs depend on them.
- [ ] Test names describe behaviour; failure messages say what broke.
- [ ] No secrets in test code or fixtures.

## Quick greps

```bash
grep -rnE "sleep\(|time\.sleep|Thread\.sleep|setTimeout\(r" test/ tests/ src/ --include=*.{ts,js,py,go,java,kt} 2>/dev/null
grep -rnE "sqlite|:memory:|h2database" test/ tests/ pom.xml build.gradle* package.json pyproject.toml 2>/dev/null
grep -rnE "\.only\(|@pytest.mark.skip|t\.Skip\(|@Disabled" test/ tests/ src/ 2>/dev/null
grep -rnE "FixedHostPortGenericContainer|setPortBindings|5432:5432|3306:3306" test/ tests/ src/test 2>/dev/null   # fixed host ports
grep -rnE "postgres:latest|mysql:latest|mongo:latest|redis:latest" . 2>/dev/null
grep -rn "publishVerificationResult" . 2>/dev/null   # should depend on CI
```
