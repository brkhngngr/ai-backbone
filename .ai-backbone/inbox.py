#!/usr/bin/env python3
"""Every GitHub thread whose next word is ours, in every repository (spec 054).

It only reads: nothing is marked read on GitHub and nothing is posted.
"""

from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time
from urllib.parse import quote

sys.dont_write_bytecode = True  # no __pycache__ in a project's .ai-backbone/
import forks  # noqa: E402

PAGES = 4  # of 50: the newest 200 notifications
SESSION_SECONDS = 10
RED = ("failure", "timed_out", "startup_failure")
ASKED = ("mention", "team_mention", "review_requested", "assign")
CI_TITLE = re.compile(r"^(.+?) workflow run(?:, Attempt #\d+)? failed for (.+) branch$")


class InboxError(Exception):
    pass


class NoForge(InboxError):
    """Offline, no gh, or gh not signed in: session-start has nothing to add."""


class Gone(InboxError):
    """A deleted repository, thread or branch."""


class Forge:
    def __init__(self, seconds=None):
        try:
            self.command = forks.forge_command()
        except forks.ForkError as exc:
            raise NoForge(str(exc)) from exc
        if len(self.command) == 1:
            self.command = self.command + ["api"]
        self.end = None if seconds is None else time.monotonic() + seconds
        self.repos = {}

    def get(self, endpoint):
        left = 30 if self.end is None else min(30, self.end - time.monotonic())
        if left <= 0:
            raise InboxError("out of time")
        try:
            result = subprocess.run(
                self.command + [endpoint], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                stderr=subprocess.PIPE, text=True, encoding="utf-8", errors="replace",
                timeout=left, env=dict(os.environ, GH_PAGER="cat"),
            )
        except FileNotFoundError as exc:
            raise NoForge("gh is not installed") from exc
        except (OSError, subprocess.TimeoutExpired) as exc:
            raise InboxError("GitHub did not answer in time") from exc
        if result.returncode:
            said = result.stderr.strip()
            if "gh auth login" in said:
                raise NoForge("gh is not signed in")
            if re.search(r"HTTP (404|410|451)", said):
                raise Gone(said.splitlines()[-1])
            raise InboxError(said.splitlines()[-1] if said else "GitHub refused the request")
        try:
            return json.loads(result.stdout)
        except ValueError as exc:
            raise InboxError("GitHub returned invalid JSON") from exc

    def pages(self, endpoint, size, most=None):
        items, page = [], 1
        while True:
            part = self.get(f"{endpoint}{'&' if '?' in endpoint else '?'}per_page={size}&page={page}")
            items += part
            if len(part) < size or page == most:
                return items
            page += 1

    def repo(self, name):
        if name not in self.repos:
            self.repos[name] = self.get(f"repos/{name}")
        return self.repos[name]


def notifications(forge):
    try:
        return forge.pages("notifications?all=true", 50, PAGES)
    except NoForge:
        raise
    except InboxError as exc:
        said = str(exc)
        if "rate limit" not in said and (isinstance(exc, Gone) or re.search(r"HTTP 40[13]", said)):
            raise InboxError(
                "this token cannot read notifications (it needs a classic token with the repo scope)"
            ) from exc
        raise


def login_of(user):
    return (user or {}).get("login") or "ghost"


