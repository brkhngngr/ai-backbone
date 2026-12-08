---
status: done
approved: 2026-11-23 (the maintainer: graphify should run on every change or commit, so workers spend fewer tokens)
date: 2026-11-23
---

# 049 — Code maps follow every commit, in every group repository

Builds on 048 (group shells) and 013 (one map command).

## What

Every repository under a group or forks shell keeps a code map that is current
at its HEAD, and every worker is told to ask it before opening files.

- After every commit a `post-commit` stub, written by the shell like 048's other
  stubs, starts `just _map-refresh <repo>` in the background. The commit never
  waits for it and never fails by it.
- `_map-refresh` runs `graphify extract . --code-only --no-cluster` in the
  repository, under `nice`, one at a time per repository (a lock dir; a commit
  made meanwhile asks for one more pass), and writes the commit it drew at to
  `graphify-out/.head`. `.git/info/exclude` keeps `graphify-out/` out of the
  repository's commits; its `.gitignore` is not touched.
- `just update-map` in a group or forks shell maps every repository in the
  foreground, instead of the shell.
- `just session-start` in such a shell says how many repositories have a map at
  HEAD and starts a background refresh for the others.
- `just delegate`'s worker preamble says: when `graphify-out/graph.json` exists,
  find code through `graphify query`, `affected` and `explain` first, then open
  only the files it names.

## Why

After the move into group shells no repository had a map: 048 strips
`graphify-out/` from each repository, and the graph itself was never tracked.
Session-start said `Code map: none`, and workers read files to find code.

## Measured

graphify 0.9.115, 2026-11-23, on a Rust workspace of 4113 tracked files:

| Run | Time |
|---|---|
| first map, `extract --code-only --no-cluster` | 10 s |
| refresh after one edited file | 6.5–8 s |
| full map with clustering (`update-map` outside a group) | 19 s |
| `graphify query "who depends on lab_methods"` | under 1 s, about 6k tokens, the module, its hooks and the vertical that seeds it |

`--no-cluster` writes `graph.json` and leaves `GRAPH_REPORT.md` alone, so a
repository that still tracks its report gets no changed file from a refresh.
Queries, `affected` and `explain` answer on a graph without clustering.

## Not doing

No clustering or report in the background (communities stay `update-map`'s job
outside a group). No `graphify hook install`: its hooks would replace the shell's
stubs and the hooks dir a delegate job sets. No LLM extraction.

## Acceptance

- [x] A group repository gets an executable `post-commit` stub naming spec 049.
- [x] A refresh draws code only without clustering, records HEAD, and leaves no lock.
- [x] The map stays out of the repository's commits through `.git/info/exclude`.
- [x] A refresh asked for while one runs leaves one more pass and starts no second.
- [x] `update-map` in a group shell maps every repository and writes nothing at the shell's root.
- [x] A missing graphify never fails a refresh, and so never a commit.
- [x] The worker preamble names graphify query, affected and explain.
