#!/usr/bin/env python3
"""What a public repository must hold and what it must never hold (spec 052).

Two sections, one file:

1. The public profile, the part of `just repo-check` of task 3.
2. The leak check of task 4: one list, three callers (repo-check, just
   publish and the hooks the shell writes into repo/).

groups.repo_check calls check() once per public repository, with its own
PASS/FAIL and WARN printers, so a failure here fails the repository.

How AGENTS.md names its two commands, so a check can find them: a Markdown
table row whose first cell says "fast" names the fast tests, and a row whose
first cell says "gate" names the full gate; the command is the first
`backticked` text in the row's last cell. The public AGENTS.md template
writes exactly that:

    | Fast tests, while you work and before every commit | `cargo test --lib` |
    | The full gate, before every pull request | `cargo xtask check` |

A workflow under .github/workflows/ runs a command when its text holds the
command as written (spaces squeezed).

The leak check, by kind:

  backbone-entry   a tracked path under one of BACKBONE_ENTRIES at the top
  backbone-recipe  a backbone recipe run as a command (`just session-start`),
                   in any file but CHANGELOG.md, unless the repository's own
                   Justfile defines a recipe of that name
  machine-path     a path of this machine (MACHINE_PATH)
  private-name     a name from the shell's brain/private-names.txt (and, in a
                   group, brain/<name>/private-names.txt)

The backbone recipes are read from the shell's .ai-backbone/core.just, every
recipe not starting with an underscore, so the list cannot drift from it.
A recipe counts where it reads as a command: at the start of a backticked
span, of a line, or of a segment after && || ; | $( or (, past a $ prompt,
a list dash or a YAML run:. Prose such as "you can just save it" never does.

Callers: `just repo-check` (groups.py, the files of the working tree),
`_publish-scan` for `just publish` (range: HEAD's files and the commits
no ref of origin has) and for the hooks the shell writes into the repository
(push: what a push sends; staged: what a commit adds). It prints one line
per hit, the kind, a tab and the place, never the matched text. A forks
shell, a fork or the backbone inside a group, and public_check = false are exempt, as for repo-check. The shell's own
repository (a group) meets the names only when `visibility = "private"` is
written at the top of project.toml, or the forge says private; public or
unknown gets the full check.

A group repository registered with visibility = "private" is checked for private
names only. What a push sends is let through on that word only when the real
remote is private too: a folder on this machine, or a forge where gh says so. A
public remote is refused (exit 3); an unknown one gets the full check.

Usage: profile_check.py DIR range|push REMOTE|staged|tree   (push reads refs on stdin)
"""

from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import tomllib


# --- 1. The public profile (task 3) ------------------------------------------

POINTER = "@AGENTS.md"
PROFILE_FILES = ("AGENTS.md", "CLAUDE.md", "GEMINI.md", ".github/pull_request_template.md")
ISSUE_KINDS = {"bug": ("bug",), "idea": ("idea", "feature")}
AI_SECTION = re.compile(r"(?im)^#{1,6}\s+AI-assisted contributions\s*$")
COMMAND_CELL = re.compile(r"`([^`]+)`")
HOLE = re.compile(r"\{\{\w+\}\}")
AGENTS_MAX_LINES = 150


def read(path):
    try:
        return path.read_text(encoding="utf-8", errors="replace") if path.is_file() else None
    except OSError:
        return None


def issue_templates(repo):
    folder = repo / ".github" / "ISSUE_TEMPLATE"
    names = [p.name.lower() for p in folder.iterdir() if p.is_file()] if folder.is_dir() else []
    return [kind for kind, words in ISSUE_KINDS.items()
            if not any(name.startswith(words) for name in names)]


def missing_files(repo):
    missing = [name for name in PROFILE_FILES if not (repo / name).is_file()]
    missing += [f".github/ISSUE_TEMPLATE/ ({kind} template)" for kind in issue_templates(repo)]
    return missing


