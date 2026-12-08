# Sourced by self-test.sh in the clean lane (spec 051): what a newcomer meets on a machine
# that has never seen the backbone. The working tree's tracked files become one commit, an
# empty folder is the HOME, and nothing of this shell's environment goes in but the PATH.
# The clone's own whole suite runs only in a lane of its own: just self-test-lane cleansuite.

cm="$tmp/clean"; cmh="$cm/home"; mkdir -p "$cmh/Desktop" "$cm/T" "$cm/one"
cm=$(cd "$cm" && pwd -P); cmh="$cm/home"
cm_real=$(cd "$HOME" && pwd -P)
# The fetched hooks are a tool like those on the PATH: no check downloads them again.
cm_prek="${PREK_HOME:-$HOME/.cache/prek}"
cm_env=(env -i HOME="$cmh" PATH="$PATH" TMPDIR="$cm/T" LANG="${LANG:-C.UTF-8}" PREK_HOME="$cm_prek" \
  AI_BACKBONE_OFFLINE=1 AI_BACKBONE_NO_MAP=1 npm_config_offline=true)
# So is the Rust that checks.yml installs: rustup finds its toolchains through the HOME, and
# the suite looks for cargo-audit there.
cm_rustup="${RUSTUP_HOME:-$HOME/.rustup}"
[ ! -d "$cm_rustup" ] || cm_env+=(RUSTUP_HOME="$cm_rustup")
mkdir -p "$cmh/.cargo/bin"
[ ! -x "$HOME/.cargo/bin/cargo-audit" ] || ln -s "$HOME/.cargo/bin/cargo-audit" "$cmh/.cargo/bin/cargo-audit"
cm_guard=()
cm_sentinel=""
if [ "$(uname -s)" = Darwin ] && /usr/bin/sandbox-exec -p '(version 1)(allow default)' /usr/bin/true 2>/dev/null; then
  # macOS: every file of the real HOME is a sentinel. Reading one is refused, the tools aside.
  {
    printf '(version 1)\n(allow default)\n(deny file-read-data (subpath "%s"))\n' "$cm_real"
    printf '(allow file-read-data (subpath "%s"))\n' "$cm" "$cm_prek" "$cm_real/.local/share/uv" "$cm_real/.cargo/bin" "$cm_rustup"
    IFS=:; for d in $PATH; do case "$d" in "$cm_real"/*) printf '(allow file-read-data (subpath "%s"))\n' "$d" ;; esac; done; unset IFS
  } > "$cm/guard.sb"
  cm_guard=(/usr/bin/sandbox-exec -f "$cm/guard.sb")
elif [ "$(uname -s)" = Linux ]; then
  # Linux: one planted file, its access time older than its change, so a read moves it.
  cm_sentinel=$(mktemp "$cm_real/.ai-backbone-sentinel.XXXXXX"); trap 'rm -rf "$tmp"; rm -f "$cm_sentinel"' EXIT
  echo sentinel > "$cm_sentinel"; touch -a -d '3 days ago' "$cm_sentinel"; cm_atime=$(stat -c %X "$cm_sentinel")
  cat "$cm_sentinel" >/dev/null
  if [ "$(stat -c %X "$cm_sentinel")" = "$cm_atime" ]; then
    echo "  skipped: the sentinel in the real HOME, whose disk keeps no access times"; rm -f "$cm_sentinel"; cm_sentinel=""
  else
    touch -a -d '3 days ago' "$cm_sentinel"; cm_atime=$(stat -c %X "$cm_sentinel")
  fi
fi
cm_in() { ( cd "$1" && shift && "${cm_env[@]}" ${cm_guard[@]+"${cm_guard[@]}"} "$@" ); }

( cd "$root" && git ls-files -z | while IFS= read -r -d '' f; do
    [ -e "$f" ] || [ -L "$f" ] || continue
    mkdir -p "$cm/one/$(dirname "$f")"; cp -P "$f" "$cm/one/$f"
  done )
# The public commit leaves the [backbone] table of .ai-backbone/project.toml out (spec 051):
# with publish = false there, every clone would stay on its first version and never publish.
cm_pt="$cm/one/.ai-backbone/project.toml"
if [ -f "$cm_pt" ]; then
  awk '/^[[:space:]]*\[/ { s = $0; gsub(/[[:space:]]/, "", s); skip = (s == "[backbone]") } !skip' "$cm_pt" > "$cm_pt.new" && mv "$cm_pt.new" "$cm_pt"
fi
( cd "$cm/one" && git init -q -b main && git add -A -f && git commit -q --no-verify -m "chore: the backbone" )
# A name to commit as, as checks.yml gives its runner.
printf '[user]\n\tname = Newcomer\n\temail = newcomer@example.invalid\n[init]\n\tdefaultBranch = main\n' > "$cmh/.gitconfig"
if [ ${#cm_guard[@]} -gt 0 ]; then
  check "the guard is on: the real HOME cannot be listed from the clean machine" "! cm_in '$cmh' ls '$cm_real'"
fi
cm_bb="$cmh/Desktop/ai-backbone"; cm_app="$cmh/Desktop/my-app"
check "a clone of the one commit lands in the empty HOME's Desktop/ai-backbone" \
  "cm_in '$cmh/Desktop' git clone -q 'file://$cm/one' ai-backbone && [ \"\$(git -C '$cm_bb' rev-list --count HEAD)\" = 1 ]"
check "the clone is not kept local: just _backbone-publish . says yes" \
  "[ \"\$(cm_in '$cm_bb' just _backbone-publish .)\" = yes ]"
check "just new-project my-app makes the project beside it" \
  "cm_in '$cm_bb' just new-project my-app && [ -f '$cm_app/.ai-backbone/core.just' ]"
check "the guide's example name beside the clone is not taken for a private one" \
  "out=\$(cm_in '$cm_bb' just _sibling-names '$cm_bb') && ! grep -qx my-app <<<\"\$out\""
out=$(cm_in "$cm_app" just doctor 2>&1); rc=$?
check "just doctor there shows no MISS" "[ $rc -eq 0 ] && grep -q '^Repo:' <<<\"\$out\" && ! grep -qE '^  (MISS|FAIL)' <<<\"\$out\""
echo "hello" > "$cm_app/src/hello.txt"
cm_n=$(git -C "$cm_app" rev-list --count HEAD)
out=$(cm_in "$cm_app" just save first 2>&1); rc=$?
check "just save first makes one commit" \
  "[ $rc -eq 0 ] && [ \"\$(git -C '$cm_app' rev-list --count HEAD)\" = $((cm_n+1)) ] && [ -z \"\$(git -C '$cm_app' status --porcelain)\" ]"
# gitleaks ran if it refuses: a made-up token in the next save is stopped by that hook.
printf 'token = "ghp_%s"\n' "R7kQ2mX9vB4nT8wZ1cL6yH3jD5sF0gPaUeKi" > "$cm_app/src/leak.txt"
out=$(cm_in "$cm_app" just save second 2>&1); rc=$?
check "gitleaks ran in that save's hooks: the same save with a token in it is refused by it" \
  "[ $rc -ne 0 ] && grep -qi 'gitleaks' <<<\"\$out\" && [ \"\$(git -C '$cm_app' rev-list --count HEAD)\" = $((cm_n+1)) ]"
if [ "${AI_BACKBONE_SUITE_LANE:-all}" = cleansuite ]; then
  cm_log="$cm/self-test.log"
  cm_guard=()   # the suite starts sandboxes of its own, and one cannot start inside another
  cm_in "$cm_bb" just brain-init >/dev/null 2>&1
  cm_in "$cm_bb" just self-test > "$cm_log" 2>&1; rc=$?  # Each FAIL with the lines its check printed, and the clone's total.
  out=$(awk '/^  FAIL/ { p = 1; print; next } /^        [^|]/ { if (p) print; next } { p = 0 } /^[0-9]+ ok, /' "$cm_log" | tail -12)
  echo "  the clone's suite: $(grep -E '^[0-9]+ ok, ' "$cm_log" | tail -1)"
  check "the clone's own just self-test is green" "[ $rc -eq 0 ]"
fi
if [ -n "$cm_sentinel" ]; then
  check "the sentinel in the real HOME was never opened" "[ \"\$(stat -c %X '$cm_sentinel')\" = $cm_atime ]"
  rm -f "$cm_sentinel"
fi
