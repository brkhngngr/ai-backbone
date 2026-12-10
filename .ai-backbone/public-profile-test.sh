# Sourced by self-test.sh for spec 052, with the part to run as its argument:
# "profile" in the profile lane (the templates and just public-profile; fixture
# shells only: one throwaway project, its .ai-backbone/project.toml switched
# between a shell, a group, a forks shell and a single repository), "leaks" in
# the leaks lane (the leak check just publish, repo/'s hooks and repo-check
# share, in .ai-backbone/profile_check.py: a fixture shell in a temp folder, a
# bare remote standing in for the public one; every leaked value is put
# together here, so no file of the backbone carries one).
pp_part=${1:-profile}

if [ "$pp_part" = profile ]; then
pp_files='.github/ISSUE_TEMPLATE/bug.md .github/ISSUE_TEMPLATE/idea.md .github/pull_request_template.md AGENTS.md CHANGELOG.md CLAUDE.md CONTRIBUTING.md GEMINI.md SECURITY.md docs/ARCHITECTURE.md'
pp_tpl="$root/.ai-backbone/templates/public"
pp_all() { local f; for f in $pp_files; do [ -f "$1/$f" ] || { echo "missing: $1/$f"; return 1; }; done; }
pp_sum() { ( cd "$1" && find . -path ./.git -prune -o -type f -print | LC_ALL=C sort | while IFS= read -r f; do cksum "$f"; done ); }
pp_clean() { ! grep -rnE '\.ai-backbone|just session-start|/Users/' --exclude-dir=.git "$1"; }

# The templates themselves: one per profile file, each shipped, none naming
# the backbone, a just recipe or a machine path.
pp_listed=$(cd "$pp_tpl" && find . -type f -name '*.tmpl' | sed -e 's|^\./||' -e 's|\.tmpl$||' | LC_ALL=C sort | tr '\n' ' ')
check "one template per profile file (saw: $pp_listed)" "[ '$pp_listed' = \"\$(printf '%s\n' $pp_files | LC_ALL=C sort | tr '\n' ' ')\" ]"
pp_unshipped() { local f; for f in $pp_files; do grep -qx ".ai-backbone/templates/public/$f.tmpl" "$root/.ai-backbone/manifest.txt" || echo "$f"; done; grep -qx .ai-backbone/public_profile.py "$root/.ai-backbone/manifest.txt" || echo public_profile.py; }
check "template-update ships every template and the profile's own helper" "[ -z \"\$(pp_unshipped)\" ]"
check "no template names the backbone, a just recipe or a machine path" \
  "! grep -rniE '\\.ai-backbone|\\bjust\\b|/Users/|/home/|~/|\\.cache-wt|/private/tmp' '$pp_tpl'"
check "CLAUDE.md and GEMINI.md are the one line @AGENTS.md; AGENTS.md is under 150 lines" \
  "[ \"\$(cat '$pp_tpl/CLAUDE.md.tmpl')\" = '@AGENTS.md' ] && [ \"\$(cat '$pp_tpl/GEMINI.md.tmpl')\" = '@AGENTS.md' ] && [ \$(wc -l < '$pp_tpl/AGENTS.md.tmpl') -lt 150 ]"
check "AGENTS.md names a fast and a full command and the never-do list" \
  "grep -qF '\`{{fast}}\`' '$pp_tpl/AGENTS.md.tmpl' && grep -qF '\`{{gate}}\`' '$pp_tpl/AGENTS.md.tmpl' && grep -q 'without saying why' '$pp_tpl/AGENTS.md.tmpl' && grep -q 'hand-edit a generated file' '$pp_tpl/AGENTS.md.tmpl' && grep -q 'commit secrets' '$pp_tpl/AGENTS.md.tmpl' && grep -q 'push to \`main\`' '$pp_tpl/AGENTS.md.tmpl'"
check "CONTRIBUTING.md has the AI-assisted section as the spec words it" \
  "grep -qx '## AI-assisted contributions' '$pp_tpl/CONTRIBUTING.md.tmpl' && grep -qF 'The person who opens the pull request is responsible for every line in it.' '$pp_tpl/CONTRIBUTING.md.tmpl' && grep -qF 'Tests are required and the full gate must be green.' '$pp_tpl/CONTRIBUTING.md.tmpl' && grep -qF 'AI help is disclosed in the pull request description (which tool, which parts).' '$pp_tpl/CONTRIBUTING.md.tmpl' && grep -qF 'A pull request nobody has read is closed.' '$pp_tpl/CONTRIBUTING.md.tmpl'"