def agents_commands(text):
    """The fast and the gate command AGENTS.md names, "" for one it does not."""
    found = {"fast": "", "gate": ""}
    for line in text.splitlines():
        line = line.strip()
        if not line.startswith("|"):
            continue
        cells = [cell.strip() for cell in line.strip("|").split("|")]
        if len(cells) < 2:
            continue
        first = cells[0].lower()
        command = COMMAND_CELL.search(cells[-1])
        for kind in found:
            if re.search(rf"\b{kind}\b", first) and command and not found[kind]:
                found[kind] = command.group(1).strip()
    return found


def squeeze(text):
    return " ".join(text.split())


def workflows(repo):
    folder = repo / ".github" / "workflows"
    if not folder.is_dir():
        return []
    paths = sorted(p for p in folder.iterdir() if p.is_file() and p.suffix in (".yml", ".yaml"))
    return [squeeze(read(p) or "") for p in paths]


def front_matter(text):
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return None
    fields, key = {}, None
    for line in lines[1:]:
        if line.strip() == "---":
            return fields
        match = re.match(r"([A-Za-z_][\w-]*):\s*(.*)$", line)
        if match and not line[:1].isspace():
            key, value = match.group(1), match.group(2).strip()
            fields[key] = "" if value in (">", "|", ">-", "|-") else value.strip("\"'")
        elif key and line.strip():
            fields[key] = (fields[key] + " " + line.strip()).strip()
    return None


def skill_problem(folder):
    text = read(folder / "SKILL.md")
    if text is None:
        return "no SKILL.md"
    fields = front_matter(text)
    if fields is None:
        return "no front matter (--- name, description ---)"
    problems = []
    if fields.get("name", "") != folder.name:
        problems.append(f"name is '{fields.get('name', '')}', not the folder name '{folder.name}'")
    if not fields.get("description"):
        problems.append("description is empty")
    return "; ".join(problems)


def check(repo, result, warning):
    """Print the profile's PASS/FAIL and WARN lines through the caller's printers."""
    missing = missing_files(repo)
    result(not missing, "profile files", ", ".join(f"missing {name}" for name in missing))

    for name in ("CLAUDE.md", "GEMINI.md"):
        text = read(repo / name)
        if text is not None:
            result(text.strip() == POINTER, f"{name} is the one line {POINTER}",
                   "" if text.strip() == POINTER else "it holds more than the pointer line")

    agents = read(repo / "AGENTS.md")
    if agents is not None:
        commands = agents_commands(agents)
        words = {"fast": "fast test command", "gate": "full gate command"}
        for kind, command in commands.items():
            label = f"AGENTS.md names a {words[kind]}"
            if not command:
                result(False, label, f"no table row whose first cell says '{kind}' with a `command` in its last cell")
            elif HOLE.search(command):
                result(False, label, f"{command} is still a hole to fill")
            else:
                result(True, label)
                runs = [text for text in workflows(repo) if squeeze(command) in text]
                result(bool(runs), f"CI runs the {words[kind]} {command}",
                       "" if runs else "no workflow in .github/workflows/ runs it")
        lines = len(agents.splitlines())
        if lines > AGENTS_MAX_LINES:
            warning(f"AGENTS.md is {lines} lines, over {AGENTS_MAX_LINES}; move longer guidance to docs/ and link it")

    skills = repo / "skills"
    if skills.is_dir():
        for folder in sorted(p for p in skills.iterdir() if p.is_dir()):
            problem = skill_problem(folder)
            result(not problem, f"skills/{folder.name}/SKILL.md has name {folder.name} and a description", problem)

    contributing = read(repo / "CONTRIBUTING.md")
    if contributing is not None:
        ok = bool(AI_SECTION.search(contributing))
        result(ok, "CONTRIBUTING.md has the AI-assisted contributions section",
               "" if ok else "no '## AI-assisted contributions' heading")

    if not ((repo / "ARCHITECTURE.md").is_file() or (repo / "docs" / "ARCHITECTURE.md").is_file()):
        warning("ARCHITECTURE.md is missing (neither at the root nor in docs/)")


