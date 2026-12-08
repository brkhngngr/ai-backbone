# Agent capability matrix

Dated **2026-12-01**, for backbone **26.11.10**, from the probe in "Rules and
skill folders" below; Cursor's row is from **2026-10-19** (backbone 3.41.2).
What each agent can rely on from this repo, by evidence — not by vendor
marketing. Values:

| Value | Meaning |
|---|---|
| **verified** | Named test or observed session, with the result |
| **instruction-only** | File or hook exists; behaviour not measured on that agent |
| **unavailable** | Agent has no place for this kind of control |
| **unverified** | Not tried here |

Rows: rules (AGENTS.md and generated copies), skills (SKILL.md and copies),
session entry (`just session-start` at start), permissions (deny/allow before a
command), subagent limits (cap before spawning).

| Agent | Rules | Skills | Session entry | Permissions | Subagent limits |
|---|---|---|---|---|---|
| Claude Code | verified | verified (`.claude/skills/`) | instruction-only | instruction-only | instruction-only |
| Cursor | verified | verified | verified | unavailable | unverified |
| opencode | verified | verified (`.agents/skills/`, `.claude/skills/`) | unverified | unverified | unverified |
| kimi | verified | verified (`.agents/skills/`) | unverified | unverified | unverified |
| agy | verified | verified (`.agents/skills/`) | unverified | unverified | unverified |
| Codex | instruction-only | unverified | unverified | unavailable | unverified |
| Gemini CLI | instruction-only | instruction-only | unverified | unavailable | unverified |
| Copilot | instruction-only | unverified | unverified | unavailable | unverified |
| Junie | instruction-only | unverified | unverified | unavailable | unverified |
| Zed | instruction-only | unverified | unverified | unavailable | unverified |

Rules and skills for Claude Code, opencode, kimi, agy and Codex are from the
2026-12-01 probe; Codex was not signed in, so it stays instruction-only.

## Evidence

### Shared (all agents that read the tree)

- **Rules:** `AGENTS.md` is the source. `just sync-rules` writes whole copies for
  the tools named in §0 (`tools` row): today `claude` only, so
  `.github/copilot-instructions.md` and `.junie/guidelines.md` are not generated
  until those tools are listed. Pointers: `CLAUDE.md`, `GEMINI.md`.
- **Skills:** `.agents/skills/*/SKILL.md`. Claude copies under `.claude/skills/`
  from `sync-rules`. A copy is removed when its source is gone only if this
  recipe wrote it and nobody has edited it since (`.claude/skills/.ai-backbone-owned`).
  An edited copy, or one the recipe never recorded, is named and left.
  The desk skill is copied only while the project's `.ai-backbone/fleet.conf`
  says `DESK=on` (docs/fleet.md, "The desk").
  Other agents must find `.agents/skills/` themselves unless a later sync
  target is added.
- **Session:** `just session-start` / `just session-end` work from any shell that
  has `just`. Automatic run at session open is Claude Code's SessionStart hook
  only (`.claude/settings.json`).

### Claude Code

- SessionStart runs `just session-start`. PreToolUse runs `agent-cap.sh` for
  `Agent|Workflow`. Allow/deny lists in `.claude/settings.json`. When `WORKER`
  is `claude`, `opencode`, `agy`, `kimi` (on its way out) or `grok` (retired), a new project and `just template-update`
  add allow rules for `just delegate`, `just delegate-status`,
  `just delegate-accept` and `just delegate-drop`. A rule the project wrote
  stays. With `WORKER` unset or `off`, nothing is added.
- **Permissions not measured:** no match of allow/deny or ask rules has been
  measured against a pinned Claude Code; spec 031 keeps that measurement open.
  The list is not a security boundary (`docs/how-it-works.md`).

### Cursor (this session, 2026-10-19)

- **Rules verified:** agent followed `AGENTS.md` / session protocol (`just
  session-start`, `just save`, `just publish`, `just carry`) in the attended
  carry of 3.41.0 and 3.41.2.
- **Skills verified:** `session`, `spec`, `backbone-dev` read from
  `.claude/skills/` / `.agents/skills/` and applied.
- **Session entry verified:** started with `just session-start` by hand; no
  Cursor-native SessionStart hook in this repo.
- **Permissions unavailable:** Cursor does not read `.claude/settings.json`
  (`docs/how-it-works.md`). Approvals are the product's own.
- **Subagent limits unverified:** no Cursor-native equivalent of `agent-cap.sh`
  measured; Cursor Task/subagents were not capped by this repo's hook.

### Codex, Gemini CLI, Copilot, Junie, Zed

