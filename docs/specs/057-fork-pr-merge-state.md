---
status: approved
approved: 2026-12-10 (the maintainer approved the idea; the desk's brief for this change)
date: 2026-12-10
---

# 057 — A fork's pull requests say why they cannot merge

## What

`just fork-refresh` also reads, for each of our open pull requests upstream, its
merge state and the check runs of its head commit, and once the upstream's queue
of waiting workflow runs and how many of them are ours. `just session-start`
prints one plain line per kind of problem (checks waiting for upstream runners,
a failed check, a conflict, blocked by the upstream's rules, and a hold warning
when we fill the queue). Nothing is printed when all is clean.

## Why

Measured 2026-12-10 on one upstream: 22 of our open PRs showed "Merging is
currently blocked". No check had failed: the required checks (`check`,
`compat`) were queued. The upstream held 632 queued runs with 6 in progress, and
174 of them came from our PRs. The cache held only the PR count and the review
comments, so nobody saw the PRs were blocked, why, or that we were adding to a
jam.

## Not doing

- Cancelling runs, closing or re-pushing PRs: this only reads and says.
- Reading anything at session-start: the network work stays in `fork-refresh`;
  session-start prints the cache.
- Another forge than GitHub.

## Decided

- Hold warning when our queued runs are at least `QUEUE_HOLD_OURS` (50) or at
  least `QUEUE_HOLD_SHARE` (20%) of the queue.
- Our runs are counted over at most `QUEUE_PAGES` (7) pages of 100; past that
  the count is "at least". A refresh costs two reads per own PR and at most 8 for
  the queue.
- A read the forge refuses leaves that detail out; the PR list stays strict.

## Acceptance

- [x] The cache holds per own PR its merge state, queued/in-progress checks and
      failed checks (failure, cancelled, timed out, action required), and the
      upstream queue with ours.
- [x] session-start prints one line per problem kind, none when clean, and
      makes no network call.
- [x] The `shell` self-test lane checks all of it against a fake forge.
