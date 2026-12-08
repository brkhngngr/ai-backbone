# macOS sandbox: a live check that a sandboxed worker has no network

Labels: `help wanted`
Backlog: n-5b9b58

## What is wanted

On macOS the delegate sandbox writes a Seatbelt profile, and one tool's own
guide says its `restrict_network` setting does nothing on macOS. Nobody has
run a live check that a child process inside the sandbox is really refused the
network. This needs a Mac.

## Where it lives

- `.ai-backbone/core.just`: `_sandbox` (the Seatbelt profile; search "deny
  network-outbound") and the place that writes `restrict_network = true`.
- `.ai-backbone/self-test.sh`: the delegate lane's `sandbox-exec` checks.

## How to test

- A self-test check, run only where `sandbox-exec` exists: inside the profile,
  a TCP connection to a local listener outside the sandbox and a DNS lookup both
  fail, and the same commands outside the profile succeed (the control).
- It must not depend on the internet: use a listener on 127.0.0.1 the test starts
  and stops itself.

## Acceptance

- The check exists and passes on macOS (version named), or the issue reports
  that the network is reachable and the profile is fixed.
