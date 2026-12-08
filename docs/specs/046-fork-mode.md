---
status: abandoned (replaced by 047, the private shell layout)
date: 2026-11-21
---

# 046 — Fork mode: contribute without installing the backbone

Closes n-66442d.

## What

A desk project can register a checkout of anyone's fork and manage contributions to any upstream without installing the backbone in that checkout. Registration accepts an `upstream` remote, the forge's `isFork` flag, or the person's explicit declaration as evidence; it is never inferred silently from a folder alone. The desk keeps the fork's state, shows upstream lag and work waiting for a response at session start, supplies local-only safety hooks, and delegates work under the upstream's own rules. Topic branches carry every change, while the fork's default branch only fast-forwards to upstream. Issue and pull-request drafts follow the upstream's templates, and nothing is pushed or posted until the person approves the exact action and text.

## Why

People who fork other people's projects need the desk's memory and worker safety, but upstream must receive only the contribution it asked for. Installing backbone files there would pollute the contribution and could put private notes or names into a public repository. Without fork mode, each session would also have to reconstruct upstream rules, review state, and synchronization status by hand.

## Behavior

### Registration and desk-owned state

- `just fork-register <path> [upstream]`, run from the desk, records the checkout in the desk's private `brain/forks/<name>.md`. Explicit registration is required even when detection succeeds. Conflicting evidence stops registration for a decision rather than guessing.
- The note records the checkout and upstream, default branch, recognition evidence, upstream ahead/behind counts and when they were refreshed, topic branches and their pull requests, open issues owned or watched by the person, review comments waiting for a response, lessons, and the digest of the upstream rules last acknowledged.
- Forge responses and drafts are cached beside that note; private names live in a separate desk-private denylist for the fork. No state, cache, hook, or draft is committed in the fork.
- Registration and every later operation leave upstream-owned files untouched and add no backbone-owned `.ai-backbone`, `Justfile`, hooks, `brain/`, or `.claude` settings to the fork.

### Session start and synchronization

- The desk's `just session-start` has one compact fork section: upstream lag, local topic branches with uncommitted or unpushed work, open pull requests and issues, review comments waiting on us, and the age of each cached answer. Offline or stale data is labelled, never presented as current.
- `just fork-sync <name>` fetches upstream and fast-forwards the local default branch, whatever its name. It refuses a merge, rebase, force, or a diverged default branch and leaves topic branches alone. Updating the fork's remote default branch is a separate, explicitly approved push; after that push it names the same commit as upstream.
- Forge refreshes are separate from rendering the cached session summary, so session start remains useful without network access.

### Local-only checks

- The desk writes excludes to the fork's `.git/info/exclude` and points that checkout's local `core.hooksPath` at a desk-owned hooks directory outside the fork. Existing local hooks are preserved and chained, or installation stops with an explanation.
- The hooks scan staged changes for secrets and scan outgoing commits, commit messages, branch names, and issue or pull-request text for the fork's private-name denylist. A match names the kind of finding without printing the secret and blocks the action.
- The desk repeats the secret and private-name scan before its own push or post commands, so `--no-verify` is not treated as a safety boundary. Scans are local and never upload the content for inspection.

### Workers and upstream rules

- Before every `just delegate`, the manager reads the upstream's `AGENTS.md`, `CONTRIBUTING.md`, and any closer nested instruction files, then puts their restrictions into the worker's task. A rule forbidding builds means no build or test command that triggers one, however the worker is invoked.
- The worker uses the upstream's toolchain and commits locally on a topic branch. It does not run backbone recipes, install backbone files, push, post, call the forge, merge, rebase, or delete branches. The desk reviews the resulting diff and forbidden-file list.
- When the upstream is silent about builds or tests, the worker runs the smallest relevant checks with the upstream's own toolchain and reports anything it could not run. The desk's safety restrictions still apply.
- A changed rules digest is shown at session start. Delegation, pushing, and posting pause until the person or manager re-reads the changed rules, updates the task constraints, and acknowledges the new digest; existing topic branches are kept.

### Issues and pull requests

- Drafting reads the upstream's contributing guide and issue and pull-request templates, including required headings and checklists. A draft records its target, kind, title, exact body, and for a pull request its base and topic branch.
- The person approves the exact target, title, and body immediately before posting. Editing any of them invalidates the approval. Posting an issue or pull request, pushing a branch, and publishing a review reply are separate approved actions; a worker never performs them.
- After an approved refresh, the desk records the resulting public identifier and new review state in the fork note. It never stores tokens in the note.

## Not doing

