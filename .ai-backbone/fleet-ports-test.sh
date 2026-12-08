# Sourced by self-test.sh in the ports lane (spec 050): each fleet lane gets its own free
# port for every port variable its project declares. Fixture repositories and a group
# shell, a stand-in worker, stand-ins for what holds the machine awake and for the device
# tools, and one listener of its own, stopped by its PID. Nothing here reaches this
# machine's own fleet, a real worker or the default range.

fp="$tmp/fleet-ports"; fp_sh="$root/.ai-backbone/fleet.sh"
mkdir -p "$fp/bin" "$fp/logs" "$fp/home/jobs/started/$(date +%F)"
# A range of the test's own, far from the default and from the usual dev-server ports.
fp_lo=$((41000 + (RANDOM % 400) * 10)); fp_hi=$((fp_lo + 9))
cat > "$fp/fleet.conf" <<EOF
POOLS="alpha"
WORKER_alpha=claude
MAX_alpha=3
DAY_MAX_alpha=50
MAX_PER_REPO=3
STAGGER_SEC=0
DISK_MIN_GB=0
MAIN_BUSY_WAIT_SEC=0
LOCK_POLL_SEC=1
LOAD_HELPERS="yes"
LOG_DIR="$fp/logs"
PORT_RANGE="$fp_lo-$fp_hi"
EOF
for t in caffeinate systemd-inhibit xcrun adb; do printf '#!/bin/sh\nexit 0\n' > "$fp/bin/$t"; chmod +x "$fp/bin/$t"; done
# The stand-in for just delegate: it writes the port it was handed, waits for $FL/go when
# the task says WAITGO, and commits one file.
cat > "$fp/delegate" <<'EOF'
#!/usr/bin/env bash
for task in "$@"; do :; done
if [ $# -ge 2 ]; then cd "repos/$1" || exit 1; fi
name=${AI_BACKBONE_FLEET_JOB#*--}
git checkout -q -b "delegate/w-$AI_BACKBONE_FLEET_JOB"
printf '%s\n' "${E2E_PORT-unset}" > "$FL/worker-port-$name"
case "$task" in *WAITGO*) i=0; while [ ! -e "$FL/go" ] && [ $i -lt 300 ]; do sleep 0.1; i=$((i + 1)); done ;; esac
echo "$name" > "work-$name.txt"; git add "work-$name.txt"; git commit -q -m "feat: $name"
EOF
chmod +x "$fp/delegate"
# A listener of its own, on one port, until it is stopped.
cat > "$fp/listen.py" <<'EOF'
import socket, sys, time
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", int(sys.argv[1])))
s.listen(4)
open(sys.argv[2], "w").write("up\n")
time.sleep(120)
EOF
fpt() { env -u E2E_PORT -u VITE_PORT FLEET_HOME="$fp/home" FLEET_CONF="$fp/fleet.conf" FLEET_DELEGATE="$fp/delegate" FLEET_WAIT_POLL_SEC=0.2 FL="$fp" PATH="$fp/bin:$PATH" bash "$fp_sh" "$@"; }
fp_job() {  # repo name task: a started job whose gate writes the E2E_PORT it saw, its path printed
  local f="$fp/home/jobs/started/$(date +%F)/alpha--$2.job"
  printf 'repo=%s\ngate=%s\n---\n%s\n' "$1" "printf '%s\\n' \"\${E2E_PORT-unset}\" > '$fp/gate-port-$2'; test ! -e '$fp/red-$2' && ls work-$2.txt" "$3" > "$f"
  printf '%s' "$f"
}
fp_until() { local i=0; while ! eval "$1" && [ $i -lt 150 ]; do sleep 0.1; i=$((i + 1)); done; eval "$1"; }
fp_seen() { cat "$fp/$1-port-$2" 2>/dev/null; }             # worker|gate name: the port it saw
fp_logged() { sed -n 's/^.* PORT: E2E_PORT=\([0-9][0-9]*\), free and held for this job until it ends$/\1/p' "$fp/logs/$1.log" 2>/dev/null; }
fp_in() { case "$1" in ''|*[!0-9]*) return 1 ;; esac; [ "$1" -ge "$fp_lo" ] && [ "$1" -le "$fp_hi" ]; }
fp_own() {  # name: the worker and the gate saw one port, in the range, the one its log names
  local w g l; w=$(fp_seen worker "$1"); g=$(fp_seen gate "$1"); l=$(fp_logged "alpha--$1")
  echo "worker=$w gate=$g log=$l"; fp_in "$w" && [ "$w" = "$g" ] && [ "$w" = "$l" ]
}
fp_repo() {  # path [project.toml text]: a repository with one commit
  git init -q -b main "$1"
  if [ -n "${2:-}" ]; then mkdir -p "$1/.ai-backbone"; printf '%b' "$2" > "$1/.ai-backbone/project.toml"; fi
  ( cd "$1" && echo r > README.md && git add -A && git commit -q -m init )
}
fp_repo "$fp/web" '[backbone]\npublish = false\n\n[fleet]   # what the fleet reads\nports = [\n  "E2E_PORT",   # the e2e server\n]\n'
fp_repo "$fp/plain" '[backbone]\npublish = false\n'