def read_thread(forge, me, item, number):
    """The thread's last word, or None when it is ours."""
    name = item["repository"]["full_name"]
    issue = forge.get(f"repos/{name}/issues/{number}")
    opener = login_of(issue.get("user"))
    words = [(issue["created_at"], opener)]
    if issue.get("comments"):
        last = (issue["comments"] + 99) // 100
        for comment in forge.get(f"repos/{name}/issues/{number}/comments?per_page=100&page={last}"):
            words.append((comment["created_at"], login_of(comment.get("user"))))
    if issue.get("pull_request"):
        for review in forge.pages(f"repos/{name}/pulls/{number}/reviews", 100):
            if review.get("submitted_at"):  # none yet: our own unsent draft
                words.append((review["submitted_at"], login_of(review.get("user"))))
        for comment in forge.get(f"repos/{name}/pulls/{number}/comments?sort=created&direction=desc&per_page=1"):
            words.append((comment["created_at"], login_of(comment.get("user"))))
    at, who = max(words, key=lambda word: word[0])
    if who == me:
        return None
    # A word said before or with the closing needs no answer; one after it does.
    closed = issue.get("state") == "closed" and at <= (issue.get("closed_at") or "")
    ours = opener == me or item["reason"] in ASKED
    if not ours and not closed:
        ours = bool((forge.repo(name).get("permissions") or {}).get("admin"))
    return {
        "where": f"{name}#{number}", "who": who, "at": at, "title": issue.get("title", ""),
        "reason": item["reason"] + (", closed" if closed else ""), "waits": ours and not closed,
    }


def read_ci(forge, me, item, workflow, branch):
    """The workflow's newest run on our branch, or None when it is no longer red."""
    name = item["repository"]["full_name"]
    runs = forge.get(f"repos/{name}/actions/runs?branch={quote(branch, safe='')}&status=completed&per_page=50")
    run = next((r for r in runs["workflow_runs"] if r["name"] == workflow
                and me in (login_of(r.get("actor")), login_of(r.get("triggering_actor")))), None)
    if run is None or run["conclusion"] not in RED:
        return None
    home = (run.get("head_repository") or {}).get("full_name")
    if not home:
        return None
    forge.get(f"repos/{home}/branches/{quote(branch)}")  # Gone when the branch was deleted
    default = forge.repo(name)["default_branch"]
    note = ""
    if (home, branch) != (name, default):
        runs = forge.get(f"repos/{name}/actions/workflows/{run['workflow_id']}/runs"
                         f"?branch={quote(default, safe='')}&status=completed&per_page=20")
        # A fork's pull request from a branch of the same name is listed here too.
        base = next((r for r in runs["workflow_runs"]
                     if (r.get("head_repository") or {}).get("full_name") == name
                     and not r["event"].startswith("pull_request")), None)
        if base and base["conclusion"] in RED:
            note = " (also red on the default branch)"
    return {
        "where": f"{name}@{branch}", "who": "ci", "at": run["updated_at"],
        "title": f"{workflow}: {run['html_url']}{note}", "reason": "ci failed", "waits": True,
    }


def jobs_from(items):
    """One job per thread or per workflow and branch, the newest notification first."""
    jobs = {}
    for item in items:
        name, subject = item["repository"]["full_name"], item["subject"]
        title = subject.get("title") or ""
        if subject["type"] in ("Issue", "PullRequest"):
            number = (subject.get("url") or "").rsplit("/", 1)[-1]
            if number.isdigit():
                jobs.setdefault(f"{name}#{number}", (item, read_thread, (number,)))
        elif subject["type"] == "CheckSuite":
            match = CI_TITLE.match(title)
            if match:
                jobs.setdefault(f"{name}@{match.group(2)} {match.group(1)}", (item, read_ci, match.groups()))
            elif "fail" in title.lower():
                # GitHub's wording is not ours to count on: said without the run.
                jobs.setdefault(f"{name} {title}", (item, unread_ci, ()))
    return jobs


def unread_ci(forge, me, item):
    name = item["repository"]["full_name"]
    return {
        "where": name, "who": "ci", "at": item["updated_at"], "reason": "ci failed", "waits": True,
        "title": f"{item['subject']['title']}: https://github.com/{name}/actions",
    }


def state_file(me, kind):
    base = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    return base / "ai-backbone" / "inbox" / f"{me}-{kind}.json"


def load(path):
    try:
        return forks.read_json(path)
    except forks.ForkError:
        return {}


def store(path, value):
    try:
        forks.write_json(path, value)
    except OSError as exc:
        print(f"inbox: {path} could not be written: {exc}", file=sys.stderr)


