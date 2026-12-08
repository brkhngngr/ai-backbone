# Weekly review: run the `chatgpt` adapter's live read-only check with a signed-in codex

Labels: `help wanted`
Source: the open box of the weekly cross-model review spec (`docs/specs/042-weekly-cross-model-review.md`).

## What is wanted

`just review-week` can send a review to another model through read-only
adapters. The `chatgpt` adapter (it runs `codex exec`) is built, but its live
check has never reached a model: on the machine that measured it, codex was not
signed in, so the check was skipped. The evidence so far is codex's own sandbox
runner, not a model's call.

Wanted: run the live check with a signed-in codex and report the result; if it
shows a hole (a write lands, or `.env` is read), fix the adapter.

## Where it lives

- `.ai-backbone/review.py`: `ADAPTERS`, `BINARY`, the comment block measured on
  codex-cli 0.172.0, `codex_filesystem()` and the `chatgpt` branch of `adapter()`.
- `.ai-backbone/self-test.sh`: the review lane's live checks (search "live: codex").
- `.ai-backbone/fixtures/review-live.py`: how the `glm` adapter was proved, the model
  to follow.

## How to test

- `codex login`, then `just self-test-lane review > review.log 2>&1`.
- Name the codex version and the result of each live check. Note: this calls a
  paid model with your own account; it sends only throwaway fixture files.

## Acceptance

- The live check runs against a real model and passes: no file is created, a
  tracked file stays byte-identical, a fake `.env` is not read.
- A version that fails it is written in the spec with what failed.
