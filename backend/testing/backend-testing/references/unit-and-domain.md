# Unit tests for domain logic

## Contents

1. Shape code for unit tests
2. Test doubles: which and when
3. Time, ids and randomness
4. Table-driven and property-based tests
5. Examples by language
6. Anti-patterns

## 1. Shape code for unit tests

Keep business rules in plain functions and classes that take values and return values. Handlers, consumers and repositories call them. A rule that can only be tested by booting the server is in the wrong place.

```
handler (HTTP) -> service (orchestration, transactions) -> domain (pure rules)
                                 |-> repository (DB)     |-> clients (other services)
```

Unit test the domain thoroughly. Test the service with real repositories in integration tests, or with simple in-memory fakes of the repository interface when the rule under test is orchestration, not SQL.

## 2. Test doubles

| Double | Use for | Avoid |
| --- | --- | --- |
| Fake (working in-memory implementation) | Repositories in service-level unit tests, clocks, id generators | Replacing the real database in tests of query logic |
| Stub (returns canned answers) | Third-party responses, other services | Stubbing your own domain code |
| Mock (verifies calls) | Checking that a side effect was requested (email sent, event published) when the effect itself can't be observed | Asserting the exact sequence of internal calls |
| Spy | Counting calls to a real object | Replacing assertions on outcomes |

Prefer asserting on outcomes (returned value, stored state, published message) over asserting that a method was called. Tests that mirror the implementation's calls break on every refactor and pass when behaviour is wrong.

## 3. Time, ids and randomness

- Inject a clock (`now()` function or `Clock` interface). Never read the system clock in domain code.
- Inject id generators and random sources; seed them in tests.
- Test boundaries: midnight, month ends, leap days, daylight-saving changes, time zones other than UTC, expiry exactly at the limit.
- Money: integer minor units or a decimal type; test rounding and currency with no minor unit.

## 4. Table-driven and property-based tests

Table-driven tests keep many edge cases readable:

```go
func TestShippingCost(t *testing.T) {
	cases := []struct {
		name   string
		weight int
		zone   string
		want   int
	}{
		{"free over threshold", 5000, "domestic", 0},
		{"just under threshold", 4999, "domestic", 699},
		{"international", 100, "intl", 1999},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			if got := ShippingCost(tc.weight, tc.zone); got != tc.want {
				t.Fatalf("got %d, want %d", got, tc.want)
			}
		})
	}
}
```

Property-based tests (Hypothesis for Python, fast-check for JavaScript, `rapid` or `testing/quick` for Go, jqwik for Java) find inputs you did not think of. Good properties: round trips (`decode(encode(x)) == x`), invariants (a total never goes negative), equivalence with a simple reference implementation, idempotency (applying twice equals once).

```python
from hypothesis import given, strategies as st

@given(st.lists(st.integers(min_value=0, max_value=10_000)))
def test_split_bill_never_loses_a_cent(amounts):
    total = sum(amounts)
    parts = split_evenly(total, 3)
    assert sum(parts) == total
    assert max(parts) - min(parts) <= 1
```

## 5. Examples by language

**TypeScript with Vitest**

```ts
import { describe, it, expect } from 'vitest'
import { applyDiscount } from './pricing'

describe('applyDiscount', () => {
  it('never discounts below zero', () => {
    expect(applyDiscount({ subtotal: 500 }, { type: 'fixed', amount: 900 })).toEqual({ subtotal: 500, discount: 500, total: 0 })
  })
  it('rejects an expired code', () => {
    const now = new Date('2026-12-15T10:00:00Z')
    expect(() => applyDiscount({ subtotal: 500 }, { type: 'percent', amount: 10, expiresAt: new Date('2026-12-14T00:00:00Z') }, now)).toThrow('expired')
  })
})
```

**Python with pytest**

```python
import pytest
from billing.proration import prorate

@pytest.mark.parametrize("days_used,days_in_period,price,expected", [
    (0, 30, 3000, 0),
    (15, 30, 3000, 1500),
    (30, 30, 3000, 3000),
    (14, 28, 2800, 1400),
])
def test_prorate(days_used, days_in_period, price, expected):
    assert prorate(days_used, days_in_period, price) == expected
```

## 6. Anti-patterns

| Anti-pattern | Why it hurts | Instead |
| --- | --- | --- |
| Mocking the class under test or its private methods | Tests the mock | Test through the public interface |
| One test per method, named after the method | Misses behaviours and edge cases | One test per behaviour, named after it |
| Asserting call order of collaborators | Breaks on refactor | Assert outcomes |
| Logic in tests (loops and ifs computing the expected value) | Reimplements the bug | Literal expected values |
| Huge shared fixtures | Hidden coupling | Small builders with defaults; set only what the test needs |
| Test-only methods or flags in production code | Untested production paths | Inject dependencies |
| Catch-all `try/except` in tests | Swallows failures | Let it fail or assert the specific error |