# --- 2. The leak check (task 4) ----------------------------------------------
# What must never reach a public repo/ (or repos/<name>/).

USAGE = "Usage: profile_check.py DIR range|push REMOTE|staged|tree   (push reads refs on stdin)"
BACKBONE_ENTRIES = (".ai-backbone", "brain", "lanes", ".agents", ".junie",
                    ".claude", "graphify-out", ".cache-wt")
MACHINE_PATH = re.compile(
    r"(?<![\w.])/(?:Users|home)/[A-Za-z0-9._-]+/"
    r"|~/Desktop"
    r"|(?<![\w.])/private/tmp(?![\w.-])"
    r"|(?<![\w.])/Volumes/"
    r"|\.cache-wt/"
)
NO_RECIPE_CHECK = ("CHANGELOG.md",)
KINDS = ("backbone-entry", "backbone-recipe", "machine-path", "private-name")
PUBLIC_ONLY = ("backbone-entry", "backbone-recipe", "machine-path")
REMOTE_URL = re.compile(r"^(?:(?:https?|ssh|git)://(?:[^@/]+@)?([^:/]+)(?::\d+)?/|(?:[^@/:]+@)?([^:/]+):)(.+)$")

RECIPE_LINE = re.compile(r"^([A-Za-z_][A-Za-z0-9_-]*)(?:\s+[^:]*)?:(?!=)")
JUST_CMD = re.compile(r"^just\s+(?:--?\S+\s+)*([A-Za-z0-9][A-Za-z0-9_-]*)(?![\w-])")
SEGMENTS = re.compile(r"&&|\|\||;|\||\$\(|\(")
LEAD = re.compile(r"^(?:\$\s*)?(?:-\s+)?(?:run:\s*)?[\"']?")
BACKTICKS = re.compile(r"\x60([^\x60]+)\x60")
DIFF = ["-c", "core.quotePath=false"]
DIFF_ARGS = ["-p", "-U0", "--no-color", "--no-ext-diff", "--no-renames"]


class LeakError(Exception):
    pass


class VisibilityError(Exception):
    """The registered visibility and the real remote disagree."""


def git(repo, *args, stdin=None):
    result = subprocess.run(
        ["git", "-C", str(repo), *DIFF, *args], input=stdin,
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=300,
    )
    if result.returncode:
        raise LeakError(f"git {args[0]} failed: {result.stderr.decode('utf-8', 'replace').strip()}")
    return result.stdout


def text_of(data):
    if data is None or b"\0" in data or len(data) > 5_000_000:
        return ""
    return data.decode("utf-8", errors="replace")


def recipe_names(text):
    found = set()
    for line in text.splitlines():
        match = RECIPE_LINE.match(line)
        if match:
            found.add(match.group(1))
    return found


def backbone_recipes(root):
    """Every public recipe of the shell's core.just."""
    core = root / ".ai-backbone" / "core.just"
    try:
        text = core.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return set()
    return {name for name in recipe_names(text) if not name.startswith("_") and name != "default"}


def is_justfile(path):
    name = path.rsplit("/", 1)[-1]
    return name in ("Justfile", "justfile", ".justfile") or name.endswith(".just")


def fold(text):
    return text.replace("İ", "i").replace("ı", "i").lower()


def name_patterns(files):
    """The private names, matched as the publish scan matches them: case and
    the characters between letters do not matter (Zephyr-Quill, zephyr_quill)."""
    patterns = []
    for path in files:
        try:
            lines = path.read_text(encoding="utf-8").splitlines()
        except (OSError, UnicodeDecodeError):
            continue
        for line in lines:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            chars = [c for c in fold(line) if c.isalnum()]
            if chars:
                body = r"[\W_]*".join(re.escape(c) for c in chars)
                patterns.append(re.compile(r"(?<![^\W_])" + body + r"(?![^\W_])"))
    return patterns


