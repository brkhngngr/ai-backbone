---
status: approved
date: 2026-11-28
---

# 051 — The backbone goes public: the readiness spec

Builds on 024 (the backbone knows no project), 039 (CalVer) and 047 (the
publish gate). The maintainer's decision of 2026-11-24 stands: one backbone,
grown from the notes, made public as "AI Backbone" with a clean history.

## What

A checklist that has to be green before this repository is opened, and a
one-line decision for every open spec box and every open backbone note: before
the opening, or after it as a public issue. When it is done the public
repository is one commit authored by the maker's name alone, holds no secret and no
trace of the maintainer's machine or projects, carries a licence, a README, a
CONTRIBUTING guide and a security policy, is tagged with the version the
CHANGELOG names, and a fresh project made from it on a clean machine passes.

## Why

A stranger who clones the backbone meets its history, its notes and its specs
before its code. Today (measured 2026-11-28 on this branch, 179 tracked files):

- **History.** 90 commits since the restart at 26.11.10, every one authored
  by the maker's name; 16 carry a `Co-Authored-By` trailer, against the one-name
  authorship rule (n-da1ad2).
- **Secrets.** gitleaks 8.30.1: `gitleaks dir .` over the tree (3.28 MB) and
  `gitleaks git .` over 99 commits found no leaks.
- **Home folders.** 12 lines name `/Users/`; all are placeholders
  (`/Users/<name>`, `/Users/you`, `/Users/ali`, `/Users/fixtureuser`) or tests
  that refuse a home folder. They stay.
- **E-mail addresses.** Only `example.com` and `.invalid` fixtures,
  `git@github.com` and a `users.noreply.github.com` bot address. They stay.
- **Internal host names.** No `.local`, `.lan`, `.internal`, `.home.arpa` or
  `ts.net` name. The local account name: no hit.
- **Project names.** Three project names appear 7 times, in
  `docs/backlog.md` (n-4dc87b, n-9a8f0b, n-f99423, n-3d1c03) and in one comment
  of `.ai-backbone/fleet.sh` (line 219), although the backlog's own header says
  a line never names a project (spec 024). A public upstream named as a model
  (n-d392a5, n-eee9f2) may stay.
- **Turkish.** 185 lines in 25 files. Most are the product: the Turkish texts a
  project with `brain_lang = tr` sees (`core.just`, `budget.py`), the tests
  that check them, and the slug examples ("Yapılacaklar Listesi"). The internal
  ones: the maintainer's quotes in spec 027 and 042, a quote in backlog note
  n-92059d, and a Turkish sample of the budget line in
  `docs/01-getting-started.md` (lines 921–924).
- **Files.** `LICENSE` is MIT, copyright the maker's domain. `README.md`
  exists. There is no `CONTRIBUTING.md`, no `SECURITY.md` and no issue or pull
  request template under `.github/`.
- **Version.** The last released version in `CHANGELOG.md` is 26.11.10
  (2026-11-22); `[Unreleased]` holds the fleet (spec 050) and more. `STABLE`
  says 26.10.1.

Doing nothing means either the repository stays closed, or it opens with a
history, notes and names that were never meant for strangers.

Why here: the repository being opened is the backbone itself; no project can
do this for it.

## Not doing

- Building any feature the notes ask for. This spec only decides when.
- Pushing, creating or changing the GitHub repository, its settings or its
  issues. The opening day is the maintainer's, with `just publish`.
- A maintainer agent that triages public issues (n-e36ec9): after.
- Rewriting the specs' content beyond removing traces.

## Questions

Each with the answer I would give. Asked one per turn.

1. **The GitHub repository.** The README already clones
   `github.com/yerlytech/ai-backbone`. Replace that repository's `main` with the
   one commit (a force push, which needs your yes), or open a new one?
   *Proposed:* replace it in place, so every link keeps working; the old
   history stays in your private copy only.
2. **Licence.** Keep MIT? *Proposed:* yes. A project copies the backbone's files
   into itself, and MIT asks only that the notice travels with them; Apache-2.0
   adds a patent grant but also a NOTICE file every project would have to carry.
   Write the holder as the maker's name, the same name as the author.
3. **Turkish.** *Proposed:* the Turkish texts a project sees stay (they are the
   product); the README says the backbone speaks English and Turkish. Your
   quotes in specs and notes are written in English, marked "(translated)", and
   the getting-started sample becomes the English line.
4. **Version.** *Proposed:* on the opening day `just release` cuts the next
   version from `[Unreleased]` (26.11.11 in November, 26.12.0 in December), the
   one commit carries that tag, and `just stable` moves to it.
