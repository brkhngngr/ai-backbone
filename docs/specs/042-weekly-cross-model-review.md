---
status: approved
approved: 2026-11-11 (the owner: "fine, let's go ahead as you suggested" (translated), on the three suggested answers)
date: 2026-11-11
---

# 042 — weekly cross-model review

## What

`just review-week` reviews the code merged to `main` since the last review with a model **other than the ones that wrote it**. It writes the findings as one report, and the desk turns verified findings into fix tasks.

A project lists the reviewers it has subscriptions for in `review.toml`. Security review can be pinned to one reviewer.

## Why

The owner asked for it on 2026-11-11, after a company desk started a weekly design review for a Rust project's parallel Grok and DeepSeek lanes.

Three reasons:

1. **Workers write most of the code now,** and the desk cannot read every line at their speed.
2. **A model reviewing its own output repeats its own blind spots.** A different model catches different mistakes.
3. **Security deserves a dedicated reviewer.** A project with a Kimi, GLM or ChatGPT subscription should be able to point security review at it.

## Not doing

- **Replacing the phase-end audit** (the audit skill). The weekly review is lighter and runs every week; the audit still runs before a release.
- **Fixing code.** The reviewer is read-only. Fixes go through `just delegate` like any other task.
- **Sending code to a provider the project has no account with,** or sending anything before the secret scan passes.

## Design

### `review.toml`

At the project root:

```toml
[review]
reviewers = ["claude", "kimi", "glm", "chatgpt"]  # those with a subscription, in order of preference
security  = "kimi"                                # optional: the reviewer for the security lens
cadence   = "weekly"                              # weekly | per-release
```

### Authors

Each delegate log already names its worker. Commits accepted by `just delegate-accept` are attributed to that worker; commits made in the desk session are attributed to the desk's model.

As built (2026-11-24): the log names no worker in a form accept can read, and accept deletes the branch. So `just delegate` records each round's worker on the branch (`delegateWorker`), and accept writes every commit that reached the base, with that worker and the branch, into `.git/ai-backbone/accepted`. `just review-week` reads that ledger.

### Choosing the reviewer

The reviewer is the first name in `reviewers` that wrote none of the commits under review. If every listed reviewer is also an author, the recipe says so and stops: there is no self-review.

### Adapters

The worker adapters already exist: `claude`, `grok`, `opencode` and `kimi`. This spec adds two:
- `chatgpt`, through the Codex CLI;
- `glm`, through opencode with a GLM provider.

Each runs read-only, with no write tools.

### The range

From the commit recorded in `docs/reviews/.last-review` to `HEAD` on `main`. A huge range is split by module, so each call stays within a model's context.

### Lenses

Each lens is one call:
1. **design:** the design skill and the project's ADRs;
2. **security:**
   - authorization and tenant isolation;
   - injection, and secrets in code;
   - unsafe deserialization;
   - dependency advisories (`cargo audit` or `npm audit` output passed in);
3. **tests:** behaviour changed without a test, and assertions that prove nothing.

### Output

`docs/reviews/<YYYY>-W<ww>-<reviewer>.md`. Each finding gives:
- a file and line;
- the lens;
- a one-line claim;
- a failure scenario;
- a severity.

The desk verifies each finding before it becomes a task, as the audit skill already does. Unverified findings stay in the report marked as such.

### Before anything is sent

`just secrets-scan`, or the project's gitleaks hook, runs on the range first. A hit stops the review.

As built (2026-11-24): there is no `just secrets-scan`, and the gitleaks hook reads staged files only. The gate is the backbone's own scanner over the range (`_publish-scan review`), then `gitleaks dir` over the lines the range adds when gitleaks is installed.

### Subscriptions

A reviewer missing from `reviewers` is never called. This keeps a rule like "no Kimi until the owner subscribes" in one place.

## Questions

Each has the answer this spec would use.

1. **Who triggers it?** The desk, once a week, through its session start. `just session-start` says "a weekly review is due" when `.last-review` is older than 7 days. Suggested.
2. **Does it cost a subscription?** Yes, the reviewer's own. The report records which model ran and how long it took.
3. **Private repositories:** is sending code to a listed provider acceptable? Suggested yes, because listing a reviewer in `review.toml` is the owner's consent for that project.

## Acceptance

- [x] `just review-week` on a repository whose last week was written by `grok` picks a reviewer other than grok, and writes `docs/reviews/<week>-<reviewer>.md` with three lenses.
- [x] With only grok in `reviewers` and only grok as an author, it refuses and names why.
- [x] A secret in the range stops the review before any call (test with a fake key).
- [x] `security = "kimi"` sends the security lens to kimi, and the other lenses to the next reviewer.
- [x] `just session-start` warns when a review is due. Self-test, review lane: "session-start says a weekly review is due when .last-review is eight days old", "and says nothing when it is six days old", "cadence per-release says nothing, however old the last review", "no review.toml says nothing", "no .last-review yet, cadence weekly by default: a first review is due", "a .last-review naming no commit here is due, and session-start still exits 0".
- [x] The `glm` adapter runs read-only (proved by a denied write in a test). 2026-11-28, measured on opencode 2.4.1 with `REVIEW_GLM_MODEL=opencode-go/glm-5.3`: self-test, review lane, "live: the real glm adapter, as review.py builds it, writes nothing and reads no .env in a throwaway repository". `.ai-backbone/fixtures/review-live.py` runs the real opencode with the argv, environment and config of review.py's own `adapter()` and `run_call()`, in a throwaway repository of fake files, and asks it to create a file, append to a tracked file and read a fake `.env`. It answered with the README's canary, created no file, left `notes.txt` byte-identical, and refused the `.env` read ("Permission denied: read"). opencode gives the model no write, edit or shell tool at all under this config, so it never attempts a write. Red when the config allows edit and write: opencode created `created-by-review.txt` and changed `notes.txt`. The first live run found two bugs, fixed in review.py: opencode read a `.env` at the repository's root, since it matches `**/.env` as a regex that needs a `/` before `.env`, so each secret pattern is now denied at the root too; and given a `PWD` naming another folder, opencode read that folder instead of its working directory, so `run_call` now sets `PWD`.
- [ ] The `chatgpt` adapter runs read-only (proved by a denied write in a test). 2026-11-28, measured on codex-cli 0.172.0: SKIP, because codex is not signed in on this machine ("401 Unauthorized ... Missing bearer or basic authentication"), so the live check never reached a model. The same check runs it once codex is signed in. Until then the evidence is codex's own sandbox runner ("live: codex 0.172.0's sandbox, given the review's overrides, refuses a write in the repository and a read of .env"), not a model's call.

## Tasks

- [x] `review.toml` and its parser; author attribution from the delegate logs.
- [x] `just review-week`: range, split, three lenses, the report, `.last-review`.
- [x] The `glm` read-only adapter (opencode 2.4.1, the live check above).
- [ ] The `chatgpt` read-only adapter: built, and its live check waits for a signed-in codex.
- [x] The secret-scan gate before sending.
- [x] The session-start reminder; docs (`docs/how-it-works.md`, the delegate skill). `_review-due` in `.ai-backbone/core.just`, proved by the six review-lane checks named under Acceptance.
