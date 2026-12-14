# Test review checklist

Use this to review the tests in a pull request or audit a project's suite. Report findings as `file:line - problem -> fix`, most severe first.

## Severity order

1. **False confidence:** tests that can't fail, assert nothing meaningful, are skipped or focused, or mock away the behaviour under test.
2. **Missing tests for risk:** changed money, auth, permissions, data writes, migrations or public APIs with no test at the right level.
3. **Flakiness:** sleeps, shared state, real time, network, order dependence.
4. **Wrong level:** edge cases in slow end-to-end tests; logic-heavy code only covered by end-to-end tests; database code tested only with mocks.
5. **Maintainability:** unclear names, giant fixtures, duplicated setup, brittle selectors, snapshot sprawl.

## Pull request review

- [ ] Every behaviour change has a test that fails without the change. (Check: would this test fail if the new code were reverted?)
- [ ] Every bug fix has a regression test that reproduces the original bug.
- [ ] Tests assert on behaviour visible to the caller or user, not on internals.
- [ ] Failure paths, boundaries and permission cases are covered, not only the happy path.
- [ ] No `.only`, `skip`, `xit`, `fixme`, commented-out tests or raised timeouts without a linked reason.
- [ ] No test was weakened, deleted or had its expected value changed just to pass. If one was, the reason is in the PR.
- [ ] No fixed sleeps; waits are on conditions; async work is awaited.
- [ ] Each test creates its own data and cleans up; tests can run in parallel and in any order.
- [ ] Time, randomness and time zones are controlled.
- [ ] External services are stubbed; the project's own database is real in integration tests.
- [ ] UI tests use role, label or text locators; `testID` only where nothing better exists.
- [ ] Snapshots are small and reviewed; large snapshot updates are explained.
- [ ] Test names state the rule being checked.
- [ ] The PR shows the test command run and its result.

## Suite audit

- [ ] One documented command runs the whole suite locally, the same as CI.
- [ ] The suite is green on main, and the time to run it is known.
- [ ] Shape fits the app (see `test-strategy.md`); end-to-end tests are few and cover the critical journeys.
- [ ] Critical modules have branch coverage and pass a mutation spot check.
- [ ] Flaky tests are tracked with owners and deadlines; retries are not hiding them.
- [ ] CI uploads traces, screenshots and logs on failure.
- [ ] Contract or schema-compatibility checks exist between independently deployed services.
- [ ] Accessibility checks run on key pages or screens.
- [ ] Tests run on every target platform: browsers, iOS and Android, supported runtime versions.

## Grep checks

```bash
# focused or skipped tests
rg -n "\.(only|skip)\(|\bxit\(|\bxdescribe\(|test\.fixme|@pytest\.mark\.skip|t\.Skip\(" --glob '!node_modules'
# fixed waits in tests
rg -n "waitForTimeout|sleep\(|time\.sleep|setTimeout\(.*\d{3,}" -g '*test*' -g '*spec*'
# assertions that check once (Playwright)
rg -n "expect\(await .*\.(isVisible|isEnabled|textContent|count)\(\)" -g '*.ts' -g '*.js'
# brittle selectors in e2e
rg -n "locator\(['\"](\.|//|#)" -g '*e2e*' -g '*spec*'
```