def read_inbox(seconds=None):
    """(login, the listed threads by key, every key notified about, how many could not be read)"""
    forge = Forge(seconds)
    items = notifications(forge)
    me = forge.get("user")["login"]
    jobs = jobs_from(items)
    path = state_file(me, "threads")
    settled = load(path)

    def look(key):
        item, read, args = jobs[key]
        old = settled.get(key)
        # Only another's word moves a settled thread, and that word notifies us.
        if old and old["updated_at"] == item["updated_at"]:
            return old["entry"], True
        try:
            return read(forge, me, item, *args), True
        except Gone:
            return None, True
        except (InboxError, KeyError, TypeError):
            return None, False

    with ThreadPoolExecutor(8) as pool:
        answers = dict(zip(jobs, pool.map(look, jobs)))
    store(path, {
        key: {"updated_at": jobs[key][0]["updated_at"], "entry": entry}
        for key, (entry, known) in answers.items() if known and not (entry and entry["waits"])
    })
    # News the person has read on GitHub is no longer news.
    listed = {key: entry for key, (entry, _) in answers.items()
              if entry and (entry["waits"] or jobs[key][0].get("unread"))}
    return me, listed, set(jobs), sum(not known for _, known in answers.values())


def clean(text):
    """One line, no control characters: strangers write the titles."""
    return " ".join("".join(c if c.isprintable() else " " for c in str(text)).split())


def show(entries):
    for entry in sorted(sorted(entries, key=lambda e: e["at"], reverse=True), key=lambda e: not e["waits"]):
        at = entry["at"][:16].replace("T", " ") + "Z"
        print(" | ".join(["waits" if entry["waits"] else "news "] + [
            clean(part) for part in (entry["where"], entry["who"], at, entry["reason"], entry["title"])]))


def fork_cache():
    """What just fork-refresh last saw, when the notifications cannot be read."""
    for name in forks.fork_names():
        cache, state = load(forks.state_dir(name) / "cache.json"), load(forks.state_dir(name) / "state.json")
        where = forks.repository_slug(state.get("upstream") or name)
        for pull in cache.get("open_prs", []):
            print(f"fork  | {where}#{pull.get('number')} | {forks.cache_age(cache)} | {clean(pull.get('title', ''))}")


def inbox(new):
    try:
        me, listed, keys, missed = read_inbox()
    except InboxError as exc:
        # A watcher must not wake on this, so --new keeps it off stdout.
        if new:
            print(f"inbox: {exc}", file=sys.stderr)
        else:
            print(f"inbox: {exc}; the fork cache's open pull requests instead:")
            fork_cache()
        return
    if missed:
        print(f"inbox: {missed} thread(s) could not be read this time", file=sys.stderr)
    if not new:
        show(listed.values())
        if not any(entry["waits"] for entry in listed.values()):
            print("Nothing waits on us.")
        return
    path = state_file(me, "seen")
    seen = load(path)
    said = {key: f"{entry['at']} {entry['who']}" for key, entry in listed.items()}
    show(listed[key] for key in said if seen.get(key) != said[key])
    store(path, {**{key: value for key, value in seen.items() if key in keys}, **said})


def session():
    """One line for session-start, or none. It never fails the session."""
    try:
        _, listed, _, missed = read_inbox(SESSION_SECONDS)
    except NoForge:
        return
    except InboxError as exc:
        print(f"inbox: not read ({clean(exc)}) -> just inbox")
        return
    count = sum(entry["waits"] for entry in listed.values())
    rest = f"{missed} thread(s) not read yet -> just inbox"
    if count:
        print(f"inbox: {count} waiting on us" + (f" ({rest})" if missed else ""))
    elif missed:
        print(f"inbox: {rest}")


if __name__ == "__main__":
    if sys.argv[1:] == ["session"]:
        session()
    elif sys.argv[1:] in ([], ["--new"]):
        inbox(bool(sys.argv[1:]))
    else:
        print("just inbox, or just inbox --new", file=sys.stderr)
        sys.exit(2)
