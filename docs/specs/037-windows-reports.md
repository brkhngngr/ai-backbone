---
status: abandoned
date: 2026-10-21
---

# 037 — Windows reports, Linux and macOS decide the carry

## Update 2026-11-22

The maintainer ended Windows support and removed its workflow. Carry, session
and release output no longer read or print a Windows result. This supersedes
the Windows requirements below; they are history, not a plan.

## Update 2026-11-11

The owner put Windows back into the carry (spec 017) on 2026-11-11. On
2026-11-12 the maintainer took that requirement off the carry again: Linux
and macOS decide, and this workflow reports (spec 017's update of that day).
A release at that point still needed a green Windows run; the 2026-11-21
update removed that requirement. The split into its own workflow stays.
Where the sections below disagree, the newest update wins.

## What

The Windows suite lives in a workflow of its own, started by hand. The gate and
`just carry` read only the checks run: the look, Linux and macOS. A carry does
not wait for Windows. `just carry` and `just release` print the newest Windows
result for the commit (green, red with its FAIL names, running, or none) as
information only.

## Why

Since spec 020 (the maintainer, 2026-09-24) Windows decides, and a carry
waits for the whole run. Then the Windows suite took 17 minutes; on
2026-10-21 it took about 40, one run hit its 44-minute cap with every check
green so far, and a carry waited 45 minutes for an answer Linux and macOS
had given in 15. On 2026-10-21 the maintainer asked for faster carries and
kept the backbone public (Actions are free for a public repository; a
private one would spend the monthly minutes in a few pushes, a macOS minute
counting ten). The suite already runs in full on this Mac before every save
of the core, so the carry is not the first time a change is tested.

## Not doing

- Windows is not dropped; since 2026-11-21 it runs only by hand.
- No change to how `gate.sh look` decides whether a suite is due.
- No new runner, cache or paid machine.
- The measured Windows caps stay at 55 minutes per lane and 75 for the job.

## Questions

None open. Approved by the maintainer on 2026-10-21: the backbone stays
public, and the carry stops waiting for Windows.

## Acceptance

- [x] the former Windows workflow runs the Windows suite by hand when
      `gate.sh look` says suite, with the same steps and caps; checks.yml's
      matrix holds Linux and macOS only (updated 2026-11-21).
- [x] `gate.sh`'s `suite_green` reads Linux and macOS; a Windows job in the
      checks run, if one ever returns, is ignored, not required.
- [x] `just carry <commit>` prints the commit's Windows result in one line:
      green, red with up to five FAIL names, running, or none.
- [x] `just release` prints the commit's Windows result as information and tags
      whether it is red, running, missing or green (updated 2026-11-21); the
      release tests cover each case against a fake `gh`.
- [x] A red Windows run on cloud appends one `gate:` line to
      docs/routine-log.md naming its FAIL names, as a red Linux does today.
- [x] Measured on the first push after the change: the carry is possible
      when Linux and macOS end, and the time is written here.
      2026-10-21, 90c4448: the checks run ended green in 12 minutes with
      Windows still running; carried by hand (workflow files changed).

## Tasks

- [x] the Windows workflow and checks.yml split; ci-check accepts the new file.
- [x] gate.sh and carry; their tests.
- [x] release reports Windows red, running, missing or green without refusing;
      its tests (updated 2026-11-21).
- [x] Docs (spec 020's note, getting-started's gate section), changelog;
      the attended carry of the workflow change (`git push origin <commit>:main`
      after green checks, as the gate's rule for workflow changes says).
