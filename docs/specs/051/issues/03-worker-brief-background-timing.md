# `just delegate`: tell a worker that timing tests are slow under background priority

Labels: `good first issue`
Backlog: n-f5ac78

## What is wanted

On macOS an opencode worker runs at background priority (`taskpolicy -b`). The
system then coalesces timers: a 30 ms sleep wakes 100 ms or more late, so a
test that measures time fails inside the worker even on the default branch,
and the worker spends its job chasing a cause that is not there.

The smallest fix: the worker's brief says that a timing test which fails
inside the job is checked once on the default branch before it is called a bug,
and named in the report. (Running the worker's test commands at normal
priority is a larger change; open a separate issue if you want to try it.)

## Where it lives

- `.ai-backbone/core.just`, recipe `delegate`: the `preamble=$(printf ...)` list,
  and where the opencode worker is started under `taskpolicy`.
- `.agents/skills/delegate/SKILL.md`: the skill text; it already says "A red
  walk that passes alone is load".
- `.ai-backbone/self-test.sh`: the preamble checks of the delegate lane.

## How to test

- A check that the preamble opencode receives carries the line.
- `just self-test-lane delegate`, then `just self-test`. This runs on Linux too:
  the check reads the brief, it does not measure timers.

## Acceptance

- The opencode worker's brief names the timing effect and what to do about it,
  with a self-test check.
- The delegate skill says it once.
