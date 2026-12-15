# Contract tests between services

## Contents

1. When contract tests pay off
2. Consumer-driven contracts with Pact: the flow
3. Writing consumer tests
4. Provider verification and provider states
5. Publishing, branches and can-i-deploy
6. Message (event) contracts
7. Provider-driven and bi-directional contracts
8. Common mistakes

## 1. When contract tests pay off

Use them when separate deployables talk over HTTP, gRPC or messages and are released independently: a web or mobile app and its API, or service-to-service calls. They replace most cross-service end-to-end tests, which are slow, flaky and fail far from the cause (Microsoft's playbook makes the same point). They don't replace functional tests of the provider: a contract checks the shape and meaning of the conversation, not the business rules.

## 2. The Pact flow

1. The **consumer** writes tests against a Pact mock server: "given this state, when I send this request, I expect this response". Running them produces a pact file.
2. The consumer's CI **publishes** the pact to a Pact Broker or PactFlow, tagged with its version and branch.
3. The **provider's** CI fetches the pacts that matter and **verifies** them against the real provider, setting up each "given" state through a state handler.
4. Results are published back. Before any deploy, **can-i-deploy** asks the broker whether this version is compatible with what is in the target environment.
5. After deploy, **record the deployment** so the broker knows what runs where.

## 3. Consumer tests

```ts
import { PactV4, MatchersV3 } from '@pact-foundation/pact'
const { like, eachLike, regex } = MatchersV3

const provider = new PactV4({ consumer: 'web-app', provider: 'orders-api' })

it('lists the open orders for a customer', () =>
  provider
    .addInteraction()
    .given('customer 42 has open orders')
    .uponReceiving('a request for open orders')
    .withRequest('GET', '/customers/42/orders', (b) => b.query({ status: 'open' }).headers({ Accept: 'application/json' }))
    .willRespondWith(200, (b) =>
      b.jsonBody({
        items: eachLike({ id: like('ord_1'), total: like(1999), status: regex('open|pending', 'open') }),
      }),
    )
    .executeTest(async (mock) => {
      const orders = await new OrdersClient(mock.url).openOrders('42')
      expect(orders[0].status).toBe('open')
    }))
```

Rules, largely from PactFlow's published agent skill:

- Test **your client code** (the real API client class), not a hand-written fetch in the test.
- Use **matchers** (`like`, `eachLike`, `regex`, `integer`, `datetime`) so the contract states types and formats, not one example's exact values.
- Include only the fields the consumer actually uses. Extra fields lock the provider in for no reason.
- **No random data** in pacts (random ids, `Date.now()`): every run would produce a "new" contract.
- One behaviour per interaction; cover error responses the client handles (404, 401, 422) as their own interactions.
- Name provider states as facts ("customer 42 has open orders"), reusable across interactions.

## 4. Provider verification and provider states

```ts
import { Verifier } from '@pact-foundation/pact'

await new Verifier({
  provider: 'orders-api',
  providerBaseUrl: `http://localhost:${port}`,
  pactBrokerUrl: process.env.PACT_BROKER_BASE_URL,
  pactBrokerToken: process.env.PACT_BROKER_TOKEN,
  consumerVersionSelectors: [{ mainBranch: true }, { deployedOrReleased: true }, { matchingBranch: true }],
  enablePending: true,
  publishVerificationResult: process.env.CI === 'true',
  providerVersion: process.env.GIT_SHA,
  providerVersionBranch: process.env.GIT_BRANCH,
  stateHandlers: {
    'customer 42 has open orders': {
      setup: async () => { await seedOrders({ customerId: '42', status: 'open', count: 2 }) },
      teardown: async () => { await clearOrders('42') },
    },
  },
}).verifyProvider()
```

- Verify against the real provider app with its real database (container), not mocks of its own services.
- **Consumer version selectors:** verify the main branch, everything deployed or released, and the matching feature branch.
- **Pending pacts** (`enablePending: true`): a new consumer expectation doesn't break the provider's build until the provider has once verified it.
- **Publish results only from CI**, with the provider's version (git SHA) and branch.
- State handlers set up and tear down data; they must not depend on each other.

## 5. can-i-deploy

```bash
pact-broker can-i-deploy --pacticipant orders-api --version "$GIT_SHA" --to-environment production
# after a successful deploy
pact-broker record-deployment --pacticipant orders-api --version "$GIT_SHA" --environment production
```

When can-i-deploy fails, read the matrix: which consumer version, which interaction, verified or never verified. "Never verified" usually means the provider build that would verify it hasn't run (set up a webhook from the broker to trigger provider verification when a pact changes).

## 6. Message contracts

For events on Kafka, RabbitMQ, SNS/SQS:

- The consumer test describes the message it expects and passes it to the **real message handler function** (the domain-level handler, not the broker client).
- The provider verification calls the **function that builds the message** and checks it matches.
- Version event schemas, add fields only, and keep old consumers working until they're gone. Schema registries (Avro, Protobuf with compatibility rules) do part of this job.

## 7. Provider-driven and bi-directional contracts

When the provider owns an OpenAPI spec and many consumers exist, PactFlow's bi-directional contract testing compares consumer pacts with the provider's spec and its own verification evidence (for example schema-validated API tests). It is lighter to adopt, but only as good as the spec and the provider's tests. PactFlow also publishes Drift for testing a provider against its OpenAPI document.

## 8. Common mistakes

| Mistake | Effect | Fix |
| --- | --- | --- |
| Exact values instead of matchers | Contract breaks on any data change | Matchers for types and formats |
| Testing the mock server, not the client | Proves nothing | Call your real client |
| Provider verifies against stubs | False green | Real app, real database |
| Verifying only `latest` | Misses deployed versions | `mainBranch`, `deployedOrReleased`, `matchingBranch` |
| Publishing verification from laptops | Polluted matrix | CI only |
| No can-i-deploy gate | Breaking changes still ship | Gate every deploy |
| Using contracts to test business logic | Brittle, slow | Functional tests on the provider |
