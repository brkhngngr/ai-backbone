---
status: approved
approved: 2026-11-21 (the maintainer: yes to both recommendations; forks share one shell, the maintainer's own amendment the same day)
date: 2026-11-21
---

# 047 — The public repo lives inside a private shell

Replaces 046 (fork mode). Closes n-66442d.

## What

A project whose code is public, or a fork of someone else's project, splits in two.
The project folder becomes a private **shell**: the backbone, `brain/`, specs, the
Justfile, agent rules, hooks. The code that goes to GitHub lives in `repo/` inside
it, a git repository of its own that the shell ignores. Only `repo/` is ever pushed
to the public remote. A fork is the same shape with someone else's fork cloned into
`repo/`. Public projects and forks move first; private projects follow later, so in
the end every project has the same layout.

```
my-project/        the shell: .ai-backbone, Justfile, brain/, docs/specs, AGENTS.md (private)
  repo/            its own git repo, the only thing on the public remote
```

## Why

Today a public project carries the backbone into its public repository: our agent
rules, hooks, specs and settings sit next to the code, are noise to an outside
contributor, and risk carrying private names or plans into public history. A fork
cannot take the backbone at all, so spec 046 proposed a separate fork-management
layer in the desk. The shell layout solves both with one rule: what is ours stays
in the shell, what is the project's goes in `repo/`. A contributor sees a standard
project (README, LICENSE, CONTRIBUTING, CI, code); a fork needs no special mode.
Wrapping several repositories in a private workspace is an established pattern
(Chromium's gclient, Android's repo tool).

## Behavior

- **Layout.** `.ai-backbone/project.toml` gains `layout = "shell"`; its absence
  means today's single repo. In a shell, `repo/` is in the shell's `.gitignore`, and
  every recipe that builds, tests, lints or ships runs inside `repo/`.
- **Two saves, one command.** `just save` commits code changes in `repo/` and
  notes, specs and docs in the shell, each with its own message where needed.
  `just publish` pushes `repo/` to its public remote and the shell to its own
  private remote (or nowhere, if it has none). The maintainer types the same
  commands as today.
- **What goes where.** In `repo/`: README, LICENSE, CONTRIBUTING, CHANGELOG, user
  documentation, CI workflows, the code and its tests. In the shell: specs, ADRs
  about our own process, agent rules, `brain/`, backbone files. A project may move
  its ADRs into `repo/` if it wants them public.
- **Gates before anything leaves.** Before `just publish` pushes `repo/`, the shell
  scans the outgoing commits (content, messages, branch names) for secrets and for
  the project's private-name list, and refuses on a match without printing the
  matched value. Local hooks repeat the scan earlier; the publish gate is the
  boundary, because hooks can be skipped.
- **Forks share one shell.** Forks are places to contribute, not products: they need
  notes, pull-request tracking and the upstream's rules, not specs or releases of
  their own. So all of a person's forks live in one forks shell (`layout = "forks"`),
  each in `repos/<name>/`, with one note per fork in the shell's `brain/`.
  `just fork <url-of-our-fork> <upstream-url>` clones a fork into `repos/<name>/`
  with `upstream` as a remote. `just fork-sync <name>` fast-forwards that fork's
  default branch to upstream and refuses anything else (merge, rebase, force,
  divergence); pushing the updated default branch to our fork is a separate
  approved step. Work happens on topic branches. `just delegate` in a forks shell
  takes the fork's name and runs the worker inside `repos/<name>/`. The publish
  gate covers every fork's pushes.
- **Upstream rules win.** Before `just delegate` in a fork, the task carries the
  restrictions of the upstream's `AGENTS.md`, `CONTRIBUTING.md` and nearer
  instruction files. If they change, delegation and pushing stop until the change is
  acknowledged. If they are silent about builds, the worker runs the smallest
  relevant checks with upstream's own toolchain.
- **Issues and pull requests.** Drafts follow upstream's templates. Nothing is
  pushed or posted until the maintainer approves the exact target, title and body;
  a changed character voids the approval. A worker never pushes or posts.
- **Session start** shows, for a shell: `repo/`'s branch and unsaved work, and for a
  fork also upstream lag and open pull requests and review comments from the last
  refresh, with its age (for a forks shell, one line per fork). It makes no network call; `just fork-refresh` does.
- **Moving a project.** `just shell-convert` turns a single-repo project into a
  shell: it runs the project's tests, moves the public files into `repo/` (the
  existing git history stays with `repo/`), removes backbone files from `repo/` in
  one ordinary commit, creates the shell's own repository for what stayed outside,
  runs the tests again, and prints how to go back. It refuses on a dirty tree or
  failing tests. History is never rewritten.

