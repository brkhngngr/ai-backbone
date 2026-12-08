# `just delegate`: the worker's brief says a worker closes what it opens

Labels: `good first issue`
Backlog: n-c8a9e0

## What is wanted

A worker started by `just delegate` sometimes leaves things running after its
job: an emulator or simulator stays booted for hours, or a load test leaves
dozens of `yes` processes behind. The fleet lane already checks for leftovers
when it ends; the brief every worker reads does not tell the worker the rule.

Add one line to the brief: a test or recipe that boots a simulator, emulator,
browser or app shuts it on exit (a `trap`) unless it was already running, and
a CPU-load helper (`yes`, `stress`) is stopped by its PID in the same command.
Say the same in the delegate skill.

## Where it lives

- `.ai-backbone/core.just`, recipe `delegate`: the `preamble=$(printf ...)` list
  every worker receives (search for "Never begin a command with a variable
  assignment", the line next to it).
- `.agents/skills/delegate/SKILL.md`: the skill text (`just sync-rules` copies it).
- `.ai-backbone/self-test.sh`: the checks named "the preamble <worker> receives
  says never begin a command with a variable assignment" are the pattern to copy.

## How to test

- Add a check per worker (claude, opencode, kimi) beside the existing preamble
  checks: "the preamble <worker> receives says a worker closes what it opens".
- `just self-test-lane delegate`, then `just self-test` before sending.

## Acceptance

- Every worker's preamble holds the line, each with a self-test check that goes
  red when the line is removed.
- The delegate skill says the same rule in one or two sentences.
