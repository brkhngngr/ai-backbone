# `just browser`: try a small accessibility-tree browser CLI beside it

Labels: `help wanted`
Backlog: n-a74aca

## What is wanted

`just browser` drives a visible Chromium window for console work and walk
checks. A small Rust command-line browser (agent-browser, Apache-2.0) can take
cheap accessibility-tree snapshots, which may cost the model less than
screenshots. Wanted: a trial, not a replacement. Measure it on two or three real
pages against what `just browser` gives (size of what the model reads, time,
what it misses) and report.

## Where it lives

- `.ai-backbone/core.just`: recipes `browser` and `browser-close`.
- `.ai-backbone/browser.mjs`: the current driver.
- `.agents/skills/console-window/SKILL.md`: how the window is used.

## How to test

- A dated note in the issue with the tool's version, the pages, and the numbers.
- If it is worth adding: a separate pull request with the recipe, its checks,
  and the dependency named and argued in the pull request.

## Acceptance

- The comparison is in the issue, measured on a named version, with a yes or no
  recommendation.