check "the pull request template has the AI disclosure box; SECURITY.md is an address to fill, no policy" \
  "grep -qx '## AI disclosure' '$pp_tpl/.github/pull_request_template.md.tmpl' && grep -q '^- \\[ \\] An AI tool helped' '$pp_tpl/.github/pull_request_template.md.tmpl' && grep -q 'fill: the reporting address' '$pp_tpl/SECURITY.md.tmpl' && [ \$(grep -c . '$pp_tpl/SECURITY.md.tmpl') -le 4 ]"

( cd "$root" && just new-project "$tmp/pp52" en ) >/dev/null 2>&1
pp="$tmp/pp52"; cd "$pp" || exit 1

# A shell: repo/ empty, no stack layer.
printf 'layout = "shell"\n' > .ai-backbone/project.toml
git init -q -b main repo
out=$(just public-profile 2>&1); rc=$?
check "an empty repo/ gets every profile file" "[ $rc -eq 0 ] && pp_all repo && grep -q '^Written (10):' <<<\"\$out\" && grep -qx '  CONTRIBUTING.md' <<<\"\$out\""
check "with no stack command the holes stay, and the output says so" \
  "grep -qF '\`{{fast}}\`' repo/AGENTS.md && grep -qF '\`{{gate}}\`' repo/CONTRIBUTING.md && grep -qF 'AGENTS.md: {{fast}}' <<<\"\$out\" && grep -qF 'names no fast test command' <<<\"\$out\" && grep -qF 'names no full gate command' <<<\"\$out\""
check "the project's name fills its hole, and what is left to fill is listed" \
  "grep -qx '# pp52' repo/AGENTS.md && ! grep -rqF '{{project}}' repo --exclude-dir=.git && grep -qF 'AGENTS.md: purpose, in three lines' <<<\"\$out\" && grep -qF 'SECURITY.md: the reporting address, filled by the maintainer' <<<\"\$out\""
check "no written file names .ai-backbone, just session-start or a /Users/ path" "pp_clean repo"
pp_before=$(pp_sum repo)
out=$(just public-profile 2>&1); rc=$?
check "a second run writes nothing and changes no byte" \
  "[ $rc -eq 0 ] && grep -q '^Written: none' <<<\"\$out\" && grep -q 'Already there, not touched: 10' <<<\"\$out\" && [ \"\$(pp_sum repo)\" = \"\$pp_before\" ]"
check "a shell takes no name" "! just public-profile alpha >/dev/null 2>&1 && says 'a shell has one public repository' just public-profile alpha"

# A group: an existing CONTRIBUTING.md and an empty SECURITY.md, and a stack
# layer that names both commands.
cat > .ai-backbone/project.toml <<'EOF'
layout = "group"

[repos.alpha]
kind = "own"
visibility = "public"
remote = ""

[repos.upfork]
kind = "fork"
visibility = "public"
remote = "../upfork.git"
upstream = "../upstream.git"
EOF
git init -q -b main repos/alpha; git init -q -b main repos/upfork
printf 'Our own rules, written by hand.\n' > repos/alpha/CONTRIBUTING.md
cp repos/alpha/CONTRIBUTING.md "$tmp/pp52-contributing"
: > repos/alpha/SECURITY.md
printf "_public-fast:\n    @echo 'cargo test --lib'\n\n_public-gate:\n    @echo 'cargo xtask check'\n" > repos/alpha/Justfile
out=$(just public-profile alpha 2>&1); rc=$?
check "in a group, repos/<name>/ gets every missing file, and the stack layer's commands fill the holes" \
  "[ $rc -eq 0 ] && pp_all repos/alpha && grep -q '^Written (8):' <<<\"\$out\" && grep -qF '\`cargo test --lib\`' repos/alpha/AGENTS.md && grep -qF '\`cargo xtask check\`' repos/alpha/.github/pull_request_template.md && ! grep -rqF '{{' repos/alpha --exclude-dir=.git && ! grep -qF 'names no' <<<\"\$out\""
check "an existing CONTRIBUTING.md with other text is left byte-identical, an empty SECURITY.md stays empty" \
  "cmp -s repos/alpha/CONTRIBUTING.md '$tmp/pp52-contributing' && [ -f repos/alpha/SECURITY.md ] && [ ! -s repos/alpha/SECURITY.md ] && grep -q 'Already there, not touched: 2' <<<\"\$out\""