# The declaration: one reader for the project's [fleet] and a group shell's [repos.<name>].
check "a project's [fleet] ports list names its port variables, a list over several lines with a comment" \
  "[ \"\$(fpt _ports '$fp/web')\" = \"\$(printf 'ok\tE2E_PORT')\" ]"
mkdir -p "$fp/group/.ai-backbone"
printf 'layout = "group"\n\n[repos.gamma]\nkind = "own"\nfleet_ports = ["E2E_PORT", "bad-name", \047VITE_PORT\047, "PATH", "E2E_PORT"]\n\n[repos.other]\nfleet_ports = ["OTHER_PORT"]\n' > "$fp/group/.ai-backbone/project.toml"
( cd "$fp/group" && git init -q -b main && printf 'repos/\n' > .gitignore && git add -A && git commit -q -m init )
fp_repo "$fp/group/repos/gamma"
check "a group shell's [repos.<name>] fleet_ports is read for that repository only; a bad name and a reserved one are refused, a second mention dropped" \
  "[ \"\$(fpt _ports '$fp/group/repos/gamma' '$fp/group' gamma)\" = \"\$(printf 'ok\tE2E_PORT\nbad\tbad-name\tis not an upper-case shell variable name (A-Z, 0-9 and _, no digit first)\nok\tVITE_PORT\nbad\tPATH\tis a variable the shell, git or the fleet itself reads')\" ]"
check "a repository's own [fleet] ports wins over its shell's, and one with neither declares nothing" \
  "mkdir -p '$fp/own/.ai-backbone' && printf '[fleet]\nports = []\n' > '$fp/own/.ai-backbone/project.toml' && [ -z \"\$(fpt _ports '$fp/own' '$fp/group' gamma)\" ] && [ -z \"\$(fpt _ports '$fp/plain')\" ] && [ -z \"\$(fpt _ports '$fp/nowhere')\" ]"

# Two lanes of one repository at once: A waits in its worker while B runs to its end.
rm -f "$fp/go"
fpt lane "$(fp_job "$fp/web" pa WAITGO)" > /dev/null 2>&1 & fp_pa=$!
fp_until "[ -s '$fp/home/ports/alpha--pa' ] && [ -s '$fp/worker-port-pa' ]"
fpt lane "$(fp_job "$fp/web" pb plain)" > /dev/null 2>&1
touch "$fp/go"; wait "$fp_pa"
check "two lanes of one repository that declares E2E_PORT get two different ports from the range" \
  "echo \"pa=\$(fp_seen gate pa) pb=\$(fp_seen gate pb)\"; fp_in \"\$(fp_seen gate pa)\" && fp_in \"\$(fp_seen gate pb)\" && [ \"\$(fp_seen gate pa)\" != \"\$(fp_seen gate pb)\" ]"
check "each lane's worker and gate see its own port, the one its log names" "fp_own pa && fp_own pb"
check "both landed on main, and a lane's record is gone once it ends" \
  "git -C '$fp/web' cat-file -e main:work-pa.txt && git -C '$fp/web' cat-file -e main:work-pb.txt && [ ! -e '$fp/home/ports/alpha--pa' ] && [ ! -e '$fp/home/ports/alpha--pb' ]"
fpt lane "$(fp_job "$fp/web" pc plain)" > /dev/null 2>&1
check "a port is free again after its lane ended: the next lane takes the lowest one again" \
  "fp_own pc && [ \"\$(fp_seen gate pc)\" = \"\$(fp_seen gate pa)\" ]"

