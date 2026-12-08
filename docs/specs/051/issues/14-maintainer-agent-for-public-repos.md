# A maintainer agent for a public repository's issues and pull requests

Labels: `help wanted`
Backlog: n-e36ec9

## What is wanted

A public repository built on the backbone could have an agent that triages its
issues (duplicates, a missing reproduction, labels) and reviews pull requests
against `CONTRIBUTING.md` (one thing per pull request, evidence, scope). It
runs a pull request's tests only in an isolated container with no secrets, no
network and no host files, and posts its review with a clear line that an AI
agent wrote it for the maintainer. The merge always stays with a person.

This is a large feature: propose the design in the issue first and wait for
agreement, as `CONTRIBUTING.md` asks.

## Where it lives

- `CONTRIBUTING.md` and `.github/`: the rules the agent would check against.
- `.ai-backbone/forks.py` and `.ai-backbone/inbox.py`: how the backbone already
  reads GitHub threads and keeps every post behind the person's approval.
- `.ai-backbone/core.just`, `_sandbox`: the sandbox the tests could start from.

## How to test

- Tests from recorded GitHub answers, never the live API: a duplicate issue is
  found, a pull request doing two things is named as such, a pull request's test
  run cannot read a planted file outside its container.

## Acceptance

- An agreed design, then a first version that drafts its triage and reviews for
  the person to approve, with the tests above.