def commands(line):
    """The recipe names a line runs with just."""
    found = []
    for span in BACKTICKS.findall(line) + [line]:
        for segment in SEGMENTS.split(span):
            match = JUST_CMD.match(LEAD.sub("", segment.strip(), count=1))
            if match:
                found.append(match.group(1))
    return found


def read_config(root):
    try:
        with (root / ".ai-backbone" / "project.toml").open("rb") as handle:
            return tomllib.load(handle)
    except FileNotFoundError:
        return {}
    except (OSError, tomllib.TOMLDecodeError) as exc:
        raise LeakError(f"could not read .ai-backbone/project.toml: {exc}") from exc


def project_name(repo):
    """The name under repos/, also from a worktree of it (.wt/<name>--<job>)."""
    try:
        common = Path(git(repo, "rev-parse", "--path-format=absolute", "--git-common-dir").decode().strip())
    except LeakError:
        return repo.name
    return common.parent.name if common.name == ".git" else repo.name


def registered(root, repo):
    """This repository's table in a group's project.toml, {} when it has none."""
    config = read_config(root)
    table = config.get("repos", {}).get(project_name(repo)) if config.get("layout") == "group" else None
    return table if isinstance(table, dict) else {}


def push_urls(repo, remote):
    try:
        return git(repo, "remote", "get-url", "--push", "--all", remote).decode().split("\n")[:-1]
    except LeakError:
        return [remote] if "/" in remote else []  # git push <url>, no remote's name


def url_visibility(url):
    """public, private, or "" when nobody can say."""
    if url.startswith(("/", "./", "../", "file://")):
        return "private"
    match = REMOTE_URL.match(url)
    if not match or os.environ.get("AI_BACKBONE_OFFLINE") or not shutil.which("gh"):
        return ""
    host, path = match.group(1) or match.group(2), match.group(3).strip("/").removesuffix(".git")
    try:
        if "." not in host:  # an alias of ~/.ssh/config, which ssh itself resolves
            out = subprocess.run(["ssh", "-G", "--", host], stdin=subprocess.DEVNULL, capture_output=True,
                                 text=True, timeout=10).stdout
            host = next((line.split()[1] for line in out.splitlines() if line.startswith("hostname ")), host)
        host = "github.com" if host == "ssh.github.com" else host
        answer = subprocess.run(
            ["gh", "repo", "view", f"{host}/{path}", "--json", "isPrivate", "-q", ".isPrivate"],
            stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=30,
            env={**os.environ, "GH_PAGER": "cat", "GH_PROMPT_DISABLED": "1"},
        ).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""
    return {"true": "private", "false": "public"}.get(answer, "")


def declared_visibility(root, repo):
    """The visibility written for this repository: its table in a group's
    project.toml, or for the shell's own repository the top-level key."""
    if repo == root:
        return read_config(root).get("visibility", "")
    return registered(root, repo).get("visibility", "")


def stays_private(root, repo, mode, remote):
    """Whether the kinds only a public repository must not hold are let through."""
    declared = declared_visibility(root, repo)
    if repo == root and declared != "public" and mode in ("range", "push"):
        pass  # the shell's own repository: the forge may say private without a word written
    elif declared != "private" or mode == "tree":
        return False
    if mode == "staged":  # nothing leaves yet; the push asks the remote
        return True
    found = {url_visibility(url) for url in push_urls(repo, remote)}
    if "public" in found and declared == "private":
        what = "the group shell" if repo == root else f"repos/{project_name(repo)}"
        raise VisibilityError(
            f"{what} is registered as private, but its remote is public. "
            'Make the remote private, or write visibility = "public" in .ai-backbone/project.toml.')
    return found == {"private"}


