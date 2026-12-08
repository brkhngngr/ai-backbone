# Signed history: every way a worker's commits reach the default branch leaves them signed

Labels: `help wanted`
Backlog: n-d53138

## What is wanted

A worker never signs: the job turns signing off in its worktree and marks the
branch. `just delegate-accept` signs the worker's commits before the base moves
on a fast-forward accept, and signs its one commit on a squash accept. A
project whose deploy checks signatures was still refused by unsigned worker
commits, so some way to the default branch skips the signing step.

Wanted: find every path a worker's commits can take to the default branch
(fast-forward accept, squash accept, accept from the delegate branch itself, a
fleet lane's accept, a hand merge the skill warns about) and make each one
either sign or refuse.

## Where it lives

- `.ai-backbone/core.just`: recipe `delegate` (the `delegateUnsigned` mark,
  `commit.gpgsign` off in the worktree) and `delegate-accept` (the `rebase -S -f`
  step and the squash path).
- `.ai-backbone/fleet.sh`: how a lane's branch is accepted.
- `.agents/skills/delegate/SKILL.md`: "Never fast-forward a delegate branch by hand".

## How to test

- Self-test checks with a throwaway SSH signing key in a temporary HOME: for each
  path, the commits that reach the default branch carry a signature, or the
  path refuses and says why.
- `just self-test-lane delegate`, then `just self-test`.

## Acceptance

- No path leaves an unsigned worker commit on the default branch of a repository
  with `commit.gpgsign` on, and each path has a check.
