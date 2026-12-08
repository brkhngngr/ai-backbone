# Subagent cap: count agents running at the same time, not agents started

Labels: `help wanted`
Backlog: n-5ef2ba

## What is wanted

`.ai-backbone/agent-cap.sh` is a Claude Code PreToolUse hook that caps how many
subagents one session may start (8 unless set). What is meant is a cap on agents
running at once: a long session may start many over its life, just not too many
together. The hook counts starts.

First measure, then build: which hook event marks a subagent's end (for example
`SubagentStop`), whether a background agent sends it, and which id it carries
compared with the `tool_use_id` the start hook sees. Then the start hook adds one
and the end hook removes one, under the same lock.

## Where it lives

- `.ai-backbone/agent-cap.sh`: the hook (bash 3.2, BSD tools, no Python).
- `.ai-backbone/core.just`: where the hook is written into a project's
  `.claude/settings.json` (search "subagent-cap hook").
- `.ai-backbone/self-test.sh`: the agent-cap checks.

## How to test

- Measure: add a SubagentStart and a SubagentStop hook that append their stdin to
  a file, start one foreground and one background agent, and paste both JSON
  lines (with the Claude Code version) into the issue.
- Then self-test checks: N running agents refuse the next start; one ending lets
  the next start; concurrent calls still count right under the lock.

## Acceptance

- The measurement is in the issue, with the version it was taken on.
- The cap counts live agents, with checks, and the README's wording matches.
