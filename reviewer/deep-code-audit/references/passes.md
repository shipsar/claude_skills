# Audit passes

Each pass says what to list, what to compare and what usually turns out to be harmless.

## Contents

1. Entry points against peers
2. Tenant and owner isolation
3. Lifecycle of access
4. Races, retries and partial failure
5. Silent failures
6. Calculations and units
7. Stated rules against code
8. LLM features
9. Architecture and code health
10. Build, deploy and supply chain

## 1. Entry points against peers

List every route, webhook, job, socket event and script. For each, write its authentication, authorization, input validation, rate limit and audit log. Sort them into groups that do the same kind of work, then look at the odd one out.

- A route in a group lacks a check the others have.
- A whole group lacks one, which a comparison inside the group won't show.
- The same router is mounted twice and only one mount has the middleware.
- Middleware is registered after the route, or covers `GET` and not `POST`.
- An older version of an endpoint still works without the newer check.

Usually harmless: the check happens in the service the handler calls. Open it before reporting.

## 2. Tenant and owner isolation

A tenant column on a table isn't isolation. Find the query, key or policy that enforces it on every path. Follow one protected record everywhere it is copied.

- A lookup by id without the tenant, including update, delete, count and nested relations.
- A second id in the request (parent, attachment, assignee) that is stored without checking who owns it.
- Cache, lock, idempotency and deduplication keys without the tenant.
- File paths and signed links that outlive the permission that created them.
- Background jobs that trust the tenant id in the payload.
- With row-level security: tables that have the column and no policy, connections that bypass it, the table owner's exemption, and pooled connections that keep the last tenant's setting.
- Search, exports, logs and error reports that mix tenants.

Usually harmless: the id came from a query that was already scoped in the same function.

## 3. Lifecycle of access

For each stored thing that grants access, list how it is created, renewed, narrowed, ended and deleted. Then check each reader.

- A password change, logout, role change or removal that leaves old sessions or refresh tokens working.
- Single-use codes that can be used twice, or at the same moment.
- Expiry that is written but never checked.
- A cached permission that outlives the permission.
- Another way to reach the same result that skips the second factor or the approval.
- Approval of one version that is then applied to another.

## 4. Races, retries and partial failure

- Read, decide, write without a lock, a condition or a unique constraint.
- A message or webhook delivered twice, late or out of order.
- An external call inside a database transaction, or a database write and a queue publish that can half succeed.
- A retry after a timeout where the first attempt did succeed. This matters most for payments, filings and messages to people.
- A job that crashes between two steps: can it run again, and does anyone find out?
- A lock that expires before the work ends.

Name the interleaving step by step. If you can't, it isn't a finding yet.

## 5. Silent failures

Search for empty catches, catches that return a default, `|| 0`, `?? []`, `.catch(() =>`, ignored promises and skipped rows. For each, ask what the caller believes happened.

- An error that becomes zero, an empty list or "success".
- A partial import, sync or page of results reported as complete.
- Bad configuration that quietly turns a control off.
- A broad catch that hides programming errors along with the expected one.
- A failure that is logged where nobody is alerted.

Usually harmless: best-effort work, such as a cache write, whose failure changes only speed. The severity is the damage done by the false belief, so a default in a financial total ranks far above one in a tooltip.

## 6. Calculations and units

Write the unit of each quantity: currency, minor or major units, net or gross, sign, time zone, inclusive or exclusive end. Then follow it through the formula.

- Floating point used for money, or rounding at the wrong step.
- Net and gross, or two currencies, added together.
- A sign that flips for refunds and credits in one path and not another.
- A rule applied in one branch and missing from its siblings.
- A date boundary that moves with the server's time zone or with daylight saving.

Check the rule against its primary source. Your memory of a tax or legal rule isn't evidence.

## 7. Stated rules against code

List the testable promises in the design, rule files, comments and interface text. For each, find the code that keeps it and the test that would fail if it stopped.

- Stated and missing; stated and done differently; done and stated nowhere.
- A comment that claims two branches match when they don't.
- A feature flag, setting or status that nothing reads.
- A document marked done where the code is a stub.

Work that a plan openly lists as not built is a gap, not a bug. Report it separately.

## 8. LLM features

Prompt injection alone isn't a finding. Show what the injected text achieves.

- Uploaded or third-party text reaches a prompt, and the output triggers an action, a stored decision or a tool call.
- Model output is used as a query, path, URL or HTML without the checks other input gets.
- The model's answer is accepted without a schema check, or a parse failure becomes a default answer.
- Retrieved context isn't filtered by tenant.
- Personal or secret data is sent to a provider without need or agreement.
- No limit on calls, size or cost for one user.

An instruction in a prompt isn't a control. Count only checks made in code.

## 9. Architecture and code health

Look for structure that causes bugs, and show the evidence. Size alone isn't a finding.

- The same rule in two places that have already drifted, or will.
- Two owners for one fact, with nothing to say which wins.
- Dependencies that point the wrong way or form a loop.
- Old and new versions of a system both live, with no date to remove the old one.
- Files that change in most commits and hold several unrelated jobs.
- Dead code that looks alive.
- Risky paths without tests, and tests that would pass if the code were broken.

## 10. Build, deploy and supply chain

- Workflows that run untrusted code with secrets, put event text into shell commands, or hold more permission than they use.
- Actions and base images on tags that can move.
- Secrets in the repository, its history, image layers or browser bundles.
- Containers that run as root; admin tools and debug routes exposed.
- Migrations that run before old code stops, or can't be undone.
- Checks that are skipped, allowed to fail, or don't cover all the code that ships.
