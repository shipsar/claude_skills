# Clarify and spec

## Contents

1. Look before you ask
2. Interviewing: one question at a time
3. What to pin down
4. Spec template
5. Writing good acceptance criteria
6. Getting agreement

## 1. Look before you ask

Before the first question, read what's already there: the relevant code, existing patterns, `CLAUDE.md`/`AGENTS.md`, docs, open issues, recent commits in the area. Every question the code could have answered costs the user time and trust.

## 2. Interviewing: one question at a time

- Ask one question per message, the one whose answer most changes the design.
- Offer two to four concrete options with a short trade-off each, and say which you recommend and why. People answer choices faster than open questions.
- Use the user's words for things. Write down terms that matter in a glossary if the domain is new.
- Push on vague words: "fast" (how fast, measured how?), "secure" (against whom?), "simple" (for whom?).
- Follow each branch of the decision tree until it's settled; don't jump between topics.
- Stop when you could write acceptance criteria the user would recognise as their idea. Typical: 3 to 10 questions for a feature.
- If the user wants you to decide, decide, record the choice as an assumption in the spec, and move on.

## 3. What to pin down

- **Goal and why:** the problem, who has it, what success looks like.
- **Users and flows:** who does what, step by step; the main path and the important alternatives.
- **Scope:** what's in, and explicitly what's out (non-goals).
- **Behaviour at the edges:** empty states, errors, limits, permissions, concurrency, offline, time zones.
- **Constraints:** stack, libraries allowed or banned, performance budgets, compatibility, deadlines, cost.
- **Data:** what's stored, migrations, privacy and retention.
- **Interfaces:** APIs, events, UI screens, CLI commands; what other systems depend on.
- **Risks and unknowns:** what might not work; what needs a spike first.
- **How we'll know it works:** tests, metrics, a demo.

## 4. Spec template

Keep it to one or two pages. A long spec doesn't get read.

```markdown
# <Feature name>

## Goal
One paragraph: the problem, who has it, and the outcome we want.

## Scope
In: ...
Out (non-goals): ...

## Users and flows
1. <Actor> does <action> and sees <result>.
2. ...

## Acceptance criteria
- [ ] Given <context>, when <action>, then <observable result>.
- [ ] ...

## Constraints
Stack, libraries, performance, compatibility, security, deadlines.

## Design notes
Key decisions and the option not taken (link an ADR for big ones).
Data model and API changes. Screens or wireframe links.

## Risks and open questions
- Risk / question -> how we'll resolve it (spike, ask X, decide by date)

## Assumptions
- Defaults chosen without the user's explicit answer.

## Verification
How we'll prove it works: tests at which levels, manual checks, metrics.
```

## 5. Writing good acceptance criteria

- Observable from outside: what the user or caller sees, not how the code works.
- Testable: each one can become at least one automated test.
- Specific: numbers and exact messages where they matter ("shows 'Card declined' and keeps the form filled").
- Covers failures and edges, not only the happy path.
- Independent of each other where possible, so they can be built and checked one at a time.

## 6. Getting agreement

Show the spec and ask for a yes or changes. For small features a short summary in chat with the criteria is enough. Once agreed, the spec is the definition of done: the reviewer checks the build against it, and changes to scope update it first.
