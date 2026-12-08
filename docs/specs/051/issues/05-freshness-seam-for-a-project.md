# `just session-start`: a seam for a project's own freshness lines

Labels: `good first issue`
Backlog: n-92059d

## What is wanted

The FRESHNESS block of `just session-start` shows the local tools and the pins
in `docs/upstream.toml`. A project that deploys to a server also wants lines
about that server: upgradable OS packages, a pending reboot, runtime versions,
image tags against their pins. The backbone cannot know these.

Add a seam: when the project's own `Justfile` has a recipe `freshness-extra`,
`session-start` runs it with a short timeout and prints its output inside the
FRESHNESS block, under the same rule ("behind is the first job"). No recipe, no
output, no error. A failing or slow recipe prints one line saying so.

## Where it lives

- `.ai-backbone/core.just`: recipe `session-start` (the FRESHNESS output) and
  `_freshness-file`; `.ai-backbone/freshness-sweep.sh`.
- `.ai-backbone/self-test.sh`: the session-start checks run in fixture projects.
- `docs/`: the page that explains the FRESHNESS block.

## How to test

- Self-test checks in a fixture project: with a `freshness-extra` recipe its
  lines appear in the block; without it nothing changes; a recipe that fails or
  sleeps past the timeout gives one line and `session-start` still exits 0.
- `just self-test` before sending.

## Acceptance

- The seam works as above, each case has a check, and the docs name the recipe.