check "and no file written there names the backbone, its session recipe or a machine path" "pp_clean repos/alpha"
check "a fork in a group is refused, and nothing is written" \
  "! just public-profile upfork >/dev/null 2>&1 && says 'is a fork; it follows its upstream' just public-profile upfork && [ -z \"\$(ls -A repos/upfork | grep -vx .git)\" ]"

# A forks shell and a single repository are refused.
printf 'layout = "forks"\n' > .ai-backbone/project.toml
check "a forks shell is refused, and nothing is written" \
  "! just public-profile >/dev/null 2>&1 && says 'this is a forks shell' just public-profile && [ -z \"\$(ls -A repos/upfork | grep -vx .git)\" ]"
rm -f .ai-backbone/project.toml
check "a single repository is refused: it has no repo/ to write into" "! just public-profile >/dev/null 2>&1 && says 'this project is neither' just public-profile"
cd "$root" || exit 1
fi

if [ "$pp_part" = leaks ]; then
( cd "$root" && just new-project "$tmp/lk52" en ) >/dev/null 2>&1
lk="$tmp/lk52"; cd "$lk" || exit 1
printf 'layout = "shell"\n' > .ai-backbone/project.toml
printf 'repo/\n' >> .gitignore
lk_name="Quor""valent"
mkdir -p brain && printf '# names that never go public\n%s\n' "$lk_name" > brain/private-names.txt
git init -q -b main repo
printf '# A public project\n\nRun the tests with ./check.\n' > repo/README.md
printf '# Changelog\n\n- Started from %s.\n' '`just session-start`' > repo/CHANGELOG.md
mkdir -p repo/src && printf 'fn main() {}\n' > repo/src/main.rs
printf 'You can just save the file and run it again.\n' > repo/NOTES.md
( cd repo && git add -A && git commit -q --no-verify -m "feat: the first code" )
git init -q --bare -b main "$tmp/lk52-public.git" && git -C repo remote add origin "$tmp/lk52-public.git"
lk_remote() { git -C "$tmp/lk52-public.git" rev-parse -q --verify main 2>/dev/null || echo none; }
out=$(just publish 2>&1); rc=$?
check "a clean repo/ publishes; CHANGELOG.md may name a backbone recipe, prose 'just save' is no command" \
  "[ $rc -eq 0 ] && [ \"\$(lk_remote)\" = \"\$(git -C repo rev-parse HEAD)\" ]"
check "the leak check reads no hit in it" "[ -z \"\$('$py' .ai-backbone/profile_check.py repo range < /dev/null)\" ]"

# One leak per kind, each committed with --no-verify so no hook stood in the
# way: just publish refuses, names file and kind, prints no value, and the
# public remote stays where it was.
lk_was=$(lk_remote)
lk_refuses() {  # label, file, kind, value
  local label=$1 file=$2 kind=$3 value=$4 out rc
  ( cd repo && git add -A && git commit -q --no-verify -m "feat: $label" )
  out=$(just publish 2>&1); rc=$?
  check "publish refuses $label: names $file and $kind" \
    "[ $rc -ne 0 ] && grep -qF '  $kind in $file' <<<\"\$out\" && grep -q '^Not sent' <<<\"\$out\""
  check "and prints no value of $label, on stdout or stderr" "! grep -qiF -- '$value' <<<\"\$out\""
  check "and nothing of $label reached the public remote" "[ \"\$(lk_remote)\" = '$lk_was' ]"
  git -C repo reset -q --hard HEAD~1; git -C repo clean -qfdx
}
mkdir -p repo/.claude && printf '{"model": "%s"}\n' "leak""fixture-model" > repo/.claude/settings.json
lk_refuses ".claude/settings.json" ".claude/settings.json" backbone-entry "leakfixture-model"
lk_home="/Users/""leakfixture/"
printf 'const ROOT: &str = "%sproject";\n' "$lk_home" > repo/src/where.rs
lk_refuses "a /Users/ path" src/where.rs machine-path "$lk_home"
lk_wt=".cache""-wt/"
printf 'lane = "../%sfleet/one"\n' "$lk_wt" > repo/src/lane.toml
lk_refuses "a .cache-wt/ path" src/lane.toml machine-path "$lk_wt"
lk_rec="session""-start"
printf '# Rules\n\nRun %sjust %s%s first.\n' '`' "$lk_rec" '`' > repo/AGENTS.md
lk_refuses "just session-start in AGENTS.md" AGENTS.md backbone-recipe "$lk_rec"
printf 'Thanks to %s.\n' "quor-valent" > repo/src/credit.txt
lk_refuses "a private name" src/credit.txt private-name "quor"

