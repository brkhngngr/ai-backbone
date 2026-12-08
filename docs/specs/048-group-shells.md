---
status: done
approved: 2026-11-21 (the maintainer: yes to every recommendation; work branches go to the remote before a move)
date: 2026-11-21
---

# 048 — Group shells: one shell, many repositories

Builds on 047 (a public repo inside a private shell; forks share one shell).

## What

A person's projects are grouped into a few shells inside one workspace folder. Each
shell holds the backbone once, its own agent rules, and a private folder per project
for specs, notes and research. Each project is a plain repository in
`repos/<name>/`, with nothing of the backbone in it, public or private alike. The
forks shell of 047 becomes one kind of group shell. One command moves an existing
single-repo project into a group shell, after a dry run that shows every file's new
place and stops on any clash.

```
<workspace>/
  admin/      repos/<company site and console>
  products/   repos/<products and their editions>
  games/      repos/<games and their shared engine>
  labs/       repos/<side projects and personal tools>
  forks/      repos/<other people's projects we contribute to>
```

The group names are the workspace owner's choice; the layout does not depend on them.

## Why

Every single-repo project carries its own copy of the backbone. With twenty projects a
backbone release means twenty carries, and each public repository has to keep backbone
files out of its history. Projects that change together (a product and its editions
pinned to the same core version) live in separate folders with separate memories. A
group shell installs the backbone once per group, keeps every repository standard, and
puts related projects side by side, while each project keeps its own specs and notes.

## Design note

Core helpers stay in the shell. During `group-add`, `group-strip` and
`group-repair`, calls in the repository's `Justfile` and `stack.just` to helpers
defined by the shell's core, but not by the repository itself, are rewritten to
`just --justfile ../../Justfile --working-directory ../.. <helper>`. Local helpers
such as a project's `_version` stay local, direct launchers keep the full helper
behavior, and no backbone file returns to the repository. A shell with no stack
gets `test` and `lint` routes in its own Justfile only when those recipes are not
already defined there or by its stack. The repair uses the same idempotent rewrite,
runs the repository tests and makes one local commit only when a file changed.

## Behavior

### Layout and identity

- `.ai-backbone/project.toml` gains `layout = "group"` and one `[repos.<name>]` table
  per repository: `kind` (`own` or `fork`), `visibility` (`public` or `private`), its
  remote, and for a fork its upstream. 047's `layout = "forks"` is a group whose repos
  are all `kind = "fork"`; it keeps working unchanged.
- Each project has its own folders in the shell: `docs/specs/<name>/` and
  `brain/<name>/` (journal, research, notes, backlog). Spec numbers are per project.
  Shared material (the shell's own specs, shared skills, the group journal) stays at
  the top level.
- `repos/<name>/` is a standard repository: README, LICENSE, CONTRIBUTING, its own CI,
  `docs/adr/` and, if it wants one, its own Justfile. ADRs stay here because project
  tests may read them. Nothing of the backbone is in it.
- Helper checkouts for parallel work live in `lanes/<name>-<n>/` inside the shell, as
  git worktrees of `repos/<name>`, ignored by the shell.

### Commands name the project

- Project recipes take the project as their first argument: `just test <name>`,
  `just lint <name>`, `just spec <name> <title>`, `just delegate <name> "<task>"`,
  `just save <name> "<msg>"`, `just publish <name>`, `just delegate-accept
  <name>`. With one repository the name may
  be left out.
- `just save shell "<msg>"` and `just publish shell` act on the shell itself
  (its own history, its own remote) and touch no repository; a repository
  named `shell` keeps the name. A `just save <name>` also commits the shell's
  own changed files (`.ai-backbone`, `.agents`, `.claude`, `Justfile`,
  `.gitignore`, `AGENTS.md`, `docs/rules`, …) in the shell. With no project
  named, the shell's commit and push hooks (group or forks) lint and test the
  shell itself and never the route to a repository; a shell with no lint or
  test of its own passes. A named save runs that repository's lint.
- `just delegate-accept <name>` routes into `repos/<name>/`: it accepts that
  repository's own delegate branch (its single one, or a refusal naming them
  all) exactly as a single-project accept does — the running-job lock, the
  clean tree, the fast-forward of the default or recorded base, the signing
  and the branch delete all read that repository. `delegate/<…>` and a name
  that is no repository keep the branch form, on the checkout as before.
