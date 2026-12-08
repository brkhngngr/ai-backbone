# Measure the backbone on WSL2 Ubuntu: what do `just doctor` and `just self-test` report?

Labels: `help wanted`
Source: the README asks for a measurement on Windows (WSL2).

## What is wanted

The backbone runs on macOS and Linux, and Windows users are sent through WSL2,
the Linux path. Nobody has measured that path on WSL2 yet. Please run the setup
and the suite on WSL2 with Ubuntu and report what fails, with the output. A
report alone closes this issue; fixes go in their own issues or pull requests.

## Where it lives

- `README.md`, section "Start", and `docs/01-getting-started.md`: the setup steps.
- `.ai-backbone/setup.sh`: the installer (`sh .ai-backbone/setup.sh`).
- `.ai-backbone/core.just`: the `doctor` and `new-project` recipes.
- `.ai-backbone/self-test.sh`: the suite behind `just self-test`;
  `just self-test-lane <name>` runs one section, and `just self-test-lane clean`
  runs the clean-machine section (`.ai-backbone/clean-machine-test.sh`).

## How to test

1. On Windows, a fresh WSL2 Ubuntu (say which version: `lsb_release -a`,
   `uname -r`, `wsl --version` from Windows).
2. Clone the repository into the Linux file system (for example `~/projects`),
   not under `/mnt/c`.
3. `sh .ai-backbone/setup.sh`, then `just doctor`.
4. `just new-project my-app`; in `../my-app`, `just doctor` and `just save "first"`.
5. Back in the backbone: `just self-test > self-test.log 2>&1`, and attach the
   summary line and every `FAIL` line with its detail.

## Acceptance

- The issue holds the WSL2 and Ubuntu versions, the output of both `just doctor`
  runs, the result of the first save, and the self-test summary with every
  failed check named.
- Each failure that is a bug has its own issue linked here.
