---
status: approved
approved: 2026-12-03 (the owner: "let's go ahead as you suggested. I approve." (translated))
date: 2026-12-03
---

# 054 — Forge inbox: every reply waiting on us, in every repository

## What

`just inbox` reads the account's GitHub notifications and lists every thread
where the next word is ours: a comment or review on a PR or issue we opened in
someone else's repository, an issue or PR someone opened in ours, a mention, a
review request, and a failed CI run on one of our branches. Each line says the
repository, the thread, who spoke last and when, and whether it waits on us or
is only news. `just session-start` shows how many wait on us. `just inbox --new`
prints only what appeared since the last call, so a watcher (a fleet, a cron
line, an agent's loop) can wake on it. A rule in the session skill carries the reply times below, and a thread that
misses them gets a line in the journal saying why.

## Why

A maintainer's review on an upstream PR sat unread for two hours on
2026-12-02: the session watched its own build events and nothing else. The
backbone already counts open PRs and review comments for forks (`just
fork-refresh`), but only for forks, only as totals, and only when a session
starts; it cannot say which thread waits on us. Once a project built on the
backbone is public, the same gap reaches issues and PRs that strangers open:
an unanswered first contribution is lost goodwill.

Why here: every project on the backbone talks to GitHub, forks and public
repositories alike; a project-level script would be written once per project.
The notifications API already joins all repositories and reasons in one call,
so the backbone needs no per-project configuration.

Measured 2026-12-03: `gh api notifications` with the `repo` scope of a classic
token returns PR comments, reviews and failed CI runs on our branches for an
upstream repository (a fine-grained token cannot read notifications; the recipe
says so and falls back to the fork cache).

## Not doing

- Marking notifications read on GitHub: the person's web inbox stays theirs.
- Answering. The inbox finds threads; replies go through the existing draft,
  check and post steps (`just fork-draft` / `fork-post`), and a worker's claim
  is never posted unchecked.
- Other forges (GitLab, Codeberg) in this spec; the line format leaves room.
- Notifications by e-mail or push to a phone.

## Decided

- Reply times (owner, 2026-12-03): a comment or review on our own PR or issue
  gets an answer the same day; an issue or PR a stranger opens in our
  repository gets a first reply within one working day (thanks, label, next
  step), and the fix follows on its own schedule.

## Acceptance

- [x] `just inbox` lists each thread waiting on us with repository, thread
      number, title, last speaker, time and reason; a thread whose last word is
      ours is not listed as waiting.
- [x] `just inbox --new` prints only threads that changed since its last call
      and exits 0 with no output when nothing changed.
- [x] `just session-start` prints "inbox: N waiting on us" (or nothing when 0).
- [~] A failed CI run on our branch is listed once, with the run's link, and
      marked "also red on the default branch" when it is. Proved on hand-written
      answers; the wording of GitHub's CI notification titles waits for a live run.
- [x] Without a token that can read notifications, the recipe says so in one
      line and lists the fork cache's PRs instead; it never fails a session.
- [x] The session skill carries the reply rule; docs describe the recipe.
- [~] Tested with recorded API answers (no network in tests). The answers are
      hand-written in GitHub's shapes: the worker may not call GitHub. A live
      run on the desk, its answers put in `fixtures/inbox.json`, closes it.

## Tasks

- [x] `.ai-backbone/inbox.py`: notifications → threads, "waiting on us" from
      the last comment/review author per thread, seen-state file per machine.
- [x] `inbox` recipe with `--new`; session-start line.
- [x] CI-failure lines with the default branch's own state.
- [x] Session skill rule and docs.
- [~] Tests from recorded answers (hand-written for now, see Acceptance).
