# TDD and unit tests

## Contents

1. The red-green-refactor loop
2. Vertical slices, not horizontal layers
3. Bug fixes start with a failing test
4. Anatomy of a good unit test
5. Test doubles: when to use which, and when not to
6. Property-based testing
7. Mutation testing
8. Common unit-test smells

## 1. The red-green-refactor loop

1. **Red.** Write one test for the next small behaviour. Run it. It must fail, and fail for the reason you expect (an assertion about the missing behaviour, not a typo or import error). If it passes straight away, either the behaviour already exists or the test is wrong. Find out which.
2. **Green.** Write the simplest code that makes it pass. Hard-coding is fine at this step if the next test will force the general version.
3. **Refactor.** With all tests green, remove duplication, improve names and structure. Run the tests after each change. Do not add behaviour while refactoring.
4. **Commit** at green. Small commits make a bad step cheap to undo.

Rules that keep the loop honest:

- No production code without a failing test that needs it.
- One failing test at a time.
- If you wrote code before the test, delete it and write the test first. Code written first shapes the test to fit it, and the test then proves little.
- Run the tests yourself; never assume the result.

When TDD is a poor fit: spikes and throwaway prototypes (throw them away after), pure UI layout, and exploratory work where you don't yet know the interface. Write the tests once the design settles.

## 2. Vertical slices, not horizontal layers

Build one thin path through every layer (input, logic, storage, output) and get it green, then widen. Don't write all the models, then all the services, then all the handlers. Each slice should be shippable and demoable on its own. This keeps feedback fast and surfaces integration problems on day one.

## 3. Bug fixes start with a failing test

1. Reproduce the bug by hand and write down the steps.
2. Write the smallest test that shows the wrong behaviour. Run it; it fails.
3. Find the root cause (not the symptom). Fix it.
4. The test passes. Run the whole suite.
5. Ask: where else does the same mistake live? Search for the pattern and test those too.

## 4. Anatomy of a good unit test

```ts
test('applies the 10% loyalty discount only to orders over 100', () => {
  // Arrange
  const order = makeOrder({ subtotal: 120, customer: loyalCustomer() });
  // Act
  const total = priceOrder(order);
  // Assert
  expect(total).toBe(108);
});
```

- The name states the rule, so a failure explains itself.
- One behaviour per test. Several assertions are fine if they describe one outcome.
- Build inputs with small factories that take overrides; avoid huge shared fixtures.
- Assert on outputs and visible effects, not on how the code got there.
- Prefer exact expected values over re-computing them with the same logic as the code.
- Table-driven tests (`test.each`, `pytest.mark.parametrize`) for many input/output pairs.
- Freeze time and seed randomness; inject clocks and ID generators.
- DAMP over DRY: a little repetition that keeps each test readable on its own is better than clever shared helpers.

## 5. Test doubles: when to use which, and when not to

| Double | What it is | Use for |
| --- | --- | --- |
| Fake | A working light version (in-memory repository, fake clock) | Your own ports and adapters; often the best choice |
| Stub | Returns canned answers | Forcing a dependency into a state: error, timeout, empty |
| Mock | Verifies it was called a certain way | Only when the call itself is the behaviour (an email was sent, a payment was requested) |
| Spy | Records calls to a real object | Observing without replacing |

Guidelines:

- Mock at the boundary you don't own: third-party HTTP APIs, payment providers, email, time, randomness.
- Don't mock your own modules to isolate a unit; that tests the wiring of mocks, not your code. Use fakes, or test the modules together.
- Don't mock the database in tests that are about queries. Use a real one (see `integration-and-api-tests.md`).
- If a test needs many mocks, the design has too many dependencies. Say so in the review.
- Keep mocks honest: when a third-party API changes, contract tests or recorded responses should catch it.

## 6. Property-based testing

Instead of examples, state a property that holds for all inputs and let the tool generate hundreds of cases and shrink failures to the smallest example. Tools: fast-check (JS/TS), Hypothesis (Python), proptest (Rust), jqwik (Java), gopter or rapid (Go).

Good properties:

- **Round trip:** `decode(encode(x)) == x` (serializers, parsers, URL builders).
- **Invariant:** sorting keeps the same elements; a balance never goes negative; output is always valid JSON.
- **Idempotence:** `f(f(x)) == f(x)` (normalizers, upserts).
- **Oracle:** the fast version matches the slow obvious version.
- **Commutativity or order independence** where the domain says so.

Use it on parsers, money and date arithmetic, encoders, state machines and anything with security impact.

## 7. Mutation testing

A mutation tool changes your code in small ways (`<` to `<=`, `+` to `-`, removes a call, returns early) and reruns the tests. A surviving mutant is a change no test noticed.

- Run it on the modules where bugs cost most. It is slow on a whole codebase.
- For each surviving mutant, either add a test that kills it or decide it is equivalent (no observable difference) and note it.
- Quick manual version during review: change one comparison or delete one line in the code under test and see whether any test fails.

## 8. Common unit-test smells

- Tests that pass when the code is deleted or returns a constant.
- Assertions only on "not null" or "was called".
- Snapshot tests of large objects that everyone updates blindly.
- Tests that copy the implementation's logic to compute the expected value.
- Logic in tests (loops and conditionals that decide what to assert).
- Tests that depend on run order, real time, the network or the machine's locale and time zone.
- Long setup that hides which input matters.
- Over-specified tests that break on harmless refactors.