## Not doing

- No hurry for private projects: they move after the public ones, one at a time,
  when the maintainer has room; until then single-repo stays fully supported.
- ai-backbone itself stays a single repo: it is the backbone.
- No history rewriting; backbone files remain in old public commits (they hold no
  secrets — the convert checks that first with a full-history secret scan).
- No automatic push, post, merge, rebase or force anywhere.
- No git submodules: `repo/` is a plain nested clone, ignored by the shell.

## Questions

Answered 2026-11-21: the folder is `repo/`; the shell has its own private GitHub remote. Private projects move to the shell layout too, later and without hurry, one at a time with `just shell-convert`.

## Conversion plan

The last task is carried out by the desk, not from this repository: each project
moves in a session of its own, in that project, and this repository converts
nothing. The order and the steps:

1. **Order.** Public projects first, then forks, then private projects one at a
   time when the maintainer has room. ai-backbone itself is never converted.
   The desk keeps the list of projects and ticks each one when it is done.
2. **Before.** In the project: `just template-update` to a backbone with this
   spec, then `just session-start`. The tree is clean and `just test` is green.
   The language layer has `code_dir` (every layer in `.ai-backbone/examples/`
   does); a recipe of the project's own in `stack.just` writes `cd {{code_dir}}`.
   The names that must never go public are written in `brain/private-names.txt`.
3. **Convert.** `just shell-convert`. It refuses on unsaved work, a red test, a
   layer with no `code_dir`, or a secret anywhere in the history. A secret in
   the history stops the project: the key is revoked and replaced first, and
   the maintainer decides; history is never rewritten.
4. **Check.** `repo/` lists the code, README, LICENSE and CI and no backbone
   file, spec or agent rule; the shell lists the backbone, specs and rules;
   `just test` and `just lint` are green in the shell. If anything is wrong,
   `just shell-convert back` before anything is published.
5. **Publish, with approval.** The shell's private remote is created only when
   the maintainer approves it. `just publish` then sends `repo/` (its first
   push takes the backbone files off the public tip) and the shell; `just ci`
   reads `repo/`'s checks after it.
6. **Forks.** One forks shell (`layout = "forks"`) holds every fork. Each fork is
   added with `just fork <our-fork-url> <upstream-url>`, its notes move into the
   shell's `brain/`, and `just fork-refresh` reads upstream. The old folder is
   archived, and deleted only with the maintainer's approval.
7. **After.** `just session-end` in the project. A gap in the backbone found on
   the way is a `just backbone-note`, never a patch in the project.

## Acceptance

- [x] A fixture project with `layout = "shell"`: `just save` commits code in
      `repo/` and specs in the shell; `just publish` pushes `repo/` to a local bare
      "public" remote, and that remote contains no backbone file, spec or `brain/`.
- [x] Build, test, lint and ship recipes run inside `repo/` in a shell and behave as
      before in a single-repo project (the existing suite passes unchanged).
- [x] The publish gate refuses a commit holding a fake secret or a private name,
      names the file and kind, and does not print the value; with hooks skipped
      (`--no-verify`) the publish gate still refuses.
- [x] `just shell-convert` on a fixture copy of a single-repo project: tests pass
      before and after, `repo/` keeps the full earlier history, the shell holds the
      specs and backbone, and the printed way back restores the original layout.
      It refuses on a dirty tree or a failing test.
- [x] In a fixture forks shell, `just fork` adds two forks under `repos/`;
      `just fork-sync <name>` fast-forwards a clean default branch and refuses
      divergence; the push to our fork happens only as its own step; a delegated
      job for one fork reads that fork's rules and touches only its folder.
- [x] A changed upstream `AGENTS.md` stops `just delegate` and the push until
      acknowledged; a worker in a fork cannot push or post.
- [x] A pull-request post refuses when the approved title or body differs by one
      character.
- [x] Session start shows the shell and fork summary without a network call.

## Tasks

- [x] `layout = "shell"`, recipes run in `repo/`, two-repo `save`/`publish`, tests and docs.
- [x] The publish gate and local hooks (secrets, private names), tests and docs.
- [x] `just shell-convert` with before/after tests and the way back, tests and docs.
- [x] `just fork`, `fork-sync`, `fork-refresh`, upstream-rules check in delegate, tests and docs.
- [x] Exact-text approval for issues and pull requests, tests and docs.
- [x] Session-start summary; mark 046 abandoned (replaced by 047).
- [x] The conversion plan (above), whose every `just` recipe the self-test finds.
- [ ] Convert the maintainer's public projects and forks, then the private ones, one at a time
      (each in its own project session, by the desk, following the plan).
