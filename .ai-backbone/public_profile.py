#!/usr/bin/env python3
"""Write the public repo profile (spec 052) into repo/ or repos/<name>/.

Every file under .ai-backbone/templates/public/ is one profile file: the
template's path without its .tmpl ending is where it goes. A file that is
there already, even an empty one, is never written over. {{project}} is the
project's name; {{fast}} and {{gate}} come from the stack layer, which names
them with a `_public-fast` and a `_public-gate` recipe that each print one
command in the stack's own tool. With none, the hole stays and the output says
so. It prints two lists: the files written, and what is left for the agent
(or, where a marker says so, the maintainer) to fill.
"""

from pathlib import Path
import os
import re
import subprocess
import sys
import tomllib

sys.path.insert(0, str(Path(__file__).resolve().parent))
import groups  # noqa: E402  (resolve and the project tables, nothing else)


TEMPLATES = Path(".ai-backbone") / "templates" / "public"
SUFFIX = ".tmpl"
FILL = re.compile(r"<!--\s*fill:\s*(.*?)\s*-->")
STACK_HOLES = {
    "fast": "_public-fast",
    "gate": "_public-gate",
}
WORDS = {"fast": "fast test", "gate": "full gate"}


class ProfileError(Exception):
    pass


def layout_of(root):
    path = root / ".ai-backbone" / "project.toml"
    if not path.is_file():
        return "single"
    try:
        with path.open("rb") as handle:
            config = tomllib.load(handle)
    except (OSError, tomllib.TOMLDecodeError) as exc:
        raise ProfileError(f"could not read .ai-backbone/project.toml: {exc}") from exc
    return config.get("layout", "single")


def shell_project_name(root):
    agents = root / "AGENTS.md"
    if agents.is_file():
        for line in agents.read_text(encoding="utf-8", errors="replace").splitlines():
            match = re.fullmatch(r"\|\s*project\s*\|\s*([^|]*?)\s*\|", line.strip())
            if match and match.group(1):
                return match.group(1)
    return root.name


def target(root, name):
    """The public repository and its project name, or a refusal."""
    layout = layout_of(root)
    if layout == "forks":
        raise ProfileError("this is a forks shell; a fork follows its upstream's files (spec 047), so it gets no profile. Nothing written.")
    if layout == "shell":
        if name:
            raise ProfileError("a shell has one public repository, repo/; say just public-profile with no name. Nothing written.")
        repo = root / "repo"
        if not (repo / ".git").exists():
            raise ProfileError("repo/ is not a repository here. Nothing written.")
        return repo, shell_project_name(root), root
    if layout == "group":
        try:
            name = groups.resolve(root, name)
            kind = groups.kind_of(root, name)
        except groups.GroupError as exc:
            raise ProfileError(f"{exc}. Nothing written.") from exc
        if kind == "fork":
            raise ProfileError(f"repos/{name} is a fork; it follows its upstream's files (spec 047). Nothing written.")
        if kind == "backbone":
            raise ProfileError(f"repos/{name} is the backbone itself; it is never given a public profile. Nothing written.")
        repo = root / "repos" / name
        return repo, name, repo
    raise ProfileError('a public profile goes into repo/ (layout = "shell") or repos/<name>/ (layout = "group"); this project is neither. Nothing written.')


def stack_command(justdir, recipe):
    """The one line a stack recipe prints, or "" when it names none."""
    for justfile in ("Justfile", "stack.just"):
        path = justdir / justfile
        if not path.is_file():
            continue
        try:
            result = subprocess.run(
                ["just", "--justfile", str(path), "--working-directory", str(justdir), recipe],
                stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                text=True, encoding="utf-8", errors="replace", timeout=60,
            )
        except (OSError, subprocess.TimeoutExpired):
            return ""
        if result.returncode == 0:
            lines = [line.strip() for line in result.stdout.splitlines() if line.strip()]
            return lines[0] if len(lines) == 1 else ""
    return ""


def holes(project, justdir):
    filled = {"project": project}
    notes = []
    for hole, recipe in STACK_HOLES.items():
        command = stack_command(justdir, recipe)
        if command.split(" ", 1)[0] == "just":
            notes.append(f"{{{{{hole}}}}}: the stack layer's {recipe} names a just command; a public repository needs the stack's own tool, so the hole stays.")
            command = ""
        if command:
            filled[hole] = command
        else:
            notes.append(f"{{{{{hole}}}}}: the stack layer names no {WORDS[hole]} command (a {recipe} recipe in stack.just that prints it), so the hole stays; write the command in by hand.")
    return filled, notes


def templates(root):
    base = root / TEMPLATES
    if not base.is_dir():
        raise ProfileError(f"{TEMPLATES.as_posix()} is missing; just template-update brings it. Nothing written.")
    found = []
    for path in sorted(base.rglob("*" + SUFFIX)):
        if path.is_file():
            found.append((path, path.relative_to(base).as_posix()[: -len(SUFFIX)]))
    return found


def fill(text, values):
    for hole, value in values.items():
        text = text.replace("{{" + hole + "}}", value)
    return text


def inside(repo, path):
    try:
        path.parent.resolve().relative_to(repo.resolve())
    except ValueError:
        return False
    return True


def write_profile(root, name=""):
    root = Path(root).resolve()
    repo, project, justdir = target(root, name)
    found = templates(root)
    values, notes = holes(project, justdir)
    written, kept, left = [], [], []
    for source, relative in found:
        destination = repo / relative
        if os.path.lexists(destination):
            kept.append(relative)
        else:
            destination.parent.mkdir(parents=True, exist_ok=True)
            if not inside(repo, destination):
                raise ProfileError(f"{relative} would land outside the repository. Nothing more written.")
            with destination.open("x", encoding="utf-8", newline="\n") as handle:
                handle.write(fill(source.read_text(encoding="utf-8"), values))
            written.append(relative)
        if destination.is_file() and not destination.is_symlink():
            text = destination.read_text(encoding="utf-8", errors="replace")
            for marker in FILL.findall(text):
                left.append(f"{relative}: {marker}")
            for hole in ("project", *STACK_HOLES):
                if "{{" + hole + "}}" in text:
                    left.append(f"{relative}: {{{{{hole}}}}}")
    shown = repo.relative_to(root).as_posix() + "/"
    print(f"Public profile of {project} in {shown} (spec 052)")
    print(f"Written ({len(written)}):" if written else "Written: none.")
    for relative in written:
        print(f"  {relative}")
    if kept:
        print(f"Already there, not touched: {len(kept)}.")
    print(f"Left for the agent to fill ({len(left)}):" if left else "Left to fill: nothing.")
    for item in left:
        print(f"  {item}")
    if any(item.endswith(("{{fast}}", "{{gate}}")) for item in left):
        for note in notes:
            print(f"  {note}")
    if written:
        print(f"Not saved yet: fill what is left, then commit in {shown}.")
    return 0


def main(argv):
    if len(argv) > 1:
        raise ProfileError("say just public-profile, or just public-profile <name> in a group")
    return write_profile(Path.cwd(), argv[0] if argv else "")


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except ProfileError as exc:
        print(f"refuses: {exc}", file=sys.stderr)
        sys.exit(1)