- A repository under `repos/` that the tables do not list is still namable in
  `test`, `lint` and `save`, and the one-project default must not read its name
  as the message. `publish` and `delegate` keep the validated tables.
- The backbone's own repository is a project of kind `backbone`: found by its
  `.ai-backbone/core.just` and `self-test.sh`, or registered with
  `kind = "backbone"`. `delegate`, `test` (its `self-test`) and `repo-check`
  (always skipped, `public_check = false`) take its name; it is never the
  one-project default and keeps its own hooks; `group-repair`, `group-strip`
  and a shell `publish` refuse it.
- A group save's publish-on-send reads the saved repository's own
  `ai-backbone.publish-on-save` setting; the shell's setting governs only the
  shell's part of a save.
- Locks are per project: two workers may run in two projects of one shell; a second
  job in the same project is refused as today.
- Session start prints one block per project (branch, unsaved work, open specs, last
  journal line), then the shell's own state. No network call; refreshes are explicit.

### What a worker may read and write

- A worker runs inside `repos/<name>/`. It may read that project's specs, rules and
  notes in the shell and the shared skills; it may write only inside `repos/<name>/`.
  The manager writes the project's notes and journal from the worker's report.
- A worker may not read another project's folders, `brain/secrets/`, stack and account
  notes, or any credential path. The deny lists every worker adapter already carries
  are extended with the other projects' folders for that run.
- The shell's top-level `AGENTS.md` holds the group's shared rules (agents read it from
  the parent folder); each project's own rules sit in `docs/rules/<name>.md` and are put
  into the task by `just delegate`. For a fork, 047's upstream-rules check still
  applies.

### Moving a project in

- `just group-add <group-path> <project-path>` first runs a dry run that prints, for
  every backbone-owned and project-owned file of the old project, where it goes: specs,
  brain, rules, upstream entries, stack recipes, hooks, launch agents and scheduled
  jobs, editor settings. ADRs stay in `repos/<name>/docs/adr/`. It stops on any clash
  (a spec number, a recipe name,
  an upstream entry, a hook or job path that another project already uses) and names
  it. Nothing moves in a dry run.
- With `--apply` it runs the project's tests where it stands, makes `repos/<name>` a
  clean clone of the project's default branch from its remote (other branches stay
  visible as remote branches; local-only branches are listed and refused until sent),
  moves the project-owned files into the shell's per-project folders, rewrites the
  paths the project's own scripts and scheduled jobs use, and prints how to go back.
  After verifying the copies, it removes every manifest-owned backbone file and every
  moved shell file from `repos/<name>/` in one ordinary local commit (`chore: move the
  backbone and private notes to the workspace shell`), then runs the tests again. A
  Justfile that imported the backbone keeps only the project's own stack import and
  custom recipes. Calls to core helpers in that Justfile and `stack.just` are routed
  explicitly to the shell; repository-local helpers are untouched. Project code,
  tests, user docs, CI, README, LICENSE and CHANGELOG stay.
  ADRs stay in the repository; a previously untracked ADR is copied there and included
  in the strip commit rather than moved into private shell storage.
  The old folder is left untouched; removing it is a separate step the person approves.
  With `--fresh-history`, the stripped state becomes the one initial commit instead of
  adding a second commit to the new history.
- `just group-strip <name>` finishes an earlier move that left those files behind. It
  refuses a dirty repository, tests before and after, uses the same removal and commit,
  and never pushes.
- `just group-repair <name>` applies the helper rewrite to an already stripped
  repository, runs its tests, and makes one local repair commit when files changed.
  Repeating it changes no file and makes no commit. It never pushes.
- Before anything moves, `just group-add` lists every local branch missing from the
  remote or with commits the remote does not have, and refuses until that work has
  reached the remote as it is (no rebase, no squash). The command never pushes.
  Nothing is cloned until the remote holds all of it. Never-push projects are the
  exception: they have no remote to check.
- Repository rules that say the repository is never pushed or has no remote, the
  local-only setting, or an unconditional refusing pre-push hook make this a no-remote
  move even when `origin` is configured. The dry run names the reason. Apply does not
  read or clone the remote, removes `origin`, and keeps a refusing pre-push hook active
  in the new repository, including after `--fresh-history` and later hook installs.
