# Documentation

Public, English, safe to publish. This is the backbone's own documentation;
a project built on it starts with a two-line `docs/README.md` of its own.

| Page | Content |
|---|---|
| [`01-getting-started.md`](01-getting-started.md) | install, set up, first commands, what goes where, what the hidden folders are |
| [`shells.md`](shells.md) | later, not day one: a public project inside a private shell, forks in one shell, many repositories in a group shell |
| [`how-it-works.md`](how-it-works.md) | two pictures GitHub draws by itself, for a person who does not read code: how a note from a project becomes a new version in every project, and the life of one idea |
| [`fleet.md`](fleet.md) | the fleet: a queue of `just delegate` jobs on one machine, the job format, the config and what a lane does (spec 050) |
| [`recall.md`](recall.md) | `just recall <words>`: what `brain/` already says about a topic, the optional Claude Code hook, and when the code map is redrawn |
| [`agent-capabilities.md`](agent-capabilities.md) | which AI agents get rules, skills, session start, permissions and subagent caps — verified vs instruction-only (spec 033) |
| `specs/` | one page per idea, written before the code, `just spec <name>` |
| `adr/` | architecture decisions, one file each, numbered, newest last, `just adr <name>`; one that changes an earlier one: `just adr <name> --amends NNNN` |
| `backlog.md` | what the backbone should do next, one line each, from `just backbone-note "..."` in any project; a built line is ticked and names its commit; `- [?]` lines wait for the maintainer |
| `routine-log.md` | one line per run of the scheduled agent: its only memory, since its sandbox keeps nothing |
| `radar.toml` | what the scheduled agent reads every second run, and how far it has read: `just radar` |

`.ai-backbone/routine.md` is the brief for a scheduled agent that works the
backlog on its own (Claude routine, Cursor cloud agent or a GitHub Action).
`.ai-backbone/templates/routine-project.md` is the same for a project: one task
of the oldest approved spec per run, skipping any box that waits on the
maintainer and naming it in the report. A project is updated from the inside:
its own `just session-start` brings the backbone next to it level with GitHub
(and says why when it cannot), says when the project is behind, and the agent
working there updates it.

Ready language layers live in `.ai-backbone/examples/` and arrive in a project
with `just stack rust`, `just stack swift` or `just stack flutter`; `just stack`
alone lists them.

`just self-test` builds throwaway projects and adopts an existing repo, all in
a temp folder, and checks what a person would see. A git hook runs it whenever
a commit touches the core.

`just projects` lists every project built on this backbone that sits next to it:
backbone version, unsaved work, GitHub address, last save, and what its last
daily check found newer than its pins. A folder that sits somewhere
else is named, one path a line, in `brain/project-roots.txt` (that file stays
on this machine). A missing path is reported, and the same folder is listed once.

Agents keep this folder current: when code changes something described here,
the page changes in the same session.

Anything private, half-formed, or in your own language belongs in `brain/`.

## Skills

Each skill is one folder in `.agents/skills/`; its `SKILL.md` says when an agent
loads it. Claude Code reads the copies `just sync-rules` writes into
`.claude/skills/`.

- [audit](../.agents/skills/audit/SKILL.md): many agents audit a finished phase or a release; every finding is verified first.
- [backbone-dev](../.agents/skills/backbone-dev/SKILL.md): improve the backbone from inside a project: `just backbone-note`, or the fix loop.
- [backbone-update](../.agents/skills/backbone-update/SKILL.md): take a newer backbone without losing the project's own files.
- [console-window](../.agents/skills/console-window/SKILL.md): the person signs in; the agent reads, changes only with approval, verifies, signs out and closes.
- [data](../.agents/skills/data/SKILL.md): the data analyst: a question answered from the product's own numbers, method and limits written down.
- [delegate](../.agents/skills/delegate/SKILL.md): hand one task to a worker with `just delegate`, then accept, fix or drop its branch.
- [design](../.agents/skills/design/SKILL.md): the design principles code follows, and the review checklist.
- [desk](../.agents/skills/desk/SKILL.md): manage the fleet's workers; only with `DESK=on` in `.ai-backbone/fleet.conf`.
- [marketing](../.agents/skills/marketing/SKILL.md): the marketer: who a product is for, its promise, copy, search, ads and launch.
- [research](../.agents/skills/research/SKILL.md): the researcher: a question about the world, every claim with a dated source.
- [session](../.agents/skills/session/SKILL.md): start and end a work session: `just session-start`, the journal, `just session-end`.
- [spec](../.agents/skills/spec/SKILL.md): turn an idea into a one-page spec before code, and get the yes.
- [team](../.agents/skills/team/SKILL.md): the roles an agent takes on, and how work passes between them.

## Words

| Word | Meaning |
|---|---|
| worker | a second agent CLI given one task by `just delegate`, on a branch of its own |
| desk | the session that manages workers: it hands out the tasks and accepts, fixes or drops what comes back |
| fleet, lane | the fleet is the queue of `just delegate` jobs on one machine ([fleet.md](fleet.md)); a lane is one running job, in a worktree of its own |
| shell | a private folder around public repositories ([shells.md](shells.md)) |
| cloud | the backbone's branch where work waits for the checks; green on Linux and macOS, it moves to `main` |
| radar | the scheduled reading of other tools' changelogs: `docs/radar.toml`, `just radar` |
