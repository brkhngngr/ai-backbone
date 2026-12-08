# Fork drafts: a `comment` kind for a reply on an existing upstream issue or pull request

Labels: `good first issue`
Backlog: n-eee9f2

## What is wanted

In a forks shell, `just fork-draft`, `just fork-approve` and `just fork-post`
write, approve and send an upstream issue or pull request, so nothing reaches
an upstream without the person's approval of the exact text. Only the kinds
`issue` and `pr` exist. A reply on an existing upstream issue therefore had to
be sent by hand with `gh issue comment`, outside the draft record.

Add a kind `comment` whose target is an issue or pull request number. It is
drafted, shown, approved and posted like the other kinds; the approval covers
its exact body.

## Where it lives

- `.ai-backbone/forks.py`: `draft_path` (it refuses any kind but issue and pr),
  `create_draft`, `show_approval`, `approve_draft`, `post_draft` and `forge_post`.
- `.ai-backbone/core.just`: recipes `fork-draft`, `fork-approve`, `fork-post`.
- `.ai-backbone/forks-test.sh`: the tests for drafts; posting goes through a
  stand-in, never the real GitHub API.
- `docs/`: the forks page that lists the kinds.

## How to test

- In `forks-test.sh`: a comment draft is written for a number; a target that is
  not a number is refused; a changed body after approval is refused at post; the
  post goes to `repos/<upstream>/issues/<n>/comments` with the approved body.
- `just self-test` before sending.

## Acceptance

- `just fork-draft <name> comment <number> ...` works end to end against the
  stand-in, and the docs list the new kind.