- It refuses when the project still has uncommitted work, a running job, or failing
  tests. A project that has never been on a remote is moved
  (not cloned); with `--fresh-history` its repository starts from one initial commit and
  the full earlier history stays in the shell's private archive.

### Nothing written is lost

- Much of a project's memory is deliberately not in git: `brain/` (journals, handover
  notes, decisions, research, retired documents, notes to the backbone), local agent
  memory, and editor or agent settings. A clone cannot bring them, so `just group-add`
  copies every untracked and ignored file of the old project that is not build output
  or a dependency cache into the shell's per-project folders, and the dry run lists
  them with their counts and sizes.
- Before anything is removed, the move writes an inventory of the old project
  (every file outside build output, with its size and checksum) and checks that each
  one is present, unchanged, in the new place (the repository or the shell). A single
  missing or changed file stops the move and names it; the old folder is never removed
  while the check is red.
- Before the strip commit, every removed file not owned by the manifest's `[project]`
  section must already have the same content in the shell, allowing only the move's
  path rewrites, or is copied to `brain/<name>/from-repo/<path>` and checked by content.
  A failed or conflicting preservation copy stops the strip and names the file. The
  final report counts removed, backbone-owned, shell-copied, preserved and remaining
  repository files.
- An agent tool that keys its memory by folder path (for example a per-project memory
  folder under the user's agent settings) is copied to the key of the new path, and the
  dry run names each such folder. Off-machine copies of `brain/` (a synced vault) are
  pointed at the new place and refreshed once.

### Leaks

- 047's hooks and publish gate cover every repository in the shell, and a
  moved repository now gets them from the shell (spec 048): a commit is scanned
  by the shell's scans and by `gitleaks protect --staged` on the staged files,
  its message by the conventional-commit check, and `just publish <name>`
  scans outgoing commits, messages, branch names and tags. A repository that
  kept its own `.pre-commit-config.yaml` runs it alongside the shell's hooks.
  The hooks are stubs in the repository's `.git`; no backbone file returns to
  the repository. `group-add`, `group-strip`, `group-repair`, every group save
  and `just hooks-install [name]` install or refresh them, and a never-push
  repository keeps its refusing pre-push hook through every install. The
  private-name list is per shell and per project.
- For public repositories, the setup notes tell the person to turn on the forge's own
  secret scanning with push protection as a second net.

### Public readiness

- `just repo-check [name]` checks every repository in `repos/*`, or the named one,
  before it goes public: the standard files, no backbone trace, no absolute home
  path in tracked files, and a clean `gitleaks dir` scan when gitleaks is
  installed. Each repository prints PASS or FAIL lines and the command ends with a
  summary and exit code 1 on any failure. A missing code of conduct or a README
  with no build/test section is a warning only.
- A forks shell is exempt. A group repository or the whole shell can be exempted
  with `public_check = false` in `.ai-backbone/project.toml`, so the backbone's own
  repository can sit in a group without being checked.

## Not doing

- No automatic move of any project; each move is one command the person runs or
  approves.
- No change to how a project is built, shipped or deployed beyond the paths that move.
- No renaming of remote repositories; that is a separate, approved step.
- The backbone's own repository may live in a group's `repos/`, but the shell always
  installs a released backbone version, never the working copy.

## Risks

- **A moved project's scheduled job or script still points at the old path.** The dry
  run lists every path it found; the move rewrites them and re-runs the tests; the old
  folder stays until the person removes it.
- **Two projects' notes or rules mix.** Per-project folders, per-project spec numbers,
  and a worker that can read only its own project's folders.
- **A worker loses context it had in a single-repo project.** It reads its project's
  specs, rules and the shared skills; the task carries the project rules.
- **Local-only work is lost.** The move refuses while anything is not on the remote,
  and the old folder is kept.

## Questions

Answered 2026-11-21: the move clones from the remote (a project never pushed is moved); a worker reads only its own project's notes, not the shell's shared journal. The maintainer added: no work may stay only on this machine, so every local branch reaches the remote before the move. Answered 2026-11-22: a project whose own rules or hook forbid every push is the exception; it keeps its no-remote state and push lock instead.

## Acceptance

- [x] A fixture group with two own projects and one fork: `just test <name>`, `just
      spec <name>`, `just save <name>` and `just publish <name>` act on that project
      alone; spec numbers are independent; session start shows three blocks without a
      network call.
- [x] Two delegated jobs run at once in two projects; a second job in the same project
      is refused.
- [x] A worker in one project can read its specs and rules and the shared skills, and
      cannot read another project's folders or any secret path; it cannot write
      outside its repository.
- [x] `just group-add` dry run on a fixture single-repo project lists every file's new
      place and changes nothing; a fixture with a clashing spec number, recipe and job
      path stops and names all three.
- [x] `--apply` refuses and names every local-only branch until it reaches the fixture
      project's bare remote, then the clone shows all remote branches; it refuses on a
      dirty tree, a running job or failing tests; otherwise it clones, moves the notes,
      rewrites a fixture launch-agent path, passes the tests from the new place, keeps
      the old folder, and prints the way back.
- [x] The added repository has no manifest-owned or moved shell file, keeps its project
      files, ADRs (including a previously untracked one) and own recipes, and records
      one local strip commit without pushing; its tests read an ADR after the move.
      `just test <name>` still passes. `just group-strip <name>` does the same for an
      existing move, including a fixture whose recipes come only from `stack.just`; a
      fixture with no test recipe is a successful no-op through the shell. The repair
      refuses tracked and untracked changes before testing or deleting anything.
- [x] A moved Rust fixture whose `Justfile` and `stack.just` call core helpers runs
      `just test` directly and through a shell with no stack; its own `mac-app no`
      recipe keeps using core build helpers and its local `_version`. `group-repair`
      fixes the previously stripped state in one local commit and is idempotent.
- [x] A fixture project with an uncommitted `brain/` (journal, research, an ignored
      notes file) and a path-keyed agent memory folder: after `--apply` every file is in
      the shell's per-project folders with the same checksum, the memory folder exists
      under the new path's key, and a deliberately missing file stops the move and is
      named. A local move leaves copied scratch files only in the private shell, never
      staged into the strip commit.
- [x] A project with no remote moves; with `--fresh-history` its repository has one
      commit and the shell's archive holds the full earlier history.
- [x] Fixtures with repository-level never-push rules and an unconditional pre-push
  hook move without reading or cloning their configured remotes, lose `origin`, name
  the reason in the dry run and keep the hook active after fresh history and later
  hook installation.
- [x] The publish gate refuses a private name in any repository of the group.
- [x] `just repo-check [name]` passes a public-ready fixture repository, fails
      missing standard files, backbone traces and absolute home paths, skips
      gitleaks when it is absent, warns without failing, and exempts a forks shell,
      one repository or the whole shell with `public_check = false`.
- [x] A 047 forks shell keeps working with no change.

## Tasks

- [x] `layout = "group"`, per-repo tables, per-project folders, `lanes/`, tests and docs.
- [x] Project-named recipes and per-project locks; session-start blocks; tests and docs.
- [x] Worker read/write limits per project in every adapter, the rules file in the task;
      tests and docs.
- [x] `just group-add` dry run with the clash report; tests and docs.
- [x] `--apply`, the refusals, path rewriting, `--fresh-history`, the way back; tests
      and docs.
- [x] The untracked-file copy, the inventory and checksum check, path-keyed agent memory and vault pointers; tests and docs.
- [x] The publish gate per group and the second-net note; tests and docs.
- [x] Strip backbone and moved shell files after `group-add --apply`; `group-strip` for
      earlier moves, standalone project Justfiles, local-only commits, tests and docs.
- [x] Route moved core-helper calls through the shell, add no-stack `test` and `lint`
      routes, and provide the idempotent, locally committing `group-repair`.
- [x] The public readiness check `just repo-check [name]`, its exemptions, tests and docs.
- [x] The shell's hooks (gitleaks on the staged files, the commit-message
      check, the repository's own prek config alongside) in every group
      repository as stubs in its `.git`, installed by `group-add`, `group-strip`,
      `group-repair`, `just hooks-install [name]` and every group save; a
      never-push pre-push lock survives every install; tests and docs.
