---
status: approved
approved: 2026-11-30 (the owner: "add the proposals you want to add to the backbone" (translated) — file size, documentation, independent review, unsafe)
date: 2026-11-30
---

# 053 — Code a reader can hold: file size, documentation, an independent doc review, unsafe by decision

Agents and people read a long file badly: a model keeps the start and the end
of a long context and loses the middle, and a 6,000-line file is read in
pieces that each miss the rest. Comments that are not checked turn into two
words. A model asked to grade its own comments gives itself 10 (a video the
owner shared on 2026-11-30 reports exactly that). And `unsafe` in Rust is
needed for the operating system and hardware, but a new one should never
arrive unnoticed. This spec gives every project on the backbone the same four
rules, each enforced by a tool, none by trust.

## 1. File size: a ratchet at 800 lines

`just file-size` (core.just, any language) counts the lines of every tracked
source file (the stack's extensions; generated, vendored and lock files are
left out by a list in `.ai-backbone/file-size.toml`, which the project may
extend). The limit is 800 lines. A ratchet, not a wall:

- a file under the limit may grow to the limit, not past it;
- a file already over it is listed in `docs/file-size-baseline.toml` with its
  count and may not grow; when it shrinks, `just file-size --tighten` lowers
  its count (a check fails if the baseline is looser than the tree);
- a new file over the limit, or a baseline file that grew, fails `just lint`.

Rust tests that sit in the file (`#[cfg(test)] mod tests { … }`) count; the
cure is a sibling file (`#[cfg(test)] mod tests;` in `<name>/tests.rs`), which
keeps private access and is the layout many Rust projects use.
A file may carry an honest exception in the baseline with a one-line reason
(a table that is one unit), reviewed like any other change.

## 2. Documentation the compiler asks for

The Rust stack template sets, in `[workspace.lints]`: `missing_docs = "warn"`
for libraries (raised to deny by a project when its count reaches 0), and
clippy's `missing_errors_doc` and `missing_panics_doc`. Other stacks get their
own equivalent named in `stack.just`. The ratchet of §1 applies to the count:
it may only fall.

## 3. An independent doc review in the gate

After a worker's gate is green, `just delegate` asks a different, cheap model
than the one that wrote the change (never the same pool; Flash never verifies)
to read only the changed public items and their doc comments against a fixed
rubric: what it does, why, what it returns or fails with, what the caller must
know (invariants, panics, units, money). It returns a 0–10 score per item and
one line of reason. Below 8 sends the branch back to its worker once with the
reasons; a second miss is a STOP for the desk. The score goes to the job's
report, never into the code. The cost per job is measured on the first
project and written here before the rule spreads.

## 4. unsafe by decision (Rust)

The template sets `unsafe_code = "deny"` and clippy's
`undocumented_unsafe_blocks = "deny"`, every member `[lints] workspace = true`.
A required use gets `#[allow(unsafe_code)]` on the smallest item, with a
one-line reason, and its `// SAFETY:` comment. The design skill's Rust
checklist names both.

## Acceptance

- [ ] `just file-size` with the baseline and `--tighten`, in `just lint`; tests
      on a fixture repository (grow under, grow over, new file over, shrink and
      tighten, a looser baseline fails, an exception with no reason fails).
- [ ] The Rust template's lints (§2, §4) and the design skill's lines.
- [ ] §3 in `just delegate`, with its cost measured on one project and written
      here; `DOC_REVIEW=off` turns it off per project.
- [ ] `just self-test` green; CHANGELOG; docs describe all four.

## Not in scope

Splitting a project's existing large files (each project's own jobs), a
comment style guide beyond the rubric, any score written into source.
