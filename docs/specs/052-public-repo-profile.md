---
status: approved
approved: 2026-11-29 (the owner)
date: 2026-11-30
---

# 052 — The public repo profile

Builds on 047 (the public repo lives inside a private shell) and 048 (group
shells and `just repo-check`). It is the shape of `repo/` (or `repos/<name>/`),
the part of a project that goes public.

## What

Every public repository built here can be read and contributed to by any coding
agent and any person, and carries no backbone file. Someone who has never heard of
the backbone clones it, reads one file, runs one command, and opens a pull request
that the project accepts. The profile is a fixed list of files, a template for
each in the backbone, a recipe that writes the missing ones, and a check that
refuses to publish when a file is missing or a backbone file or machine path leaked in.

## Why

Since 047 the backbone stays in the private shell, so `repo/` lost the rules an
agent used to find there. Today a public repository has a README and a licence
and little else an outside agent can use: no single rules file, no named test
command, no contribution policy for AI-assisted work. An agent opening it guesses,
and a person who does not use the backbone cannot tell what "done" means. Doing
nothing means outside pull requests that fail CI, and our own rules drifting into
the public tree because there is nowhere else for them to go.

Why here: every public project needs the same files and the same leak check, and
the shell layout that makes the split is the backbone's.

## The profile

What a public repository carries, all of it plain files with no backbone command
in them:

- **`AGENTS.md`, the single source.** Purpose in three lines; the layout (one
  line per top folder); **one command for the fast tests and one for the full
  gate**; conventions (naming, errors, commit style, where generated files go);
  a never-do list (no new dependency without saying why, never hand-edit
  generated files, never commit secrets, never push to main). Under 150 lines;
  longer guidance lives in `docs/` and is linked, not imported.
- **`CLAUDE.md` and `GEMINI.md`**: one line each, `@AGENTS.md`.
- **`skills/<name>/SKILL.md`**: the project's own recipes in the Agent Skills
  format (`name`, `description`, a body, optional `references/`): how to add a
  component, run the platform tests, cut a release. Not the backbone's skills.
  `AGENTS.md` lists each one with a line, so an agent that loads no skills still
  finds them.
- **`docs/`**: `ARCHITECTURE.md`, `docs/specs/` and `docs/adr/` for the
  project's public design (our process notes stay in the shell, as 047 says).
- **`CONTRIBUTING.md`**: one rule set for people and agents, which points at
  `AGENTS.md` for the commands. Its **AI-assisted contributions** section: the
  person who opens the pull request is responsible for every line in it; tests
  are required and the full gate must be green; AI help is disclosed in the pull
  request description (which tool, which parts); a pull request nobody has read
  is closed.
- **One test entry point** that CI and contributors both run, in the stack's own
  tool (`cargo xtask check`, `scripts/check`, `flutter test`), never `just`
  from the shell. The CI workflow calls exactly the two commands `AGENTS.md` names.
- **`.github/`**: `pull_request_template.md` (what, why, how tested, the AI
  disclosure box), `ISSUE_TEMPLATE/` for a bug and an idea, and a
  `good first issue` label created at publish time with the maintainer's approval.
- Also: `README.md`, `LICENSE`, `SECURITY.md`, `CHANGELOG.md`, `.gitignore`
  (the files `repo-check` already asks for).

**What never goes in:** `brain/` or anything from it, specs and ADRs about our own
process, machine paths (`/Users/<x>/`, `/home/<x>/`, `~/Desktop`, `/private/tmp`,
`/Volumes/`, `.cache-wt/`), backbone internals (`.ai-backbone/`, `.agents/`,
`.claude/`, `.junie/`, `lanes/`, `graphify-out/`, backbone recipes such as
`just session-start`, `just save`, `just backbone-note`), personal notes, account
IDs, and the names in `brain/private-names.txt`.

**The reference.** A large public open-source framework's repository (read 2026-11-30):
`AGENTS.md` of 149 lines holding architecture, a table of where to read for each
kind of work, and constraints; `CLAUDE.md` is the single line `@AGENTS.md`;
`CONTEXT.md` is a 64-line glossary with words to avoid; `skills/<name>/` and
`skills/<name>-design-guides/` each hold a `SKILL.md` and `references/`;
`CONTRIBUTING.md` sends agents and people to `AGENTS.md` first; `.github/` has
issue and pull request templates. The profile takes its shape. A `CONTEXT.md`
glossary is optional, for a project with words of its own.