# A leak added and taken out again in commits not yet public still leaves
# with them.
printf 'pub const X: &str = "%sx";\n' "$lk_home" > repo/src/gone.rs
( cd repo && git add -A && git commit -q --no-verify -m "feat: in" && git rm -q src/gone.rs && git commit -q --no-verify -m "fix: out" )
out=$(just publish 2>&1); rc=$?
check "a leak a later commit deletes is still refused, named by its commit" \
  "[ $rc -ne 0 ] && grep -q '  machine-path in src/gone.rs (commit ' <<<\"\$out\" && ! grep -qF '$lk_home' <<<\"\$out\" && [ \"\$(lk_remote)\" = '$lk_was' ]"
git -C repo reset -q --hard HEAD~2

# The hooks the shell writes into repo/ repeat it: a commit, and a plain push.
just _shell-hooks
mkdir -p repo/.claude && printf '{}\n' > repo/.claude/settings.json
git -C repo add -A
out=$(git -C repo commit -qm "feat: settings" 2>&1); rc=$?
check "repo/'s commit hook refuses a backbone entry, naming it as staged" \
  "[ $rc -ne 0 ] && grep -qF '  backbone-entry in .claude/settings.json (staged)' <<<\"\$out\" && [ \"\$(git -C repo log -1 --format=%s)\" = 'feat: the first code' ]"
( cd repo && git commit -q --no-verify -m "feat: settings" )
out=$(git -C repo push -q origin main 2>&1); rc=$?
check "a plain git push after --no-verify meets the pre-push hook" \
  "[ $rc -ne 0 ] && grep -qF '  backbone-entry in .claude/settings.json' <<<\"\$out\" && [ \"\$(lk_remote)\" = '$lk_was' ]"
check "and just publish after it still refuses" "! just publish >/dev/null 2>&1 && [ \"\$(lk_remote)\" = '$lk_was' ]"

# A recipe the repository's own Justfile defines is its own to name.
git -C repo reset -q --hard HEAD~1; git -C repo clean -qfdx
printf 'release:\n    ./check\n' > repo/Justfile
printf 'Cut one with %sjust release%s.\n' '`' '`' >> repo/README.md
( cd repo && git add -A && git commit -q -m "docs: how to release" )
check "a recipe repo/'s own Justfile defines is not a backbone recipe" \
  "just publish >/dev/null 2>&1 && [ \"\$(lk_remote)\" = \"\$(git -C repo rev-parse HEAD)\" ]"

# A forks shell is not checked: its files are upstream's.
mkdir -p repo/.claude && printf '{}\n' > repo/.claude/settings.json
( cd repo && git add -A && git commit -q --no-verify -m "feat: settings" )
printf 'layout = "forks"\n' > .ai-backbone/project.toml
check "a forks shell is not checked" \
  "[ -z \"\$('$py' .ai-backbone/profile_check.py repo range < /dev/null)\" ] && just _publish-scan repo range"
printf 'layout = "shell"\n' > .ai-backbone/project.toml
check "the same repository in a shell is" "! just _publish-scan repo range >/dev/null 2>&1"
git -C repo reset -q --hard HEAD~1; git -C repo clean -qfdx

# repo-check reads the same lists: the new entries, a machine path and a
# private name in a group repository's tracked files.
cat > .ai-backbone/project.toml <<'EOF'
layout = "group"

[repos.lkg]
kind = "own"
visibility = "public"
remote = "../lkg.git"
EOF
git init -q -b main repos/lkg
for f in README.md LICENSE CONTRIBUTING.md SECURITY.md CHANGELOG.md .gitignore; do printf 'x\n' > "repos/lkg/$f"; done
mkdir -p repos/lkg/graphify-out && printf '{}\n' > repos/lkg/graphify-out/graph.json
printf 'tmp = "/private/tmp/x"\nby %s\n' "$lk_name" > repos/lkg/app.txt
( cd repos/lkg && git add -A && git commit -q --no-verify -m "feat: lkg" )
out=$(just repo-check lkg 2>&1); rc=$?
check "repo-check fails graphify-out/, a /private/tmp path and a private name from the same lists" \
  "[ $rc -ne 0 ] && grep -qF 'FAIL no backbone trace: graphify-out/' <<<\"\$out\" && grep -qF 'FAIL no absolute home paths in tracked files: app.txt' <<<\"\$out\" && grep -qF 'FAIL no private names in tracked files: 1 file(s): app.txt' <<<\"\$out\" && ! grep -qiF 'quorvalent' <<<\"\$out\""