def exempt(root, repo):
    """Why this repository is not checked, or "" when it is."""
    config = read_config(root)
    layout = config.get("layout")
    if layout == "forks":
        return 'layout = "forks": its files are upstream\'s'
    if layout not in ("group", "shell"):
        return "not a shell's public repository"
    if config.get("public_check") is False:
        return "public_check = false"
    if layout == "group":
        table = registered(root, repo)
        if table.get("kind") in ("fork", "backbone"):
            return f"a {table['kind']}"
        if all((repo / name).is_file() for name in (".ai-backbone/core.just", ".ai-backbone/self-test.sh")):
            return "the backbone"
        if table.get("public_check") is False:
            return "public_check = false"
    return ""


class Scanner:
    def __init__(self, root, repo):
        self.root = Path(root)
        self.repo = Path(repo)
        files = [self.root / "brain" / "private-names.txt"]
        if read_config(self.root).get("layout") == "group":
            files.append(self.root / "brain" / project_name(self.repo) / "private-names.txt")
        self.names = name_patterns(files)
        self.core = backbone_recipes(self.root)
        self.recipes = set(self.core)
        self.hits = []

    def own(self, files):
        """The repository's own Justfiles define what is theirs to run."""
        for path, data in files:
            if is_justfile(path):
                self.recipes -= recipe_names(text_of(data))

    def named(self, text):
        folded = fold(text)
        return any(pattern.search(folded) for pattern in self.names)

    def hit(self, kind, place):
        if (kind, place) not in self.hits:
            self.hits.append((kind, place))

    def place(self, path, where=""):
        shown = "a file whose name is private" if self.named(path) else path
        return f"{shown} ({where})" if where else shown

    def path(self, path, where=""):
        if path.split("/", 1)[0] in BACKBONE_ENTRIES:
            self.hit("backbone-entry", self.place(path, where))
        if MACHINE_PATH.search(path):
            self.hit("machine-path", self.place(path, where))
        if self.named(path):
            self.hit("private-name", self.place(path, where))

    def line(self, path, line, where=""):
        if MACHINE_PATH.search(line):
            self.hit("machine-path", self.place(path, where))
        if path.rsplit("/", 1)[-1] not in NO_RECIPE_CHECK and "just" in line:
            if any(name in self.recipes for name in commands(line)):
                self.hit("backbone-recipe", self.place(path, where))
        if self.names and self.named(line):
            self.hit("private-name", self.place(path, where))

    def files(self, files):
        files = list(files)
        self.own(files)
        for path, data in files:
            self.path(path)
            for line in text_of(data).splitlines():
                self.line(path, line)

    def diff(self, raw, where=""):
        """Added file names and lines of a git diff or log -p stream."""
        commit, path, header = "", "", False
        for line in raw.decode("utf-8", errors="replace").splitlines():
            if line.startswith("\x01C "):
                commit = line[3:].strip()
                continue
            if line.startswith("diff --git "):
                header, path = True, ""
                continue
            at = f"commit {commit}" if commit else where
            if header:
                if line.startswith("+++ "):
                    name = line[4:]
                    if name.startswith('"') and name.endswith('"'):
                        name = name[1:-1]
                    if name != "/dev/null":
                        path = name[2:] if name.startswith("b/") else name
                        self.path(path, at)
                elif line.startswith("@@"):
                    header = False
                continue
            if path and line.startswith("+"):
                self.line(path, line[1:], at)


def blobs(repo, entries):
    """(path, bytes) for (path, sha) pairs, read through one cat-file."""
    entries = list(entries)
    if not entries:
        return []
    out = git(repo, "cat-file", "--batch", stdin="".join(f"{sha}\n" for _, sha in entries).encode())
    result, at = [], 0
    for path, _ in entries:
        end = out.index(b"\n", at)
        header = out[at:end].split()
        at = end + 1
        if len(header) < 3 or header[1] == b"missing":
            result.append((path, None))
            continue
        size = int(header[2])
        result.append((path, out[at:at + size]))
        at += size + 1
    return result


