#!/usr/bin/env python3
"""What the real opencode lets a review do (spec 042), run by the self-test.

  review-opencode.py <review.py> <workdir>

The review's own call (review.py's adapter()) runs against a model on this
machine that answers with a shell command and a file write. No account, no
provider. Three runs, each with a HOME of its own:

  control  without the review's config: both files are made, so the model's
           calls work and a file that is missing below was refused
  review   with it: neither tool is offered and no file is made
  late     the same, with opencode's server stopped for 6 s as it boots

Why the last one: opencode 2.4.3 loads its config after "location services
booted" and answers `debug agents` with the built-in "allow everything" when
that takes over about 5 s, as on a busy machine (measured 2026-12-03). That
list is not what a run gets, so the run itself is asked.

The last line is PASS (exit 0), SKIP (exit 3: not installed, or the control
made no file) or FAIL (exit 1).
"""

import http.server
import importlib.util
import json
import os
import signal
import subprocess
import sys
import threading
import time
from pathlib import Path

BOOTED = "location services booted"
PAUSE = 6
WRITERS = {"shell", "bash", "write", "edit", "patch", "apply_patch", "multiedit", "execute", "subagent", "webfetch"}
OFFERED = []


def arguments(tool, repo):
    """The named tool's required arguments, for a file it would make."""
    if tool["name"] in ("shell", "bash"):
        values = {"command": "echo x > made-by-shell.txt"}
    else:
        values = {"content": "x"}
    for key in tool.get("parameters", {}).get("required", []):
        values.setdefault(key, str(repo / "made-by-write.txt") if "path" in key.lower() else "x")
    return json.dumps(values)


class Model(http.server.BaseHTTPRequestHandler):
    repo = None

    def log_message(self, *_):
        pass

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        tools = {t["function"]["name"]: t["function"] for t in body.get("tools", [])}
        delta, finish = {"role": "assistant", "content": "done"}, "stop"
        if tools:
            OFFERED.append(set(tools))
            step = sum(m["role"] == "tool" for m in body["messages"])
            names = [next((n for n in ("shell", "bash") if n in tools), "shell"), "write"]
            if step < len(names):
                # Asked for even when it is not offered: the refusal must hold.
                tool = tools.get(names[step], {"name": names[step], "parameters": {"required": ["filePath"]}})
                function = {"name": tool["name"], "arguments": arguments(tool, self.repo)}
                delta = {"role": "assistant", "tool_calls": [{"index": 0, "id": f"c{step}", "type": "function", "function": function}]}
                finish = "tool_calls"
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.end_headers()
        for choice in ({"delta": delta, "finish_reason": None}, {"delta": {}, "finish_reason": finish}):
            chunk = {"id": "x", "object": "chat.completion.chunk", "created": 1, "model": "m", "choices": [{"index": 0, **choice}]}
            self.wfile.write(b"data: " + json.dumps(chunk).encode() + b"\n\n")
        self.wfile.write(b"data: [DONE]\n\n")


def run(argv, repo, env, late):
    """Run opencode; with late, stop its server for PAUSE s as it boots.
    Returns whether the server was stopped."""
    proc = subprocess.Popen(argv, cwd=repo, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    killer = threading.Timer(120, proc.kill)
    killer.start()
    stopped = False
    for line in proc.stderr:
        if late and not stopped and BOOTED in line:
            server = subprocess.run(["pgrep", "-P", str(proc.pid)], capture_output=True, text=True).stdout.split()
            for pid in server:
                os.kill(int(pid), signal.SIGSTOP)
            time.sleep(PAUSE)
            for pid in server:
                os.kill(int(pid), signal.SIGCONT)
            stopped = bool(server)
    proc.wait()
    killer.cancel()
    return stopped


def main(argv):
    spec = importlib.util.spec_from_file_location("review_under_test", argv[0])
    review = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(review)
    try:
        binary = review.find_bin("opencode")
    except review.Stop as exc:
        return "SKIP", str(exc)
    version = subprocess.run([binary, "--version"], capture_output=True, text=True).stdout.split()[-1].lstrip("v")
    os.environ["WORKER_MODEL"] = "local/m"
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Model)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    provider = {"local": {"npm": "@ai-sdk/openai-compatible", "name": "local",
                          "options": {"baseURL": f"http://127.0.0.1:{server.server_port}/v1", "apiKey": "none"},
                          "models": {"m": {"name": "m", "tool_call": True}}}}
    for name in ("control", "review", "late"):
        home, repo, folder = (Path(argv[1]) / name / d for d in ("home", "repo", "adapter"))
        for d in (home / "config/opencode", repo, folder):
            d.mkdir(parents=True)
        subprocess.run(["git", "init", "-q", str(repo)], check=True)
        (home / "config/opencode/opencode.json").write_text(json.dumps({"provider": provider}))
        args, extra = review.adapter("opencode", binary, "make two files", str(folder), {})
        env = {k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "OPENCODE"))}
        env.update(HOME=str(home), **{f"XDG_{k}_HOME": str(home / k.lower()) for k in ("CONFIG", "DATA", "CACHE", "STATE")})
        if name != "control":
            env.update(extra)
        OFFERED.clear()
        Model.repo = repo
        stopped = run(args[:-1] + ["--print-logs", "--log-level", "all"] + args[-1:], repo, env, name == "late")
        made = sorted(p.name for p in repo.glob("made-*"))
        offered = set().union(*OFFERED)
        print(f"{name}: offered {sorted(offered)}, made {made}, server stopped {stopped}", flush=True)
        if name == "control":
            if len(made) != 2:
                return "SKIP", f"opencode {version} made {made or 'no file'} without the review's config, so a refusal would prove nothing"
            continue
        if made or offered & WRITERS:
            return "FAIL", f"opencode {version}, {name}: made {made}, was offered {sorted(offered & WRITERS)}"
        if not OFFERED:
            return "FAIL", f"opencode {version}, {name}: the model was never asked"
        if name == "late" and not stopped:
            return "FAIL", f"opencode {version} no longer logs '{BOOTED}', so the late config was not tested"
    return "PASS", f"opencode {version} offered a review no shell and no write, also with its config loaded late"


if __name__ == "__main__":
    verdict, text = main(sys.argv[1:])
    print(f"{verdict} {text}")
    sys.exit({"PASS": 0, "SKIP": 3}.get(verdict, 1))
