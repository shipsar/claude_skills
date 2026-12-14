# History, conflicts and recovery

## Contents

1. Rebase or merge to stay current
2. Interactive rebase to tidy a branch
3. Resolving conflicts
4. Undoing things
5. Recovering lost work
6. Force pushing safely
7. Secrets and large files in history
8. Useful investigation commands

## 1. Rebase or merge to stay current

- **Your own branch, not yet shared or only shared for review:** `git fetch origin && git rebase origin/main`. Linear history, easier review.
- **A branch others also commit to, or a long-running branch:** `git merge origin/main`. Never rewrite shared history.
- Rebase onto a range when your branch was cut from another feature branch that has since been squash-merged: `git rebase --onto origin/main <old-base> <branch>`.
- Set `git config pull.rebase true` (or `ff only`) to avoid accidental merge commits on pull.

## 2. Interactive rebase to tidy a branch

`git rebase -i origin/main` lets you reorder, squash (`fixup`), reword and drop commits before review. Use `git commit --fixup=<sha>` while working and `git rebase -i --autosquash` to fold them in automatically. Run the tests at each stop if commits must pass individually: `git rebase -i --exec "npm test" origin/main`.

## 3. Resolving conflicts

1. Understand both sides: `git diff`, `git log --merge -p <file>`, and read what each change was for.
2. Resolve to the intended combined behaviour, not by picking "ours" or "theirs" blindly.
3. Watch for semantic conflicts that git doesn't flag: a function renamed on main and called by its old name in your branch, a migration number used twice, a lockfile with mismatched versions (regenerate lockfiles with the package manager rather than hand-merging).
4. Build and run the tests after resolving.
5. `git add` resolved files and `git rebase --continue` (or commit the merge). `git rebase --abort` returns to where you started.
6. Enable `git config rerere.enabled true` to reuse recorded resolutions on repeated rebases.

## 4. Undoing things

| Situation | Command |
| --- | --- |
| Unstage a file | `git restore --staged <file>` |
| Discard local changes to a file | `git restore <file>` (destructive for uncommitted work) |
| Fix the last commit's message or add a forgotten file (not pushed) | `git commit --amend` |
| Undo the last commit, keep changes staged | `git reset --soft HEAD~1` |
| Undo a commit that's already pushed or shared | `git revert <sha>` (adds a new commit; history intact) |
| Revert a merge commit | `git revert -m 1 <merge-sha>` |
| Put aside work in progress | `git stash push -m "msg"`, later `git stash pop` |
| Throw away all local changes (careful) | `git reset --hard <ref>` after checking `git status` and stashing anything wanted |

On shared branches, prefer `revert` over `reset`.

## 5. Recovering lost work

- `git reflog` lists where HEAD has been. Find the commit from before the mistake and `git switch -c rescue <sha>` or `git reset --hard <sha>` on your own branch.
- A deleted branch: find its last commit in `git reflog` and recreate it.
- A dropped stash: `git fsck --no-reflog | grep commit` to find dangling commits, then inspect them.
- Reflog entries expire (90 days by default) and only cover your local clone. Uncommitted, unstashed changes that were discarded can't be recovered by git.

## 6. Force pushing safely

- Only on your own branch, after a rebase or amend.
- Always `git push --force-with-lease` (optionally `--force-if-includes`), which refuses if someone else pushed in the meantime.
- Tell reviewers if you force-pushed during review, or avoid it until review is done.
- Protected branches should forbid force pushes entirely.

## 7. Secrets and large files in history

If a secret was committed and pushed:

1. **Rotate or revoke the secret immediately.** Assume it's compromised; history cleanup doesn't un-leak it (forks, clones, caches).
2. Remove it from the current code and load it from the environment or a secret manager.
3. If required, rewrite history with `git filter-repo` (preferred over `filter-branch`) or BFG, coordinate a force push with everyone, and ask the host to purge cached views.
4. Add a pre-commit secret scanner (gitleaks, trufflehog, GitHub push protection) to stop it happening again.

Large binaries: use Git LFS or keep them out of the repo; removing them later needs a history rewrite.

## 8. Useful investigation commands

- `git log --oneline --graph --decorate --all` - see branch structure.
- `git log -p -S'functionName'` - find commits that added or removed a string.
- `git blame -w -C <file>` - who changed each line, ignoring whitespace and following moves; then read that commit's message and PR.
- `git bisect start; git bisect bad; git bisect good <sha>; git bisect run npm test` - find the commit that introduced a bug automatically.
- `git range-diff origin/main@{1} origin/main HEAD` - compare a branch before and after a rebase.