def tree_files(repo, rev):
    entries = []
    for item in git(repo, "ls-tree", "-r", "-z", "--full-tree", rev).split(b"\0"):
        if not item:
            continue
        meta, path = item.split(b"\t", 1)
        mode, kind, sha = meta.split()
        if kind == b"blob" and mode != b"120000":
            entries.append((path.decode("utf-8", "replace"), sha.decode()))
    return blobs(repo, entries)


def index_files(repo):
    entries = []
    for item in git(repo, "ls-files", "-s", "-z").split(b"\0"):
        if not item:
            continue
        meta, path = item.split(b"\t", 1)
        mode, sha, _ = meta.split()
        if mode not in (b"160000", b"120000"):
            entries.append((path.decode("utf-8", "replace"), sha.decode()))
    return blobs(repo, entries)


def worktree_files(repo):
    """The tracked files as the working tree has them (repo-check)."""
    result = []
    for item in git(repo, "ls-files", "-z").split(b"\0"):
        if not item:
            continue
        path = item.decode("utf-8", "replace")
        try:
            target = repo / path
            data = target.read_bytes() if target.is_file() and not target.is_symlink() else None
        except OSError:
            data = None
        result.append((path, data))
    return result


def not_public(repo, remote):
    """--not and the refs whose commits are public already."""
    refs = ["--not", f"--remotes={remote}"]
    try:
        git(repo, "remote", "get-url", "upstream")
        refs.append("--remotes=upstream")
    except LeakError:
        pass
    return refs


def outgoing(repo, tip, remote):
    return git(repo, "log", "--reverse", *DIFF_ARGS, "--format=%x01C %h", tip, *not_public(repo, remote))


def scan(root, repo, mode, arg="", refs=""):
    """The hits, as (kind, place) pairs; [] when the repository is exempt."""
    root, repo = Path(root).resolve(), Path(repo).resolve()
    if exempt(root, repo):
        return []
    private = stays_private(root, repo, mode, arg or "origin")
    scanner = Scanner(root, repo)
    if mode == "tree":
        scanner.files(worktree_files(repo))
    elif mode == "staged":
        scanner.own(index_files(repo))
        scanner.diff(git(repo, "diff", "--cached", *DIFF_ARGS), "staged")
    elif mode == "range":
        try:
            git(repo, "rev-parse", "--verify", "-q", "HEAD^{commit}")
        except LeakError:
            return []
        scanner.files(tree_files(repo, "HEAD"))
        scanner.diff(outgoing(repo, "HEAD", "origin"))
    elif mode == "push":
        for line in refs.splitlines():
            parts = line.split()
            if len(parts) != 4 or set(parts[1]) == {"0"}:
                continue
            try:
                commit = git(repo, "rev-parse", "--verify", "-q", parts[1] + "^{commit}").decode().strip()
            except LeakError:
                continue
            scanner.files(tree_files(repo, commit))
            scanner.diff(outgoing(repo, commit, arg or "origin"))
    else:
        raise LeakError(f"unknown mode {mode}: say range, push REMOTE, staged or tree")
    if private:
        return [hit for hit in scanner.hits if hit[0] not in PUBLIC_ONLY]
    if (mode in ("range", "push") and declared_visibility(root, repo) == "private"
            and any(kind in PUBLIC_ONLY for kind, _ in scanner.hits)):
        print("The remote could not be confirmed as private, "
              "so the full check for a public repository ran.", file=sys.stderr)
    return scanner.hits


def main(argv):
    if len(argv) not in (2, 3):
        print(USAGE, file=sys.stderr)
        return 2
    refs = sys.stdin.read() if argv[1] == "push" else ""
    try:
        hits = scan(Path.cwd(), Path(argv[0]), argv[1], argv[2] if len(argv) == 3 else "", refs)
    except VisibilityError as exc:
        print(f"Not sent: {exc} Nothing was pushed.", file=sys.stderr)
        return 3
    except (LeakError, OSError, subprocess.TimeoutExpired, ValueError) as exc:
        print(f"profile_check.py: {exc}", file=sys.stderr)
        return 2
    for kind, place in hits:
        print(f"{kind}\t{place}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