# A group repository registered as private may name the backbone and this
# machine: its remote is private too. Secrets and private names stay refused.
lkp_toml() {  # the visibility line, or nothing
  printf 'layout = "group"\n\n[repos.lkp]\nkind = "own"\n%s\nremote = "../lkp.git"\n' "$1" > .ai-backbone/project.toml
}
lkp_remote() { git -C "$tmp/lkp.git" rev-parse -q --verify "$1" 2>/dev/null || echo none; }
lkp_toml 'visibility = "private"'
git init -q --bare -b main "$tmp/lkp.git"; git init -q -b main repos/lkp
git -C repos/lkp remote add origin "$tmp/lkp.git"
mkdir -p repos/lkp/.claude && printf '{}\n' > repos/lkp/.claude/settings.json
printf 'Run %sjust %s%s in %sproject.\n' '`' "$lk_rec" '`' "$lk_home" > repos/lkp/NOTES.md
( cd repos/lkp && git add -A && git commit -q --no-verify -m "feat: lkp" )
lkp_toml 'visibility = "public"'
out=$(just publish lkp 2>&1); rc=$?
check "a group repository registered public is refused for all three kinds" \
  "[ $rc -ne 0 ] && grep -qF '  backbone-entry in .claude/settings.json' <<<\"\$out\" && grep -qF '  backbone-recipe in NOTES.md' <<<\"\$out\" && grep -qF '  machine-path in NOTES.md' <<<\"\$out\" && [ \"\$(lkp_remote main)\" = none ]"
lkp_toml ''
out=$(just _publish-scan repos/lkp range 2>&1); rc=$?
check "and so is one with no visibility written" "[ $rc -ne 0 ] && grep -qF '  machine-path in NOTES.md' <<<\"\$out\""
lkp_toml 'visibility = "private"'
out=$(just publish lkp 2>&1); rc=$?
check "the same repository registered private publishes" \
  "[ $rc -eq 0 ] && [ \"\$(lkp_remote main)\" = \"\$(git -C repos/lkp rev-parse HEAD)\" ]"
git -C repos/lkp worktree add -q -b lane "$lk/.wt/lkp--job" 2>/dev/null
printf 'root = "%sx"\n' "$lk_home" > .wt/lkp--job/lane.toml
out=$(cd .wt/lkp--job && git add -A && git commit -qm "feat: lane" 2>&1 && git push -q origin lane 2>&1); rc=$?
check "a lane's worktree of it commits and pushes through the hooks" \
  "[ $rc -eq 0 ] && [ \"\$(lkp_remote lane)\" = \"\$(git -C .wt/lkp--job rev-parse HEAD)\" ]"
printf 'Thanks to %s.\n' "$lk_name" > repos/lkp/credit.txt
printf 'key = "%s"\n' "gh""p_$(printf 'a1%.0s' $(seq 20))" > repos/lkp/key.txt
( cd repos/lkp && git add -A && git commit -q --no-verify -m "feat: more" )
out=$(just publish lkp 2>&1); rc=$?
check "a private name and a secret are still refused in it" \
  "[ $rc -ne 0 ] && grep -qF '  private-name in credit.txt' <<<\"\$out\" && grep -qF 'a GitHub token in key.txt' <<<\"\$out\" && ! grep -qF 'machine-path' <<<\"\$out\""
git -C repos/lkp reset -q --hard HEAD~1

# The registration is held against the real remote; a stub gh answers for it.
mkdir -p "$tmp/lk-bin"
printf '#!/bin/sh\necho "$*" >> "%s"\ncat "%s"\n' "$tmp/lk-gh.log" "$tmp/lk-gh.answer" > "$tmp/lk-bin/gh"; chmod +x "$tmp/lk-bin/gh"
git -C repos/lkp remote set-url origin https://github.com/example/lkp.git
lkp_scan() { printf '%s' "$1" > "$tmp/lk-gh.answer"; env -u AI_BACKBONE_OFFLINE PATH="$tmp/lk-bin:$PATH" just _publish-scan repos/lkp range 2>&1; }
out=$(lkp_scan true); rc=$?
check "a private registration on a private GitHub remote passes" "[ $rc -eq 0 ] && grep -qF 'github.com/example/lkp' '$tmp/lk-gh.log'"
out=$(lkp_scan false); rc=$?
check "a private registration on a public remote is refused, and it says so" \
  "[ $rc -ne 0 ] && grep -qF 'registered as private, but its remote is public' <<<\"\$out\""
