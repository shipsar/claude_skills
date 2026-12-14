# Branches and commits

## Contents

1. Choosing a branching model
2. Branch names
3. Atomic commits
4. Commit messages
5. Conventional Commits
6. Examples

## 1. Choosing a branching model

| Model | How it works | Fits |
| --- | --- | --- |
| Trunk-based | Short-lived branches (hours to a couple of days) merged to main behind feature flags; main always releasable | Most teams with good CI; continuous delivery |
| GitHub Flow | Branch from main, PR, merge, deploy from main | Web apps and services deployed often |
| Release branches | Main moves on; `release/x.y` branches get only fixes | Mobile apps, libraries and products with several supported versions |
| Git Flow | `develop`, `feature/*`, `release/*`, `hotfix/*` | Rarely needed today; heavy for most teams |

Whatever the model: keep branches short-lived, integrate often, and keep main green.

## 2. Branch names

`<type>/<issue>-<short-description>`, lowercase, hyphens, under about 50 characters:

- `feat/42-user-avatars`
- `fix/318-double-charge-on-retry`
- `chore/upgrade-node-22`
- `docs/api-pagination`

Types match commit types (below). Including the issue number lets hosting tools link them.

## 3. Atomic commits

A good commit:

- does one logical thing (a fix, a refactor, a feature slice), described in one subject line without "and";
- builds and passes tests on its own, so `git bisect` works and any commit can be reverted cleanly;
- separates refactoring from behaviour change (refactor commit first, then the feature commit);
- separates mechanical changes (renames, formatting) from meaningful ones;
- includes its tests in the same commit as the code.

Use `git add -p` to stage parts of files, `git commit --fixup <sha>` plus `git rebase -i --autosquash` to fold fixes into the right commit before the PR is reviewed.

Commits are save points: commit at every green step while working, then tidy the series before review if the project merges commits as they are.

## 4. Commit messages

The classic rules (Chris Beams, Linux and git project practice):

1. Subject line of about 50 characters, at most 72.
2. Imperative mood: "Fix race in order retry", as if completing "This commit will ...".
3. Capitalize the subject (or lowercase after a Conventional Commits type), no trailing period.
4. Blank line between subject and body.
5. Wrap the body at 72 characters.
6. The body explains **why** and what changed at a high level; the diff already shows how.
7. Reference issues and breaking changes in footers.

What a reviewer or future reader needs in the body: the problem, why this approach (and the alternative not taken, if not obvious), side effects, and anything surprising.

## 5. Conventional Commits

Format (version 1.0.0):

```
<type>[optional scope][!]: <description>

[optional body]

[optional footer(s)]
```

- Types: `feat` (new feature, minor version), `fix` (bug fix, patch version), plus `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`.
- A breaking change is marked with `!` after the type or scope, and/or a `BREAKING CHANGE:` footer; it means a major version bump.
- Scope is the area: `feat(checkout): ...`.
- Footers follow git trailer format: `Refs: #42`, `Closes: #42`, `Co-authored-by: Name <email>`, `Reviewed-by: ...`.

Use it when the project does, or when release tooling (semantic-release, release-please, changesets with conventional presets) reads it. Enforce it with commitlint in a `commit-msg` hook and in CI.

## 6. Examples

Good:

```
fix(payments): stop double charge when client retries

The mobile client retries POST /charges on timeout. Each retry created
a new charge because the endpoint ignored the Idempotency-Key header.

Store the key with the charge and return the original response for a
repeated key within 24 hours.

Closes: #318
```

```
refactor(orders): extract price calculation into priceOrder

No behaviour change. Prepares for the loyalty discount in the next commit.
```

```
feat(api)!: require API version header

BREAKING CHANGE: requests without the X-Api-Version header now get 400.
Clients on the old SDK must upgrade to 3.x.
```

Bad: `fix stuff`, `WIP`, `address review comments`, `update files`, `changes`, a subject that lists three unrelated changes.