# A port something already listens on is skipped.
fp_low=$(fp_seen gate pc)
"$py" "$fp/listen.py" "$fp_low" "$fp/listen.up" > /dev/null 2>&1 & fp_lp=$!
fp_until "[ -s '$fp/listen.up' ]"
fpt lane "$(fp_job "$fp/web" pd plain)" > /dev/null 2>&1
check "a port a process already listens on is skipped for the next free one" \
  "[ -s '$fp/listen.up' ] && kill -0 $fp_lp && fp_own pd && [ \"\$(fp_seen gate pd)\" != '$fp_low' ]"
suite_stop "$fp_lp"

# A lane whose PID died without its end: its record is removed by the dead-lane cleanup.
rm -f "$fp/go"
fpt lane "$(fp_job "$fp/web" pe WAITGO)" > /dev/null 2>&1 & fp_pe=$!
fp_until "[ -s '$fp/home/ports/alpha--pe' ] && [ -s '$fp/worker-port-pe' ]"
kill -KILL "$(sed -n 's/^pid=//p' "$fp/home/ports/alpha--pe")"; wait "$fp_pe" 2>/dev/null; touch "$fp/go"
check "a killed lane's record outlives it until the cleanup runs" "[ -s '$fp/home/ports/alpha--pe' ]"
fpt _slots alpha > /dev/null 2>&1
check "the dead-lane cleanup in lanes() frees a dead lane's ports" "[ ! -e '$fp/home/ports/alpha--pe' ] && [ ! -e '$fp/home/run/alpha--pe' ]"
sh -c 'exit 0' & fp_dead=$!; wait "$fp_dead" 2>/dev/null
printf 'pid=%s\nE2E_PORT=%s\n' "$fp_dead" "$fp_low" > "$fp/home/ports/alpha--ghost"
fpt lane "$(fp_job "$fp/web" pf plain)" > /dev/null 2>&1
check "a record whose PID is dead holds nothing at the next pick: the lane takes its port, and the record is gone" \
  "fp_own pf && [ \"\$(fp_seen gate pf)\" = '$fp_low' ] && [ ! -e '$fp/home/ports/alpha--ghost' ]"

# Regate: it picks again, never main's default and never a port a live lane holds.
touch "$fp/red-pr"
fpt lane "$(fp_job "$fp/web" pr plain)" > /dev/null 2>&1
rm -f "$fp/go" "$fp/red-pr" "$fp/gate-port-pr"
fpt lane "$(fp_job "$fp/web" pg WAITGO)" > /dev/null 2>&1 & fp_pg=$!
fp_until "[ -s '$fp/home/ports/alpha--pg' ] && [ -s '$fp/worker-port-pg' ]"
fpt regate "$fp/web" delegate/w-alpha--pr > /dev/null 2>&1
touch "$fp/go"; wait "$fp_pg"
check "a regate takes a free port of its own, not the one a live lane holds, says it in its log, and frees it at its end" \
  "echo \"regate=\$(fp_seen gate pr) live=\$(fp_seen worker pg)\"; fp_in \"\$(fp_seen gate pr)\" && [ \"\$(fp_seen gate pr)\" != \"\$(fp_seen worker pg)\" ] && [ \"\$(fp_logged regate-w-alpha--pr)\" = \"\$(fp_seen gate pr)\" ] && git -C '$fp/web' cat-file -e main:work-pr.txt && [ -z \"\$(ls '$fp/home/ports')\" ]"

# A repository in a group shell reads the shell's declaration.
fpt lane "$(fp_job "$fp/group/repos/gamma" pgr plain)" > /dev/null 2>&1
check "a lane on a group shell's repository gets a port for each name the shell declares for it, and says the refused one" \
  "fp_own pgr && grep -q \"PORT: 'bad-name' in the project's port list is not an upper-case shell variable name\" '$fp/logs/alpha--pgr.log' && grep -q 'PORT: VITE_PORT=' '$fp/logs/alpha--pgr.log' && git -C '$fp/group/repos/gamma' cat-file -e main:work-pgr.txt"

# No declaration: nothing is set and nothing is recorded, as before.
fpt lane "$(fp_job "$fp/plain" pn plain)" > /dev/null 2>&1
check "a project that declares no port gets no variable, no PORT line and no record" \
  "[ \"\$(fp_seen worker pn)\" = unset ] && [ \"\$(fp_seen gate pn)\" = unset ] && ! grep -q ' PORT: ' '$fp/logs/alpha--pn.log' && git -C '$fp/plain' cat-file -e main:work-pn.txt && [ -z \"\$(ls '$fp/home/ports')\" ]"