out=$(lkp_scan ''); rc=$?
check "a remote nobody can vouch for gets the full check, and it says why" \
  "[ $rc -ne 0 ] && grep -qF '  machine-path in NOTES.md' <<<\"\$out\" && grep -qF 'could not be confirmed as private' <<<\"\$out\""

# Before it turns public: every commit of every branch meets the full check,
# the ones its private remote already has too.
git -C repos/lkp remote set-url origin "$tmp/lkp.git"
git -C repos/lkp rm -qr .claude NOTES.md; git -C repos/lkp commit -q --no-verify --allow-empty -m "chore: clean"
out=$(just _public-ready lkp 2>&1); rc=$?
check "the check before turning public reads the history a private remote already has" \
  "[ $rc -ne 0 ] && grep -q '  machine-path in NOTES.md (commit ' <<<\"\$out\""
# The group shell's own repository holds the backbone and .claude/ by design, so
# once it is known private (visibility = "private" at the top of project.toml,
# on a private remote) only secrets and private names are read, as for any push
# (docs/shells.md). Marked public, or not known, it gets the whole check, as a
# repos/<name> registered public does.
printf 'layout = "group"\nvisibility = "private"\n\n[repos.lks]\nkind = "own"\nvisibility = "public"\nremote = "../lks.git"\n' > .ai-backbone/project.toml
git init -q --bare -b main "$tmp/lks.git"; git init -q -b main repos/lks
git -C repos/lks remote add origin "$tmp/lks.git"
mkdir -p repos/lks/.claude && printf '{}\n' > repos/lks/.claude/settings.json
( cd repos/lks && git add -A && git commit -q --no-verify -m "feat: lks" )
git init -q --bare -b main "$tmp/lk-shell.git"
git remote get-url origin >/dev/null 2>&1 && git remote set-url origin "$tmp/lk-shell.git" || git remote add origin "$tmp/lk-shell.git"
mkdir -p .claude && printf '{}\n' > .claude/settings.json
git add -f .ai-backbone .claude/settings.json AGENTS.md
git commit -q --no-verify -m "chore: the shell holds the backbone"
lks_shell() { git -C "$tmp/lk-shell.git" rev-parse -q --verify "$1" 2>/dev/null || echo none; }
lks_branch=$(git symbolic-ref --short HEAD)
out=$(just publish shell 2>&1); rc=$?
check "a group shell publishes its own .ai-backbone/, .claude/ and AGENTS.md to its private remote" \
  "[ $rc -eq 0 ] && [ \"\$(lks_shell \"$lks_branch\")\" = \"\$(git rev-parse HEAD)\" ] && ! grep -qF 'backbone-entry' <<<\"\$out\""
printf 'key = "%s"\n' "gh""p_$(printf 'a1%.0s' $(seq 20))" > shell-key.txt
git add -f shell-key.txt && git commit -q --no-verify -m "chore: a key"
lks_was=$(lks_shell "$lks_branch")
out=$(just publish shell 2>&1); rc=$?
check "a secret committed in the group shell is still refused" \
  "[ $rc -ne 0 ] && grep -qF 'a GitHub token in shell-key.txt' <<<\"\$out\" && [ \"\$(lks_shell \"$lks_branch\")\" = '$lks_was' ]"
git reset -q --hard HEAD~1
sed -i.bak 's/^visibility = "private"$/visibility = "public"/' .ai-backbone/project.toml && rm -f .ai-backbone/project.toml.bak
git add -f .ai-backbone/project.toml
git commit -q --no-verify -m "chore: the shell is marked public"
out=$(just publish shell 2>&1); rc=$?
check "a group shell marked public still gets backbone-entry refused" \
  "[ $rc -ne 0 ] && grep -q 'backbone-entry in ' <<<\"\$out\" && [ \"\$(lks_shell \"$lks_branch\")\" = '$lks_was' ]"
git reset -q --hard HEAD~1
out=$(just publish lks 2>&1); rc=$?
check "a repos/<name> registered public that tracks .claude/ is still refused with backbone-entry" \
  "[ $rc -ne 0 ] && grep -qF '  backbone-entry in .claude/settings.json' <<<\"\$out\" && [ \"\$(git -C '$tmp/lks.git' rev-parse -q --verify main || echo none)\" = none ]"

fi
