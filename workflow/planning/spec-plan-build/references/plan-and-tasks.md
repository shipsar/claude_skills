# Plan and tasks

## Contents

1. From spec to tasks
2. Task size and shape
3. Ordering
4. Plan template
5. Plans for big or uncertain work

## 1. From spec to tasks

1. List the acceptance criteria.
2. For each, find the thinnest vertical slice that satisfies it end to end (UI or API, logic, storage).
3. Add enabling tasks only where a slice truly needs them first (a migration, a shared component).
4. Add tasks for docs, config, feature flags and cleanup.
5. Check that every criterion maps to at least one task, and every task maps to a criterion or a necessary enabler. Tasks that map to nothing are scope creep.

## 2. Task size and shape

A good task:

- takes minutes to about an hour of focused work;
- leaves the system working and the tests green when done;
- names the files to create or change;
- names the test to write first and the command that proves it passes;
- has a clear "done" a reviewer can check;
- is small enough that a fresh session or subagent could do it from the task text alone.

Split a task if it touches many unrelated files, mixes refactoring with new behaviour, or you can't say how you'll check it.

## 3. Ordering

- **Riskiest first:** the part most likely to change the design (a new external API, a hard algorithm, a migration on big tables). Learn early.
- **Walking skeleton early:** one end-to-end path working, even if bare, before polishing any part.
- **Dependencies explicit:** mark which tasks block which. Tasks without dependencies between them can run in parallel.
- **Refactor before feature:** if the code needs reshaping to take the feature, do that as its own task with tests green before and after, and no behaviour change.
- **Cleanup last but planned:** removing flags, old code paths, temporary logs.

## 4. Plan template

```markdown
# Plan: <feature>   Spec: docs/specs/<feature>.md

## Tasks
### 1. <Short title>            [criteria: AC1]   [blocks: 3]
Files: src/orders/price.ts, src/orders/price.test.ts
Test first: "applies loyalty discount over 100" fails
Do: add discount rule to priceOrder
Done when: `pnpm vitest run src/orders` passes; type check clean

### 2. <Short title>            [criteria: AC2]   [parallel with 1]
...

## Checks to run at the end
- pnpm test, pnpm tsc --noEmit, pnpm lint, pnpm build
- Manual: <steps to try the feature>

## Follow-ups (not in this plan)
- ...
```

Keep the plan in the repo or the task tracker next to the spec, and tick tasks off as you go so anyone can see progress.

## 5. Plans for big or uncertain work

- **Spike first:** a time-boxed throwaway prototype to answer one question ("can the payment provider do partial refunds?"). Write down the answer, delete the spike, then plan.
- **Milestones:** group tasks into shippable milestones, each releasable behind a flag.
- **Decision tickets:** where the path depends on choices not yet made, make each choice its own small task with a deadline, and plan the rest after it's settled.
- **Re-plan at milestones:** what you learned usually changes the later tasks. Update the plan rather than following a stale one.
