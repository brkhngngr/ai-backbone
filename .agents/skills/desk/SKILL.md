---
name: desk
description: How a managing session runs the fleet - read the status, handle each wake-up the watcher gives, verify before accepting, hand off at half context. Load only when DESK=on in the project's .ai-backbone/fleet.conf; with it off, ignore this skill.
---

# Desk

The desk is a managing session for the fleet (`docs/fleet.md`). It writes no
product code. It queues jobs, verifies what comes back, and accepts, fixes or
drops it. The workers, the dispatcher and the timers do the rest.

It is off until the project turns it on: `DESK=on` in `.ai-backbone/fleet.conf`,
then `just sync-rules`. With `DESK=off` (the default) this skill is not copied
for Claude Code and nothing here applies.

## Reading the status

- `just fleet` is the one page: the machine (calm or HOT, and why), the jobs
  running now, each pool's quota and free slots, its queue, today's events.
  Read it first, and after every wake-up.
- The event log is `brain/logs/fleet/fleet.log`, one line per event. Each job
  has `<job>.log` (what the lane did), `<job>.out` (the worker's own output,
  its report at the end) and `<job>.gate` (the gate's output) beside it.
- The queue is `~/.cache/ai-backbone/fleet/jobs/<pool>/`, one `.job` file a
  job. What was started is in `jobs/started/<date>/`, what was refused in
  `jobs/refused/`. To queue work, write a job file there in the format
  `docs/fleet.md` gives, with a real gate. A job without one is refused.
- A job `<pool>--<name>` works on the branch `fleet/<name>`.

## Waiting

Run `just fleet-watch` in the background. It prints the next line a desk must
see and exits, so its end wakes you. Start it again after each wake-up. While
it waits, do nothing that would spend the quota the workers need.

## Each wake-up

- **READY**: a `mode=keep` job passed its gate and its branch is kept for a
  pull request. Read the worker's report (the end of `<job>.out`), then the
  diff (`git diff main...fleet/<name>` in that repository). Run the gate
  yourself or read `<job>.gate`. Then accept it with
  `just fleet regate <repo> fleet/<name> "<gate>"` (the job's `gate=` line),
  which gates it again on today's main and moves main on green, or send it
  back (below).
- **LANE DONE**: a `mode=merge` job ended after an ACCEPTED line: main
  already holds the work. Read the commit as you would a READY one, and queue
  a fix when it is wrong. Work that a gate cannot judge (a spec box, docs, a
  choice the person should see) belongs in a `mode=keep` job.
- **STOP**: read why, in the line and in `<job>.log`. The branch and its work
  are kept: work a worker left uncommitted is a `wip:` commit on its branch,
  and a lane that could not keep it says where its worktree is. Keep that worktree. Never delete
  uncommitted work, and never remove a kept branch before you read it. A red
  gate that looks like load (a timeout, a timing test) is run again on a quiet
  machine with the `just fleet regate` line the STOP names.
- **REF-DRIFT**: a reference checkout the gate reads (`target/refs/<name>`)
  is not at the commit the project pins, so the gate was refused and the
  branch kept. Never move the reference to make the gate pass. Tell the
  person which reference drifted and to what. Once it is back at its pin, or
  the pin is changed on purpose, run `just fleet regate <repo> <branch>`.
  **REF-WRITE**: the gate wrote into a reference checkout. Main did not move.
  Read `<job>.gate`, restore the reference, and send the job back.
- **PUSH-WARN**: main moved but `just publish` failed. Read the line, fix the
  cause, then publish from here.
- **QUOTA-HOLD** or **QUOTA-STOP**: start nothing new, by hand either. Running
  jobs go on; the governor never stops them. **QUOTA-SPARE**: quota that the
  reset would lose may be spent, so queued work starts; queue more only from
  the project's plan.
- **DISK-LOW**: free disk before more jobs start (`just trim-build` for Rust
  build folders).
- **HOT** and **COOL** come from the system monitor and wake nothing. `just
  fleet` shows them on its machine line. While the machine is hot, start
  nothing by hand.

## Verify before accepting

A branch is accepted only when all of these hold:

1. The gate is green on that branch: you ran it, or you read its log.
2. A spec box is ticked only for what a test or a measurement proves. A box
   the work did not prove stays open.
3. Docs follow code: a change `docs/` describes changed `docs/` too.
4. No secret, account id or personal detail is in the diff.
5. A `wip:` commit is never merged as it is. It is a place where work stopped,
   not work that was finished: send it back or finish it with a new job.

To send work back, queue a new job whose task says what to fix, or run
`just delegate` with `DELEGATE_BASE` set to the kept branch (the delegate
skill). When a worker cannot do a step because its sandbox blocks it (an
outside validator, a network call), the desk measures that step itself and
writes the result into the next task text.

Two failed tries at one job go to the person. Do not do the job yourself.

## Hand off at half context

When about half of your context is used, stop taking new work and write a
dated hand-off section into the project's journal
(`brain/01-journal/<date>.md`), headed `## Hand-off <date> <time>`, with:

- what runs now (the jobs `just fleet` lists, and their branches);
- what is queued, by pool;
- what waits on the person (a decision, a second failed try, a sign-in);
- how to restart the watcher: `just fleet-watch`, in the background.

Then `just session-end`. A fresh session runs `just session-start`, reads that
hand-off section first, then `just fleet`, and starts the watcher again.
