# Sourced by self-test.sh in the inbox lane (spec 054). No network: the forge is a
# script that answers from fixtures/inbox.json, GitHub's answer shapes with made-up
# names, and from $FAKE_INBOX_OVER, the answers one check changes.
( cd "$root" && just new-project "$tmp/in54" en ) >/dev/null 2>&1
cd "$tmp/in54" || exit 1
cat > "$tmp/in54-forge.py" << 'EOF'
import json, os, sys
if len(sys.argv) != 2:
    sys.exit("the inbox only reads: " + " ".join(sys.argv[1:]))
answers = json.load(open(os.environ["FAKE_INBOX"], encoding="utf-8"))
over = os.environ.get("FAKE_INBOX_OVER")
if over:
    answers.update(json.load(open(over, encoding="utf-8")))
answer = answers.get(sys.argv[1])
if isinstance(answer, str):
    sys.exit(answer)
if answer is None:
    sys.exit("gh: Not Found (HTTP 404)")
print(json.dumps(answer))
EOF
in54() { env -u AI_BACKBONE_NO_INBOX XDG_CACHE_HOME="$tmp/in54-cache" FAKE_INBOX="$root/.ai-backbone/fixtures/inbox.json" AI_BACKBONE_FORK_FORGE="$tmp/in54-forge.py" "$@"; }
in54 just inbox > "$tmp/in54.out" 2>&1
cat > "$tmp/in54.want" << 'EOF'
waits | upstream/widget#12 | alice | 2026-12-02 15:00Z | author | Keep the window size
waits | our-login/tool#3 | newcomer | 2026-12-02 14:40Z | subscribed | Does it run on Linux?
waits | upstream/widget#20 | bob | 2026-12-02 14:30Z | mention | Which API should stay?
waits | upstream/gadget#5 | carol | 2026-12-02 14:20Z | review_requested | Faster start
waits | upstream/widget@fix/size | ci | 2026-12-02 13:50Z | ci failed | Tests: https://github.com/upstream/widget/actions/runs/81 (also red on the default branch)
waits | our-login/tool@feat | ci | 2026-12-02 13:30Z | ci failed | Tests: https://github.com/our-login/tool/actions/runs/71
news  | upstream/widget#30 | alice | 2026-12-02 14:10Z | subscribed | Roadmap
news  | upstream/widget#9 | alice | 2026-12-02 13:59Z | author, closed | Fix a typo
EOF
check "just inbox lists each waiting thread once, then the news, and no thread whose last word is ours" "diff '$tmp/in54.want' '$tmp/in54.out'"
check "a red run says when the default branch is red too, and a workflow green again is not listed" \
  "[ \$(grep -c 'also red on the default branch' '$tmp/in54.out') = 1 ] && ! grep -q 'Lint' '$tmp/in54.out'"
check "session-start says how many wait" "in54 just session-start > '$tmp/in54-ss.out' 2>&1; grep -qx 'inbox: 6 waiting on us' '$tmp/in54-ss.out'"
in54 just inbox --new > "$tmp/in54-new.out" 2>&1
check "the first --new prints everything listed" "diff '$tmp/in54.want' '$tmp/in54-new.out'"
in54 just inbox --new > "$tmp/in54-new.out" 2>&1; rc=$?
check "a second --new prints nothing and exits 0" "[ $rc -eq 0 ] && [ ! -s '$tmp/in54-new.out' ]"
# The same answers, with one new word on a thread that was ours and our answer on one that waited.
"$py" - "$root/.ai-backbone/fixtures/inbox.json" "$tmp/in54-over.json" << 'EOF'
import json, sys
f = json.load(open(sys.argv[1], encoding="utf-8"))
key = "notifications?all=true&per_page=50&page=1"
f[key][1]["updated_at"] = "2026-12-02T16:00:00Z"
seven = "repos/upstream/widget/issues/7/comments?per_page=100&page=1"
f[seven].append({"user": {"login": "alice"}, "created_at": "2026-12-02T16:00:00Z"})
f["repos/our-login/tool/issues/3"]["comments"] = 1
three = "repos/our-login/tool/issues/3/comments?per_page=100&page=1"
f[three] = [{"user": {"login": "our-login"}, "created_at": "2026-12-02T15:30:00Z"}]
json.dump({k: f[k] for k in (key, seven, three, "repos/our-login/tool/issues/3")}, open(sys.argv[2], "w", encoding="utf-8"))
EOF
in54 env FAKE_INBOX_OVER="$tmp/in54-over.json" just inbox --new > "$tmp/in54-new.out" 2>&1
check "--new then prints only the thread with a new word" \
  "[ \"\$(cat '$tmp/in54-new.out')\" = 'waits | upstream/widget#7 | alice | 2026-12-02 16:00Z | author | A crash on start' ]"
check "a thread we answered no longer waits" "in54 env FAKE_INBOX_OVER='$tmp/in54-over.json' just inbox > '$tmp/in54.out' && ! grep -q 'tool#3' '$tmp/in54.out' && grep -q 'widget#7' '$tmp/in54.out'"
printf '{"notifications?all=true&per_page=50&page=1": []}\n' > "$tmp/in54-none.json"
check "with nothing waiting session-start prints no inbox line" "in54 env FAKE_INBOX_OVER='$tmp/in54-none.json' just session-start > '$tmp/in54-ss.out' 2>&1; grep -q '^=== LAST COMMITS' '$tmp/in54-ss.out' && ! grep -q '^inbox:' '$tmp/in54-ss.out'"
# A token that cannot read notifications: the fork cache instead.
printf '{"notifications?all=true&per_page=50&page=1": "gh: Resource not accessible by personal access token (HTTP 403)"}\n' > "$tmp/in54-403.json"
mkdir -p repos/widget brain/forks/widget
printf '{"upstream": "https://github.com/upstream/widget.git"}\n' > brain/forks/widget/state.json
printf '{"refreshed_epoch": %s, "open_prs": [{"number": 12, "title": "Keep the window size"}]}\n' "$(date +%s)" > brain/forks/widget/cache.json
in54 env FAKE_INBOX_OVER="$tmp/in54-403.json" just inbox > "$tmp/in54.out" 2>&1; rc=$?
check "a token that cannot read notifications is said in one line, then the fork cache's pull requests, exit 0" \
  "[ $rc -eq 0 ] && [ \$(wc -l < '$tmp/in54.out') -eq 2 ] && grep -q '^inbox: this token cannot read notifications' '$tmp/in54.out' && grep -qx 'fork  | upstream/widget#12 | cache just now | Keep the window size' '$tmp/in54.out'"
out=$(in54 env FAKE_INBOX_OVER="$tmp/in54-403.json" just inbox --new 2>/dev/null); rc=$?
check "and --new wakes no watcher for it" "[ $rc -eq 0 ] && [ -z \"\$out\" ]"
check "nor does it fail a session" "in54 env FAKE_INBOX_OVER='$tmp/in54-403.json' just session-start > '$tmp/in54-ss.out' 2>&1 && grep -q '^inbox: not read (this token' '$tmp/in54-ss.out' && grep -q '^=== LAST COMMITS' '$tmp/in54-ss.out'"
check "the session skill carries the reply times, and no __pycache__ is left behind" "grep -q 'within one working day' .agents/skills/session/SKILL.md && [ ! -e .ai-backbone/__pycache__ ]"
