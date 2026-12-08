# Sandboxed workers: a way for a job to use one command-line tool's own sign-in

Labels: `help wanted`
Backlog: n-4dc87b

## What is wanted

With `DELEGATE_SANDBOX=on` the operating system refuses a worker every read of
credential folders and every write outside its worktree. That is the point, but
a job that needs one paid command-line tool (an asset generator, say) cannot read
that tool's sign-in ("No API key") and cannot write its results into the
project's `brain/` folder. Such jobs cannot run in a worker today.

Pick one and argue it in the issue first: (a) a per-job allow for exactly one
tool's config folder and one `brain/` subfolder, named in the job and printed in
its report; or (b) the delegate skill and the brief say such jobs are run by the
managing session, not a worker. (b) is the small one.

## Where it lives

- `.ai-backbone/core.just`: recipe `delegate` (`DELEGATE_SANDBOX`) and `_sandbox`, which
  writes the macOS Seatbelt profile and the Linux bubblewrap arguments; the deny
  lists of credential paths sit there.
- `.agents/skills/delegate/SKILL.md`: the sandbox paragraph.
- `.ai-backbone/self-test.sh`: the delegate lane's sandbox checks.

## How to test

- For (a): checks that the one named folder is readable and the others stay
  refused, on Linux with bubblewrap (macOS by whoever has one).
- For (b): a check that the skill says it.
- `just self-test` before sending.

## Acceptance

- The chosen way is built, documented in the delegate skill, and tested; no
  credential folder becomes readable unless a job names it.
