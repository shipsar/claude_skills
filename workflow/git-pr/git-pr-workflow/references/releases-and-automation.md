# Releases and automation

## Contents

1. Semantic versioning
2. Changelogs
3. Release notes
4. Tags and release process
5. Hooks
6. CI gates and branch protection
7. Release tooling

## 1. Semantic versioning

`MAJOR.MINOR.PATCH` (SemVer 2.0.0):

- **MAJOR** for incompatible changes to the public API;
- **MINOR** for backwards-compatible new features;
- **PATCH** for backwards-compatible bug fixes.

Pre-releases: `2.0.0-beta.1`. Versions below 1.0.0 make no stability promise. Define what your "public API" is (HTTP endpoints, SDK functions, CLI flags, config format, database schema for plugins) so "breaking" has a meaning.

Apps that users don't depend on programmatically may use calendar versions or build numbers instead; mobile stores also need a monotonically increasing build number separate from the display version.

## 2. Changelogs

Follow Keep a Changelog (current version 2.0.0, June 2026):

- written for people, not machines;
- an entry for every version, newest first, with its date (ISO format) and a link to the diff;
- changes grouped by type: **Added, Changed, Deprecated, Removed, Fixed, Security**;
- an `Unreleased` section at the top that collects changes as they merge;
- plain, concise wording, since many readers aren't native speakers;
- state the versioning scheme used.

```markdown
## [2.3.0] - 2026-12-14
### Added
- Loyalty discount for orders over 100 (#412).
### Fixed
- Payments no longer charge twice when the client retries (#318).
### Security
- Upgrade image library to fix a decoding vulnerability.
```

Don't dump `git log` into the changelog. Generated changelogs from Conventional Commits are a starting draft; edit them for readers.

## 3. Release notes

Release notes are for users of the product; changelogs are for people integrating or upgrading. Lead with what users can now do, then fixes they'll notice, then anything they must act on (breaking changes, migrations, deprecations with dates). Link to docs.

## 4. Tags and release process

1. Make sure main is green and the changelog's `Unreleased` section is complete.
2. Bump the version (package files, app config, build number).
3. Move `Unreleased` entries under the new version with today's date.
4. Commit (`chore(release): 2.3.0`), create an annotated tag `git tag -a v2.3.0 -m "v2.3.0"` (signed if the project signs), push the tag.
5. Let CI build artifacts from the tag and publish the release with notes.
6. For release branches, cherry-pick fixes with `git cherry-pick -x <sha>` so the origin is recorded, and tag patch releases from the branch.

Never move or delete a published tag; release a new version instead.

## 5. Hooks

Manage hooks with a tool so everyone gets them (Husky or lefthook for JS, pre-commit for Python and polyglot repos):

- `pre-commit`: format and lint staged files (lint-staged), secret scan, block large files.
- `commit-msg`: commitlint for message format.
- `pre-push`: quick tests or type check.

Keep hooks fast (seconds). Anything slow belongs in CI. Hooks are a convenience; CI is the gate, because hooks can be skipped.

## 6. CI gates and branch protection

On the default and release branches:

- require pull requests, with at least one approving review (two for sensitive areas via CODEOWNERS);
- require status checks: build, tests, type check, lint, security scan;
- require branches to be up to date before merging, or use a merge queue;
- forbid force pushes and deletion;
- dismiss stale approvals when new commits are pushed, for sensitive repos;
- require signed commits if the organization does.

## 7. Release tooling

- **release-please** or **semantic-release**: read Conventional Commits, bump versions, write changelogs, tag and publish.
- **Changesets**: each PR adds a small file describing the change and bump type; good for monorepos.
- Mobile: version and build numbers managed by EAS, fastlane or the CI pipeline; store release notes per locale.

Choose one, document it in `CONTRIBUTING.md`, and don't hand-edit what it generates except to improve wording.
