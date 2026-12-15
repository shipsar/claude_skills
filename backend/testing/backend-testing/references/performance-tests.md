# Performance tests with k6

## Contents

1. Kinds of performance test
2. Before you write a script
3. A k6 script with thresholds
4. Workload models: virtual users or arrival rate
5. Validating a script before a real run
6. Reading results
7. Running in CI and on a schedule
8. Mistakes to avoid

## 1. Kinds of performance test

| Test | Load | Question it answers |
| --- | --- | --- |
| Smoke | 1 to a few users, a minute | Does the script work and is the baseline sane? |
| Average load | Expected normal traffic | Do we meet the latency and error targets on a normal day? |
| Stress | Above normal, ramped | How do we behave near and past the expected peak? |
| Spike | Sudden jump | Do autoscaling, queues and rate limits cope with a burst? |
| Soak | Normal load for hours | Do memory, connections or disk leak over time? |
| Breakpoint | Ramp until failure | Where is the limit, and what breaks first? |

Microsoft's playbook adds the framing: know the goal (validate a target, find a limit, compare a change), and measure under a production-like environment and data volume, or the numbers mean little.

## 2. Before you write a script

- **Targets** in numbers, from the product or SLOs: "p95 under 300 ms and errors under 1% at 200 requests per second".
- **Environment:** production-like size, data volume and configuration; never production or a shared environment without the owners' agreement. Third parties stubbed with realistic latency.
- **Traffic mix:** which endpoints, in what proportions, with realistic data (many users and ids, not one user hitting one cached row).
- **Observability:** dashboards for the service and its dependencies (CPU, memory, pools, database, queue depth) open during the run.

## 3. A k6 script with thresholds

```js
import http from 'k6/http'
import { check, sleep } from 'k6'
import { SharedArray } from 'k6/data'

const users = new SharedArray('users', () => JSON.parse(open('./data/users.json')))
const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080'

export const options = {
  scenarios: {
    browse: {
      executor: 'ramping-arrival-rate',
      startRate: 10,
      timeUnit: '1s',
      preAllocatedVUs: 50,
      maxVUs: 300,
      stages: [
        { target: 200, duration: '2m' },
        { target: 200, duration: '5m' },
        { target: 0, duration: '1m' },
      ],
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{endpoint:list_orders}': ['p(95)<300', 'p(99)<800'],
    checks: ['rate>0.99'],
  },
}

export default function () {
  const user = users[Math.floor(Math.random() * users.length)]
  const res = http.get(`${BASE_URL}/orders?limit=20`, {
    headers: { Authorization: `Bearer ${user.token}` },
    tags: { endpoint: 'list_orders' },
  })
  check(res, {
    'status is 200': (r) => r.status === 200,
    'has items': (r) => Array.isArray(r.json('items')),
  })
  sleep(1)
}
```

- **Thresholds** make the run pass or fail; k6 exits with a non-zero code when one is crossed (exit code 99), so CI can gate on it.
- **Checks** verify responses are correct, not just fast; a fast stream of 500s is not success.
- **Tags** split metrics per endpoint so one slow route isn't hidden in an average.
- **Use percentiles**, not averages.
- Keep secrets in environment variables (`__ENV`), not in the script.

## 4. Workload models

- **Closed model (virtual users, `ramping-vus`, `constant-vus`):** each user waits for a response before the next request. When the system slows down, the load drops with it, which hides overload.
- **Open model (arrival rate, `constant-arrival-rate`, `ramping-arrival-rate`):** requests arrive at a set rate regardless of response time, like real internet traffic. Use it to test a requests-per-second target. Give it enough `maxVUs`, and watch for k6 warning that it ran out of VUs, which means the test didn't apply the load you asked for.

## 5. Validate before a real run

Grafana's k6 agent skill follows a loop of adapt an example, save, validate, review, with a cap on fix attempts. Its validation idea is worth keeping:

1. `k6 inspect script.js` checks the script parses and shows the resolved options (useful for scenario-based scripts that can't be cut down to one iteration).
2. For simple scripts, a single quick run: `k6 run --vus 1 --iterations 1 script.js`, to see that requests succeed and checks pass.
3. A threshold failure in that quick run (exit code 99) is acceptable at this stage; any other error means the script is wrong.
4. Then run the real profile against the test environment.

If the script still fails after a few fix attempts, stop and look at the target system rather than rewriting the script again.

## 6. Reading results

- Compare against the targets and against the last run of the same test (trend, not a single number).
- Look for the knee: the load where latency climbs steeply. Find what saturated first (CPU, a connection pool, database locks, a downstream rate limit).
- Error rate by status code and endpoint.
- For soak tests: memory, handles, connection counts and latency over time; a steady climb is a leak.
- Write down the environment, data volume, build version and script version with the results, or they can't be compared later.

## 7. CI and schedules

- **Smoke** (a minute, low load) in the PR pipeline for services with performance targets.
- **Average load and stress** nightly or before releases, against a staging environment, with thresholds that fail the job.
- **Soak and breakpoint** on a schedule.
- Store results (k6 outputs to Prometheus, InfluxDB, JSON or Grafana Cloud k6) and alert on regressions.

## 8. Mistakes to avoid

| Mistake | Fix |
| --- | --- |
| Every virtual user requests the same id, served from cache | Realistic data from a `SharedArray` |
| No checks, only timings | `check` every response |
| Averages instead of percentiles | p95 and p99 thresholds |
| Load generator is the bottleneck (CPU maxed on the k6 machine) | Bigger machine or distributed runs; watch k6's own resource use |
| Testing a tiny database | Production-like data volume |
| Load test from a laptop over Wi-Fi | Run from CI or a machine near the target |
| Testing production without agreement | Staging, or production only with owners, limits and a stop plan |
