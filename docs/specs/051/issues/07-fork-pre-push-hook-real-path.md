# Fork hooks: a pre-push hook must name the shell's real path, never a temporary worktree's

Labels: `help wanted`
Backlog: n-316de3

## What is wanted

In a forks shell each fork under `repos/<name>/` gets hooks that call back into
the shell (`just -f <shell>/Justfile ...`). The hook folder belongs to the fork's
git directory, which every worktree of that fork shares. When a `just delegate`
job runs in a temporary worktree, the hooks are written again with that
worktree's path. Once the worktree is gone, every push from the fork fails.

Wanted: the hooks always name the shell's real path, whichever worktree writes
them, or a worktree never rewrites them.

## Where it lives

- `.ai-backbone/core.just`: `_shell-hooks` (it takes `root=$(pwd -P)` and writes
  pre-commit, commit-msg and pre-push into the git directory's hooks folder);
  `fork-push` and `hooks-install` call it.
- `.ai-backbone/core.just`, recipe `delegate`: where a job prepares its worktree.
- `.ai-backbone/forks-test.sh`: fixture forks shells.

## How to test

- In `forks-test.sh`: run the hook writer from a second worktree of the shell,
  remove that worktree, and check that the fork's pre-push hook still names the
  first shell and a push to a local bare remote succeeds.
- `just self-test` before sending.

## Acceptance

- After a delegate job's worktree is removed, `just fork-push` from the shell
  still passes its hooks, with a test that was red before the fix.