- No backbone installation, template update, or project rules generation inside a fork.
- No automatic registration of every checkout with an `upstream` remote, and no assumption that every such checkout is a fork.
- No automatic pull-request creation, issue posting, review replies, pushes, merges, rebases, or force-pushes.
- No mirroring of private lessons, denylisted names, credentials, or local paths into public draft text.
- No replacement for the upstream's own review, continuous integration, or contribution requirements.

## Risks

- **An upstream rule is missed or changes mid-task.** Read the closest instruction files before each job, digest them, and pause on change; a final diff review remains necessary.
- **A stale forge cache hides a new review.** Show its age and refresh before declaring that nothing waits on us.
- **A hook is bypassed or an existing hooks path is mishandled.** Preserve existing hooks and repeat scans at the desk's push and post gates; direct Git commands outside the desk remain outside its guarantee.
- **A private name occurs in an allowed context, or a secret evades the scanner.** Keep the denylist fork-specific, report the location without the matched value, and let the person inspect a finding without adding a blanket bypass.
- **The fork's default branch has local commits or diverges.** Stop synchronization and preserve the branch for the person; never repair it with a force or rebase.

## Questions

- Should detection alone activate fork mode? **Recommendation: no.** Require explicit registration and use the remote, forge flag, or the person's declaration as recorded evidence, so an ordinary multi-remote checkout is not managed as a fork by accident.
- Should fork state be tracked in the desk's public documentation? **Recommendation: no.** Keep it in the desk-private fork note and cache because checkout paths, lessons, drafts, and private names are not public upstream material.
- Should session start contact every forge? **Recommendation: no.** Render cached state with its age and provide an explicit refresh, keeping startup fast, offline-capable, and free of surprise network calls.
- May a worker build when upstream rules are silent? **Recommendation: yes, but only the smallest relevant upstream checks.** A contribution still needs verification; an explicit upstream prohibition always wins.
- Should synchronization update the fork's remote default branch automatically? **Recommendation: no.** Fast-forward locally, then require separate approval for the push so fork mode never turns maintenance into an unapproved remote write.
- Are local hooks enough for secret and private-name checks? **Recommendation: no.** Use external hooks for early feedback and repeat the scans at desk-controlled remote-write gates because hooks can be bypassed.

## Acceptance

- [ ] Registering a fixture checkout succeeds by upstream remote, by a fake forge `isFork` response, and by explicit user declaration; conflicting evidence requires a decision, and an unregistered checkout is not managed automatically.
- [ ] After registration, delegation, checks, and drafting, the fork contains no new backbone-owned files or settings and no changes to upstream-owned instruction or template files.
- [ ] The desk note and cache contain the upstream, lag and refresh age, topic branches, open pull requests and issues, waiting review comments, lessons, and rules digest; the fork contains none of that state.
- [ ] Desk session start prints the cached fork summary, including work waiting on us and stale or offline labels, without making a forge call.
- [ ] External hooks and the desk's final gates block staged or outgoing secrets and denylisted private names without printing the matched secret; an existing local hook still runs, and no hook file is added to the fork.
- [ ] A delegated fixture follows a prohibition on builds and uses no backbone recipe; with no such rule, it runs the smallest relevant fake upstream check, commits only on a topic branch, and cannot push or post.
- [ ] Changing an upstream instruction file pauses delegation and remote writes until the new digest is acknowledged, while preserving existing topic branches.
- [ ] Issue and pull-request drafts reproduce fake upstream templates, and the posting command refuses when the approved target, title, or body differs by even one character. A fake worker cannot post or push.
- [ ] Synchronization fast-forwards a clean local default branch to a local bare upstream and refuses divergence, merge, rebase, and force. The fork remote changes only after the separately approved push and then equals upstream.
- [ ] An end-to-end local fixture covers registration, a delegated topic change, review-state refresh, exact-text approval, and synchronization with no real server call.

## Tasks

- [ ] Add explicit desk registration, the three recognition routes, private fork state, and fixture tests and desk documentation.
- [ ] Add the cached session summary and explicit forge refresh, with stale and offline tests and documentation.
- [ ] Add external hook installation, secret and private-name gates, existing-hook preservation, and tests and documentation.
- [ ] Add fork-aware delegation under upstream rules and the silent-rules default, with fake-worker and forbidden-file tests and documentation.
- [ ] Add rules-change detection and acknowledgement, with mid-task change tests and documentation.
- [ ] Add fast-forward-only default-branch synchronization and separately approved remote update, with local-remote tests and documentation.
- [ ] Add template-aware issue and pull-request drafts, exact-text approval, fake forge posting, and the end-to-end fixture and documentation.