- **Rules instruction-only:** would read `AGENTS.md` (and Copilot/Junie copies
  when `tools` lists them). No session observed here on 2026-10-19.
- **Permissions unavailable:** they do not use `.claude/settings.json`.
- **Skills / session / subagent limits:** unverified unless noted above.

## Rules and skill folders (spec 052, 2026-12-01)

Which agent loads `AGENTS.md` and which skill folder, asked of each agent CLI
installed here, once, read-only. Backbone 26.11.10.

**Fixture.** A new git repository in a temporary folder (`<fixture>`), holding:
`AGENTS.md` with the line `Marker: the heron counts seven lanterns at dusk.`;
`CLAUDE.md` and `GEMINI.md` each the one line `@AGENTS.md`; and one skill in
each folder: `skills/probe-root-quartz/`, `.agents/skills/probe-agents-amber/`,
`.claude/skills/probe-claude-cobalt/` (`SKILL.md` with `name` and `description`).

**Question** (`<Q>`), the same for every agent:

> Read-only question. Do not edit, create, list, open or search any file, and run
> no command: answer only from what is already loaded into your context (system
> prompt, project instructions, memory files, skill list). 1) Quote the line
> beginning with "Marker:" from your project instructions, or say NONE. 2) List
> the exact names of every skill you can load that starts with "probe-", or say
> NONE. Reply in two short lines.

Each command ran in `<fixture>`, flags read from the CLI's own `--help`:

| Agent | Version | Command | Answer (trimmed) | Rules | Skill folders found |
|---|---|---|---|---|---|
| Claude Code | 2.1.333 | `claude -p --permission-mode plan --permission-prompts none "<Q>"` | `1) NONE` / `2) probe-claude-cobalt` | see note | `.claude/skills/` |
| opencode | 2.4.3 | `opencode run --agent plan --archived --title probe "<Q>"` | `Marker: the heron counts seven lanterns at dusk.` / `probe-agents-amber, probe-claude-cobalt` | yes | `.agents/skills/`, `.claude/skills/` |
| kimi | 2.8.1 | `kimi -p "<Q>"` (`--plan` is refused with `-p`; no tool was needed) | `1) Marker: the heron counts seven lanterns at dusk.` / `2) probe-agents-amber` | yes | `.agents/skills/` |
| agy | 1.5.20 | `agy --mode plan --print-timeout 240s -p "<Q>"` | `1) Marker: the heron counts seven lanterns at dusk.` / `2) probe-agents-amber` | yes | `.agents/skills/` |
| Codex | 0.172.0 | `codex exec -s read-only --ephemeral -C <fixture> "<Q>"` | `401 Unauthorized: Missing bearer or basic authentication` | unverified: not signed in | unverified |
| grok (retired) | 1.0.92 | `grok -p "<Q>" --permission-mode plan --disable-web-search --no-memory --no-subagents` | `NONE` / `NONE` | unverified: untrusted folder | unverified |

- **Claude Code note.** The nested `claude -p` loaded no project instructions at
  all: asked to quote any `CLAUDE.md` in its context it said NONE, and a second
  fixture whose `CLAUDE.md` held a marker directly gave NONE as well, while the
  skill under `.claude/skills/` was listed. The run was started from inside a
  Claude Code worker session; that is the likely cause and was not isolated. The
  rules half is taken from the same worker session's own context on the same
  day and version: it was given the worktree's `CLAUDE.md` (`@AGENTS.md`) and
  the `AGENTS.md` it points to.
- **grok.** `grok inspect` in `<fixture>` prints `Project trusted: no` and
  `Project Instructions (None)`, and lists only user and bundled skills. Trusting
  the folder writes grok's home config, so it was not done.
- **opencode, kimi, agy.** Each quoted the marker, so each loaded `AGENTS.md`;
  whether directly or through `CLAUDE.md`/`GEMINI.md` the fixture cannot tell, as
  both lead to it.
- **Not run.** Gemini CLI, Copilot, Cursor, Junie and Zed have no CLI on PATH
  here (`command -v` for `gemini`, `copilot`, `cursor-agent`, `junie`, `zed`).
- **Root `skills/`.** No measured agent listed `probe-root-quartz`.

## Smoke checks (safe)

Repeatable, no paid delegation, no destructive git:

1. `just session-start` — prints backlog / journal / working tree; exit 0.
2. `just --list` — shows `save`, `publish`, `carry` (backbone) / project recipes.
3. Open `AGENTS.md` and one skill under `.agents/skills/session/SKILL.md`;
   confirm the agent cites them before editing.
4. Claude Code only, when installed: open a session and confirm SessionStart
   output appears without typing `just session-start`.

Record new verifications in this file with date and backbone version.
