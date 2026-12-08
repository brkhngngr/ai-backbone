# Agent hooks: keep large tool output on disk and give the model a digest

Labels: `help wanted`
Backlog: n-1d699f

## What is wanted

Long test, build and browser runs print thousands of lines into the model's
context, and long sessions cost more for it. Wanted: one shared hook for every
project that keeps large output on disk under a short handle and hands the model
a digest (the failures and the counts), plus an optional per-session report of
the tokens spent.

This is a feature: please propose the design in the issue first (which hook
events, the size threshold, where the files live and when they are removed,
what the digest keeps for cargo, pytest and Playwright output) and wait for
agreement, as `CONTRIBUTING.md` asks.

## Where it lives

- `.ai-backbone/core.just`: where the project's `.claude/settings.json` hooks are
  written (the subagent-cap hook is the example), and `session-start`.
- `.ai-backbone/agent-cap.sh`: a hook in the house style (bash, fast, no Python).
- `.ai-backbone/budget.py`: the session's usage line.

## How to test

- Self-test checks feeding the hook recorded hook input: small output passes
  through unchanged; large output becomes a handle plus a digest holding every
  failure line; the file is readable by the handle.

## Acceptance

- The agreed design is built with its checks and documented; output under the
  threshold is never changed.