## Which agent reads which folder

Where an agent finds skills on its own decides whether `skills/` at the root is
enough. What this repository has measured or recorded:

| Agent | Reads `AGENTS.md` | Finds skills in | Source |
|---|---|---|---|
| Claude Code | through `CLAUDE.md` `@AGENTS.md` | `.claude/skills/` only | measured on claude-code 2.1.333, 2026-12-01 (rules: a worker session's own loaded context; a nested `claude -p` in the fixture loaded no project file at all) |
| opencode | yes | `.agents/skills/` and `.claude/skills/` | measured on opencode 2.4.3, 2026-12-01 |
| kimi | yes | `.agents/skills/` only | measured on kimi 2.8.1, 2026-12-01 |
| agy | yes (directly or through `GEMINI.md`) | `.agents/skills/` only | measured on agy 1.5.20, 2026-12-01 |
| Codex | **unverified** | **unverified** | unverified: codex-cli 0.172.0 is installed but not signed in (401), 2026-12-01; spec 025 recorded yes and `.agents/skills/` on 2026-10-01 |
| Gemini CLI | **unverified** | **unverified** | unverified: not installed here, 2026-12-01; spec 025 recorded `GEMINI.md` and `.agents/skills/` on 2026-10-01 |
| grok (retired) | **unverified** | **unverified** | unverified: grok 1.0.92 loads no project rules or skills in a folder it has not trusted, and trusting writes its home config, 2026-12-01 |
| Copilot, Cursor, Junie, Zed | **unverified** | **unverified** | unverified: no CLI for them on this machine, 2026-12-01 |

Commands and answers: `docs/agent-capabilities.md`, "Rules and skill folders".
No agent measured on 2026-12-01 found a root `skills/` folder on its own; the
unverified ones are not known.
So the profile keeps `skills/` as the one source, readable by anyone, and lists
every skill in `AGENTS.md`, which every agent above reads. It does not commit
`.claude/skills/` or `.agents/skills/` copies: both are backbone traces today and
would fail `repo-check`. Inside the shell, `sync-rules` links `repo/skills/*` into
the shell's `.claude/skills/` so our own sessions load them. The first task
measures each agent against current versions and dates every row; a row that
cannot be measured stays marked unverified.

## How the backbone writes and checks it

- **Templates.** `.ai-backbone/templates/public/` holds one template per profile
  file, in `code_lang`, with `{{project}}`, `{{fast}}` and `{{gate}}` holes.
- **`just public-profile [name]`** writes into `repo/` (a `layout = "shell"`
  project) or `repos/<name>/` (a group) every profile file that is missing,
  never one that exists, and prints what it wrote and what it left for the agent
  to fill (purpose, layout, conventions). It asks the stack layer for `{{fast}}`
  and `{{gate}}`; with none it leaves the holes and says so. `shell-convert` and
  `group-add` run it after they move a project.
- **`just repo-check`** grows to cover the profile and runs in a `layout = "shell"`
  project too (today it needs `layout = "group"`). PASS/FAIL: every profile file
  exists; `CLAUDE.md` and `GEMINI.md` are the one pointer line; `AGENTS.md` names
  a fast and a full command and the CI workflow runs both; each `skills/*/SKILL.md`
  has `name` matching its folder and a `description`; `CONTRIBUTING.md` has the
  AI-assisted section. Warnings: no `ARCHITECTURE.md`, `AGENTS.md` over 150 lines.
- **The leak check.** Over every tracked file and the outgoing commits: a backbone
  entry (the list above, plus `.claude/` and `graphify-out/` added to today's
  `TRACE_ENTRIES`), a backbone recipe named outside `CHANGELOG.md`, a machine path
  (today's `HOME_PATH` plus `/private/tmp`, `/Volumes/`, `.cache-wt/`), or a
  private name. It prints the file and kind, never the value. **`just publish`
  runs it before it pushes `repo/`** and refuses on any FAIL, next to the secret
  scan of 047; hooks repeat it on commit. Forks (`layout = "forks"`) stay exempt:
  their files are upstream's.

## Not doing

- No rewriting of upstream's files in a fork; forks follow upstream (047).
- No backbone recipe in a public repository, and no `just` requirement for contributors.
- No generated agent-specific copies committed to `repo/`.
- Nothing posted, labelled or pushed without the maintainer's approval.

## Order of adoption

1. A project that is already public and closest to the reference, first.
2. A product before its public launch, so it opens with the profile.
3. The other public projects after that.

Each in its own project session, by the desk, after `just template-update`;
`just public-profile`, fill the holes, `just repo-check` green, then publish with approval.

## Acceptance

- [x] The agent table is measured against current versions, each row dated, the rest marked unverified.
      (2026-12-01: claude, opencode, kimi and agy measured in a fixture; Codex, Gemini
      CLI, grok, Copilot, Cursor, Junie and Zed unverified, each with its reason.)
- [ ] In a fixture shell, `just public-profile` writes every missing profile file into
      `repo/`, overwrites nothing, and `repo-check` then passes once the holes are filled.
      (2026-11-30: the writing half is built and proven in the profile lane of the
      self-test; this box stays open until task 3's `repo-check` covers the profile
      and runs in a `layout = "shell"` project.)
- [x] `repo-check` fails on: a missing `CONTRIBUTING.md` AI section, a `CLAUDE.md` with
      more than the pointer line, a skill whose `name` differs from its folder,
      CI that does not run the gate command `AGENTS.md` names.
      (2026-12-01: groups-test.sh, each alone with its own line: "a CONTRIBUTING.md
      without the AI-assisted section fails", "a CLAUDE.md with more than the
      pointer line fails", "a skill whose name differs from its folder fails",
      "CI that does not run the gate command AGENTS.md names fails".)
- [x] A fixture `repo/` holding `.claude/settings.json`, a `/Users/<x>/` path, a
      `.cache-wt/` path or `just session-start` in `AGENTS.md`: `just publish` refuses,
      names file and kind, prints no value, pushes nothing; with `--no-verify` it still refuses.
      (2026-12-01: `.ai-backbone/public-profile-test.sh` leaks part, `just self-test-lane leaks`: "publish
      refuses .claude/settings.json / a /Users/ path / a .cache-wt/ path / just session-start
      in AGENTS.md / a private name", each committed with `--no-verify`, with "and prints no
      value ..., on stdout or stderr" and "and nothing ... reached the public remote"; the
      hooks in "repo/'s commit hook refuses a backbone entry" and "a plain git push after
      --no-verify meets the pre-push hook".)
- [ ] A person with no backbone clones the fixture's public remote, runs the two
      commands from `AGENTS.md`, and both work.

## Tasks

- [x] Measure the agent/skills table; date it in this spec. (2026-12-01: commands and
      answers in `docs/agent-capabilities.md`, "Rules and skill folders".)
- [x] Templates in `.ai-backbone/templates/public/`, `just public-profile`, tests and docs.
- [x] `repo-check` profile checks and `layout = "shell"` support, tests and docs.
      (2026-12-01: `.ai-backbone/profile_check.py`; groups-test.sh "a complete public
      profile passes in a group" and "in a shell's repo/", "a missing profile file
      fails", "no ARCHITECTURE.md and an AGENTS.md over 150 lines warn", "a forks
      shell is not checked"; docs/01-getting-started.md.)
- [x] The leak check in `just publish` and the hooks, tests and docs. (2026-12-01:
      `.ai-backbone/profile_check.py` (its leak check section) holds the lists, read by `_publish-scan` in range, push and
      staged and by `repo-check`; the leaks lane of the self-test, also "a leak a later commit
      deletes is still refused", "a recipe repo/'s own Justfile defines is not a backbone
      recipe", "a forks shell is not checked" and "repo-check fails graphify-out/, a
      /private/tmp path and a private name from the same lists"; docs/01-getting-started.md
      section 5c; CHANGELOG.)
- [ ] Adopt in each public project in that order (by the desk, one project each).