5. **Security reports.** *Proposed:* GitHub's private vulnerability reporting,
   no e-mail address, a reply within seven days, fixes only on the latest
   version.
6. **Issues.** *Proposed:* every "after" line below becomes one public issue on
   the opening day, worded without a project name; its backlog line gets the
   issue number, and the backlog stays the record.

**Answers (maintainer, 2026-12-02):** all six proposals above are accepted as written: replace `main` in place with the one commit (the force push is still the maintainer's yes on the opening day); MIT with the maker's name as holder; product Turkish stays, quotes translated and marked; `just release` cuts the version on the opening day; GitHub private vulnerability reporting, reply within seven days, latest version only; every "after" line becomes one public issue. A contributor on Windows uses WSL2 (the Linux path); native Windows stays unsupported.

**Question 1 changed (maintainer, 2026-12-05):** the repository moves to the maintainer's GitHub organisation, where their open-source projects are published (decision of 2026-12-03). GitHub redirects the old address; on the opening day the clone and link addresses in `.ai-backbone/core.just` and `README.md` name the new one, then `main` is replaced with the one commit as before.

## Acceptance

- [ ] **Fresh history.** The public `main` is one commit, its author and
      committer the maker's name with the noreply address, no `Co-Authored-By` or
      other trailer, and its tree equals this branch's tree after the steps
      below (`git diff` of the two trees is empty).
- [x] **No more trailers.** A commit message with a `Co-Authored-By` line is
      refused in this repository by a commit-msg check, with a self-test
      (n-da1ad2). *2026-12-03: hook `no-credit-trailers` runs `just _trailer-check`;
      `just self-test`, "prek's commit-msg stage of that config refuses the trailer
      and passes a clean message" and the five checks before it, ok.*
- [x] **gitleaks** over the whole tree and the one commit's history finds no
      leak, and the run's version and date are written here. *2026-12-08,
      gitleaks 8.30.1, on 59d5b38: no leak in the 227 tracked files as one
      commit (`gitleaks dir` and `gitleaks git`, 1 commit) nor in the branch's
      history (`gitleaks git .`, 226 commits). See "Before checks (2026-12-08)".
      Run it again on the opening day's commit.*
- [ ] **Traces.** Over the tree: no private project name (`_publish-scan` with
      the shell's private names list passes on every tracked file), no home
      folder but the placeholders, no e-mail but fixtures, no internal host
      name, no Turkish outside the product texts, their tests and the slug
      examples. The command and its result are written here. *2026-12-08: all
      of it passes but the private names, for which no list exists yet; see
      "Before checks (2026-12-08)".*
- [x] **Licence** as question 2 decides. (2026-12-03: MIT; `sed -n 3p LICENSE`
      names the same holder as `git log -1 --format=%an`.)
- [ ] **README** says what it is, for whom, and a setup a newcomer finishes in
      five minutes, timed on the fixture below; it no longer says the
      repository "went public" in the past. (2026-12-03: written, and the past
      tense is gone; open until the clean-machine lane times the setup.)
- [x] **CONTRIBUTING.md** and `.github` issue and pull request templates, from
      n-d392a5: fixes, tests and docs need no issue; a feature needs an issue
      and agreement first; one pull request, one thing; AI-written work welcome
      and the sender answers for it; inbound = outbound under the licence.
      (2026-12-03: `just self-test` checks that a commit-msg hook does not block
      a merged contributor's commit, that a pull request runs `checks.yml`, and
      that a fork's run is never carried to `main`.)
- [x] **SECURITY.md** as question 5 decides. (2026-12-03: `cat SECURITY.md`.
      Private vulnerability reporting is a setting of the GitHub repository, to be
      turned on at the opening.)
- [ ] **Version.** The one commit carries the tag `CHANGELOG.md`'s newest
      version names; the CHANGELOG's history paragraph says the history was
      made one commit again at that version.
- [ ] **A clean machine.** A new self-test lane makes an empty folder the HOME,
      clones the one commit into its `Desktop/ai-backbone`, runs
      `just new-project my-app`, and in the new project `just doctor` shows no
      fail and `just save "first"` makes one commit with gitleaks run; then the
      clone's `just self-test` is green. Measured on macOS and in an
      ubuntu:24.04 container as `checks.yml` sets it up, with no file of the
      real HOME read (a sentinel file there is never opened). *2026-12-08,
      macOS: `just self-test-lane cleansuite` 9 ok, 0 failed; the clone's suite
      1907 ok, 0 failed. The container half is open.*
- [ ] Every "before" line below is done, and every "after" line has its issue.

## Open spec boxes

| Spec | Box | When |
|---|---|---|
| 050 | self-test green on the three CI systems | at the opening: the first push to `cloud` runs `checks.yml`, before the tag |
| 047 | the publish gate refuses a fake secret and a private name, also with `--no-verify` | before: the opening relies on this gate. Done (5f25749, task 2) |
| 047 | a `layout = "shell"` fixture: `save` and `publish` split code and specs | close: ticked in 047 (5f25749) |
| 047 | build, test, lint and ship recipes run inside `repo/` | close: ticked in 047 (5f25749) |
| 047 | `just shell-convert` on a fixture copy, with the way back | close: ticked in 047 (5f25749) |
| 047 | task: convert the maintainer's own projects | after, private; no issue |
| 042 | `just session-start` warns when a review is due (box and task) | close: ticked in 042 (2523ce7) |
| 042 | the `glm` read-only adapter (box and task) | close: ticked in 042 (29ed80c) |
| 042 | the `chatgpt` read-only adapter's live check (box and task) | after: issue draft 06 |

Measured: 050 has one open box, 047 five, 042 four. On 2026-12-05 (`grep -n "\- \[ \]"` on each spec): 050 one, 047 one (the private task), 042 two (the `chatgpt` box and task); the other "after" boxes were built on 2026-11-28 and are ticked in their specs.

## Backlog notes (`docs/backlog.md`, 30 open)

Before = before the opening. After = a public issue. Close = already built:
tick it with its commit. Private = only one workspace has it: out of the public
backlog, into the shell's notes.

| Note | Decision |
|---|---|
| n-5b9b58 | After: a live check that a sandboxed child has no network on macOS. Draft 11. |
| n-1d699f | After: keep large tool output on disk and hand the model a digest. Draft 12. |
| n-3408b1 | Close: the quota governor (spec 050, task 3). Ticked (520d2b7). |
| n-d392a5 | Before: this spec's CONTRIBUTING box. Done (b1934ec). |
| n-2f2fbd | Close: the fleet's queue (spec 050, task 1). Ticked (2448215). |
| n-e36ec9 | After: a maintainer agent for public issues and pull requests. Draft 14. |
| n-8e0eb9 | Close: a fleet wait never matches itself; it reads a PID file (2448215, task 1, checked by fleet-test.sh). Ticked. |
| n-5ef2ba | After: count agents running at once, not started. Draft 09. |
| n-a74aca | After: the agent-browser trial beside `just browser`. Draft 13. |
| n-7625bc | Close: fixed in `[Unreleased]`; this open line duplicates a ticked one. Ticked as the duplicate (6748bc0). |
| n-c8a9e0 | After: the fleet lane already stops what a job left; the `just delegate` brief still lacks the rule. Draft 02. |
| n-d53138 | After: sign worker commits, or re-sign them on accept. `delegate-accept` re-signs on a fast-forward and signs a squash; the issue asks for every path to the default branch. Draft 10. |
| n-905ac8 | Before: `template-update` must refuse a core recipe that clashes with a project recipe; it breaks every command of a newcomer's project. Done (875790b). |
| n-1e9903 | Close (built since the list): an opencode service a run started is stopped by its PID (0b3bcc5). Ticked. |
| n-2e5b68 | Close (built since the list): the push range leaves out `refs/remotes/upstream/*` (fa9a5f4); already ticked. |
| n-f5ac78 | After: background QoS slows a worker's timing tests. Draft 03. |
| n-316de3 | After: a fork's pre-push hook installed with the shell's real path. Draft 07. |
| n-09385f | Close (built since the list), with n-10ac72: the sandbox reads the git common dir (3fc789f); already ticked. |
| n-e7f8df | Close (built since the list): `just release <X.Y.Z>` (161e94b); already ticked. |
| n-76b617 | Before: a worker's `git init` under an inherited `GIT_DIR` can turn the parent repository bare; data loss for a stranger. Done (3fc789f). |
| n-4dc87b | After, reworded without the project name: a sandboxed worker cannot read a CLI's own sign-in. Draft 08. |
| n-d7efb8 | Close (built since the list): a lane reinstalls when the lockfile changed (01916b3); already ticked. |
| n-9a8f0b | Close (built since the list): a lane links the main checkout's reference folders (01916b3); already ticked. |
| n-f99423 | Private: the pin check belongs to that project's gate; the backbone part is n-9a8f0b. Its backbone half was built (01916b3) and the line is ticked. |
| n-3d1c03 | Close: 3a88ae9 links the shell's sibling repositories into a lane; reworded without the project name. Ticked. |
| n-da1ad2 | Before: this spec's "no more trailers" box. Done (eb7b7a6). |
| n-b28366 | Private: one workspace's move to `fleet.sh`. Ticked in the backlog as moved; the workspace keeps it in its own notes. |
| n-10ac72 | Close, with n-09385f (3fc789f); already ticked. |
| n-eee9f2 | After: a `comment` kind for fork drafts. Draft 04. |
| n-92059d | After, the quote translated: a seam for a project's own freshness lines. Draft 05. |

Four before, 19 after (18 issues), five close, two private.

**On 2026-12-05** (`git log` and `docs/backlog.md` read for each line): the four
"before" lines are done; eight "after" lines had been built since the list was
written (n-1e9903, n-2e5b68, n-09385f with n-10ac72, n-e7f8df, n-d7efb8,
n-9a8f0b) and are close; the five "close" lines are ticked with their commits.
That leaves 12 "after" notes, each an issue draft. The backlog's 32 open notes
written after 2026-11-28 are not in this list and wait for a decision of their own.

## The shell's notes to the backbone (26 lines)

The desk shell's private `brain/notes-to-backbone.md` holds 26 lines; 22 are
the backlog lines above and take the same decision. The other four:

| Note | Decision |
|---|---|
| n-6428a9 | Close: the delegate's operating-system sandbox refuses reads of `~/.ssh` (`DELEGATE_SANDBOX`, spec 041; 4dd805e). |
| n-90192f | Close: ticked in the backlog (a5e2d76). |
| n-31cb42 | Close: in `[Unreleased]` (d4b1428). |
| n-274761 | Close: a lane holds the machine awake (spec 050, task 2; f9d1b32). |

## Issue drafts (2026-12-05)

The text of each public issue, in `docs/specs/051/issues/`, for the maintainer
to read before the opening day. Each names what is wanted, where it lives, how
to test it and its acceptance line; none names a project or a person. Ordered as
the maintainer asked: the WSL2 measurement first, then the good first issues.

| Draft | Label | Source |
|---|---|---|
| 01 WSL2: `just doctor` and `just self-test` | help wanted | the README's request for a measurement |
| 02 the worker's brief: close what you open | good first issue | n-c8a9e0 |
| 03 the worker's brief: timing under background priority | good first issue | n-f5ac78 |
| 04 fork drafts: a `comment` kind | good first issue | n-eee9f2 |
| 05 a seam for a project's own freshness lines | good first issue | n-92059d |
| 06 the `chatgpt` adapter's live check | help wanted | spec 042's open box |
| 07 a fork's hooks name the shell's real path | help wanted | n-316de3 |
| 08 a sandboxed job and one tool's sign-in | help wanted | n-4dc87b |
| 09 the subagent cap counts running agents | help wanted | n-5ef2ba |
| 10 every accept path leaves signed commits | help wanted | n-d53138 |
| 11 macOS sandbox: no network, live | help wanted | n-5b9b58 |
| 12 large tool output on disk, a digest to the model | help wanted | n-1d699f |
| 13 the agent-browser trial | help wanted | n-a74aca |
| 14 a maintainer agent for public repositories | help wanted | n-e36ec9 |

## Tasks

- [x] The commit-msg check that refuses a trailer, with its self-test (n-da1ad2).
      *2026-12-03: `_trailer-check` in `core.just`, wired in the backbone's own
      `.pre-commit-config.yaml`, not the seed; six checks in `just self-test`, ok.*
- [x] The two other "before" notes (n-905ac8, n-76b617) and the 047 publish
      gate box, each with its test. *2026-12-03: all three were built on
      2026-11-28. n-905ac8 (875790b): the clash lane, "a clash with stack.just is
      refused too" and its neighbours. n-76b617 (3fc789f): its one test emulated
      the worker's environment, so the delegate lane now adds "a worker started
      under a hook's GIT_DIR and GIT_INDEX_FILE sees none of git's location
      variables, and the project is not made bare" (`just self-test-lane
      delegate`: 195 ok). 047's box (5f25749): "publish refuses a commit made with
      --no-verify that holds a token" and "publish refuses a private name".*
- [x] Traces: reword the backlog lines and the `fleet.sh` comment, translate
      the quotes, the getting-started sample in English; the scan written here.
      (2026-12-03: the commands and results are in "Trace scan" below. The
      Traces acceptance box stays open, because the shell has no private names list.)
- [x] LICENSE holder, README, CONTRIBUTING.md, SECURITY.md, the `.github`
      templates. (2026-12-03: `just self-test`; the README box above waits for
      its timing.)
- [ ] The clean-machine self-test lane, on macOS and in the container.
      *2026-12-03, macOS, `just self-test-lane cleansuite`: everything up to the
      first save is ok; the clone's own suite was 1856 ok, 1 failed, twice. The
      failed check read `opencode debug agents`, which on a busy machine prints
      "allow everything" before its config is loaded (opencode 2.4.3; reproduced
      by stopping its server for 6 s as it boots). A real review run, held up the
      same way, was offered only `read` and made no file, so the check now asks
      the run (`fixtures/review-opencode.py`). The lane has not been run since.
      The container half has not been run: it needs an ubuntu:24.04 image this
      Mac does not have, and `checks.yml`'s setup downloads its tools and hooks
      from GitHub, which the worker's brief forbids.*
      *2026-12-08, macOS, on 59d5b38: green, 9 ok, 0 failed, and the clone's
      suite 1907 ok, 0 failed, with the `opencode` check fixed above; see
      "Before checks (2026-12-08)". The container half still waits.*
- [x] Tick the "close" lines with their commits; draft the "after" issues as
      text in this spec's folder for the maintainer to read. *2026-12-05: the
      backlog lines are ticked with their commits, each decision in the two
      tables above carries its commit or its draft number, and the 14 drafts are
      in `docs/specs/051/issues/` ("Issue drafts" above). Checked with
      `git log` per commit named and `grep -c "^- \[ \]" docs/backlog.md`
      (52 open before, 45 after); `just self-test` at the end.*
- [x] The opening day, the maintainer's: `just release`, the one commit, the
      push, `checks.yml` green on both systems, the tag, the issues. The one
      commit carries `.ai-backbone/project.toml` without its `[backbone]`
      table (`publish = false`): with it, no clone fetches a new version and
      `just publish` refuses for everyone. The clean lane makes its commit the
      same way and checks that `just _backbone-publish .` says `yes` in the clone.
      The released version's CHANGELOG section opens with up to ten one-line
      highlights; the long entries stay below them as the record.
      *2026-12-09: 26.12.0 cut by hand (line 1 of core.just, CHANGELOG with ten
      highlights); the one commit 4266e77 without the `[backbone]` table, gitleaks
      8.30.1 on it: no leak; `main`, `cloud` and the tag v26.12.0 replaced by the
      maintainer; the repository public, private vulnerability reporting on,
      Actions turned on. The clone address stays the old one, which GitHub
      redirects: the new organisation's name is also a project's name next to
      the backbone on the maker's machine. Issues: below, after `checks.yml`.*

## Trace scan (2026-12-03)

Run on this branch over the 201 tracked files, after the edits below.

**Edits.** Backlog n-4dc87b no longer names a project. n-9a8f0b, n-f99423 and
n-3d1c03, and the `fleet.sh` sibling-link comment, had already been reworded
before this scan. The maintainer's quotes are now English and marked
"(translated)": specs 006, 008, 026, 027, 042, 053 and 054, and backlog
n-92059d. In `docs/01-getting-started.md`, the budget-line sample is now the
English line `budget.py` prints, and "en fazla 4" is now "up to 4 subagents".

**Private names and secrets.** The tracked files were copied into a new
repository with every file staged (`git ls-files -z | rsync -a --from0
--files-from=- . <copy>/`, then `git -C <copy> init` and `git -C <copy> add -A`).
The shell's own recipe then ran from the shell: `just _publish-scan <copy>
staged`. Result: exit 0, no finding. As a control, a planted fake GitHub token
in the same copy was refused (exit 1, "a GitHub token in zz-control.txt"),
which shows the copy was read. **Gap:** the shell has no
`brain/private-names.txt` and no `brain/ai-backbone/private-names.txt`, so
the private-name part of the scan had no list to check. The Traces box stays
open until that list exists and this scan passes with it. Also found:
`_publish-scan` given a folder that does not exist exits 0 after one git
error, so it passes without scanning anything.

**Home folders.** `git grep -n -o -E "(/Users/|/home/)[A-Za-z0-9._<>-]+"`:
only placeholders (`/Users/<name>`, `/Users/<x>`, `/Users/you`,
`/Users/ali`, `/Users/fixtureuser`, `/Users/...`), CI paths
(`/home/runner`, `/home/ubuntu`, `/home/user`) and test paths under a
temporary folder (`$tmp/home/...`, `/home/someone`). The local account
name: no hit.

**E-mail addresses.** `git grep -n -o -I -E "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"`:
only `example.com` and `example.invalid` fixtures, `git@github.com` and
`routine@users.noreply.github.com`.

**Internal host names.** `git grep -n -o -I -i -E "[a-z0-9-]+\.(local|lan|internal|home\.arpa|ts\.net)\b"`:
no hit.

**Turkish.** `git grep -c -P "[çğıöşüÇĞİÖŞÜ]"`: 175 lines in 13 files (5 of them in this
section). All of them are product text, its tests or examples: the Turkish messages a
`brain_lang = tr` project sees (`core.just`, `budget.py`, the `fleet.sh`
panel), the tests that check them (`self-test.sh`, `panel-test.sh`, the
radar fixture), the Turkish-letter folding in `profile_check.py` and
`core.just`, the slug examples ("Yapılacaklar Listesi"), the quoted
game-name examples of the commit-message check ("Kırmızı Balık", "Amiral
Battı"), and the words about them in CHANGELOG and specs 001, 020, 022, 026
and 051. No maintainer quote is left. This check finds Turkish only by its
special letters, so a Turkish word written without them is not caught.

## Before checks (2026-12-08)

Run on `main` at 59d5b38 (the first-reader fixes), 227 tracked files, from a
worktree of this repository.

**gitleaks 8.30.1.** The tracked files were copied into a new repository
(`git ls-files -z | rsync -a --from0 --files-from=- . <copy>/`, `git -C <copy>
init`, `add -A -f`, one commit): `gitleaks dir <copy>` (3.89 MB) and
`gitleaks git <copy>` (1 commit) found no leak. `gitleaks git .` over the
branch's 226 commits (4.24 MB) found no leak. `gitleaks dir .` on the worktree
itself reports three `generic-api-key` hits, all in
`graphify-out/cache/stat-index.json`: the code map's cache, ignored by
`.gitignore`, never tracked and never in the one commit.

**Private names and secrets.** `just _publish-scan <copy> staged` on the same
copy with every file staged: exit 0, no finding. Control: a fake GitHub token
planted in the copy was refused (exit 1, "a GitHub token in zz-control.txt").
The private-name part still had no list: this repository has no `brain/`, and
the shell's list is not the worker's to read. The Traces box stays open for
that alone.

**Home folders.** `git grep -h -o -I -E "(/Users/|/home/)[A-Za-z0-9._<>-]+"`:
placeholders (`/Users/<name>`, `/Users/<x>`, `/Users/you`, `/Users/ali`,
`/Users/fixtureuser`, `/Users/...`, `/home/<x>`, `/home/...`), CI paths
(`/home/runner`, `/home/ubuntu`, `/home/user`, `/home/someone`) and test
paths under a temporary folder (`$tmp/home/.ssh`, `$fd/home/jobs` and the
like). The local account name: no hit.

**E-mail addresses.** `git grep -h -o -I -E "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"`:
`example.com` and `example.invalid` fixtures, `git@github.com` and
`routine@users.noreply.github.com`.

**Internal host names.** `git grep -n -o -I -i -E "[a-z0-9-]+\.(local|lan|internal|home\.arpa|ts\.net)\b"`:
no hit.

**Turkish.** `git grep -c -P "[çğıöşüÇĞİÖŞÜ]"`: 188 lines in 14 files, the
same product texts, tests and examples as on 2026-12-03 plus one new line:
`docs/recall.md` shows the Turkish-letter folding of `just recall`
(`gorunum` finds `görünüm`), a product example. No maintainer quote.

**The clean machine, macOS.** `just self-test-lane cleansuite`: 9 ok,
0 failed, and the clone's own `just self-test` 1907 ok, 0 failed, in 66 min
(3987 s). The Mac was under load the whole run (load average 27 at the start,
50 at the end, on 15 cores) and no check failed, so none needs a load note.

**What the opening day still needs.** The private names list in the shell,
then the scan above with it (Traces). The container half of the clean lane:
an ubuntu:24.04 image and `checks.yml`'s downloads, which a worker may not
fetch; the first push to `cloud` runs it as well. The README timing on the
fixture. Fresh history and Version are the opening day's own steps:
`just release`, the one commit with the noreply author and no trailer, the
tag, and gitleaks again on that commit.
