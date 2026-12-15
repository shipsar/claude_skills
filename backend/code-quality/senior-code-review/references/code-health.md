# Code health and simplification

## What "simple" means

Simple code has few concepts, few branches, few places to look, and names that tell the truth. It is not the shortest code. Clever one-liners, dense chains and nested ternaries are often harder than three plain lines.

## Complexity smells and what to do

| Smell | Why it hurts | Usually better |
| --- | --- | --- |
| Long function doing several things | Hard to test, name and change | Extract steps into well-named functions at one level of abstraction |
| Deep nesting | Hard to follow conditions | Guard clauses and early returns |
| Boolean flag parameters (`send(x, true, false)`) | Callers can't read intent; hidden branches | Separate functions or an options object with named fields |
| Long parameter lists | Easy to swap arguments | Group into a value object |
| Primitive obsession (strings for money, ids, emails) | Validation scattered, mix-ups possible | Small types or value objects with validation at construction |
| God class / "manager" / "utils" | Everything changes it; no clear owner | Split by responsibility; move functions next to the data they use |
| Duplicate logic that must stay in sync | Bugs fixed in one copy only | Extract once the duplication is real (two or three times) and the copies mean the same thing |
| Premature abstraction (interfaces with one implementation, generic frameworks for one use) | Indirection without benefit | Inline it; abstract when the second real case arrives |
| Shotgun surgery (one change edits many files) | Concept scattered | Gather the concept into one module |
| Feature envy (method mostly uses another object's data) | Misplaced behaviour | Move the method to that object |
| Magic numbers and strings | Meaning lost; inconsistent edits | Named constants or config |
| Temporal coupling (must call `init()` before `run()`) | Easy to misuse | Constructor or builder enforces order |
| Mutable shared state | Order-dependent bugs | Immutable data, explicit passing |
| Exceptions for control flow | Surprising paths, slow | Return values or result types for expected outcomes |
| Dead code, commented-out code, unused flags | Noise; false leads when debugging | Delete it; git remembers |

## Naming

- Names come from the domain language ("invoice", "settlement"), not from implementation ("data", "info", "handler2").
- Functions are verbs that say what they do and whether they have side effects (`calculateTotal` versus `saveTotal`).
- Booleans read as questions (`isActive`, `hasAccess`).
- A name that needs a comment to explain it is the wrong name.
- Units in names when ambiguous (`timeoutMs`, `amountMinor`).

## Comments and docs

- Explain **why**: the business reason, the non-obvious constraint, the bug this guards against, the link to the issue.
- Don't narrate **what** the code obviously does.
- Keep docstrings on public interfaces accurate: inputs, outputs, errors, side effects.
- A wrong comment is worse than none. Update comments with the code.

## Simplifying safely

1. Make sure tests cover the behaviour (add characterization tests if not).
2. Make one kind of change at a time: rename, extract, inline, move. Run tests between steps.
3. Keep refactors in separate commits or PRs from behaviour changes, so reviewers can see that behaviour didn't change.
4. Preserve observable behaviour exactly, including error types, log lines other people rely on, and performance characteristics.
5. Follow the codebase's conventions even where you'd choose differently elsewhere; consistency beats local preference.
6. Stop when the code is clear. Simplification that spreads to unrelated files is a separate task.

## Design principles, briefly

- **Single responsibility:** a module has one reason to change.
- **Depend on abstractions at boundaries:** domain code talks to interfaces; adapters implement them.
- **Composition over inheritance** for sharing behaviour.
- **Make illegal states unrepresentable:** types and constructors that can't hold invalid data.
- **Functional core, imperative shell:** pure logic in the middle, I/O at the edges; easier to test.
- **YAGNI:** build what's needed now; leave seams, not features, for the future.
- **Fail fast:** validate early, assert invariants, crash loudly on impossible states rather than continuing with bad data.

## Signals of healthy code

- New team members can find where a feature lives quickly.
- Most changes touch one module.
- Tests run fast and fail for real reasons.
- Bugs are found near where they're caused.
- Deleting a feature means deleting a folder, not hunting through many.
