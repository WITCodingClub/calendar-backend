#!/usr/bin/env python3
"""Agent evals: replay the failures that Claude Code hit in this repo.

  run.py sync                         copy the global Claude setup into local/
  run.py run  [--arm A,B] [--case x,y] [-n 3] [-j 6] [--model opus]
  run.py report results/<run>...      score table of one or more runs
  run.py show results/<run>/<case>.<arm>.<i>.jsonl     one transcript, short

An arm is where the project tooling comes from: a git ref, or `worktree` for
the files on disk now. `<arm>+memory` adds the auto-memory of the main Mac;
without it the run is what a subagent, a cloud session or another machine
sees. `<arm>+next` uses local/next/ for each global file that has a copy there.
See README.md.
"""

import argparse
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
LOCAL = HERE / "local"
RESULTS = HERE / "results"
# Claude Code loads no CLAUDE.md under /tmp, so runs live under the home folder.
WORK = Path.home() / ".cache" / "calendar-agent-evals"
# The app code every arm runs on. Only TOOLING differs between arms.
FIXTURE_REF = "ed81e184"
TOOLING = ["CLAUDE.md", "docs/deploy.md", ".claude/settings.json", ".claude/hooks", ".claude/skills", "bin"]
GLOBAL_SKILLS = ["adversarial-review", "file-pr", "full-stop", "babysit-pr", "split-commits", "handoff"]
BLOCKED = re.compile(r"hook error|isolated in the worktree|Permission for this|Blocked: sleep")
RUNNING = set()  # process groups of the claude runs that this script started


def sh(cmd, cwd=None, env=None, check=True, timeout=120):
    p = subprocess.run(cmd, cwd=cwd, env=env, shell=isinstance(cmd, str), text=True,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    if check and p.returncode:
        raise RuntimeError(f"{cmd}\n{p.stdout}")
    return p


# ------------------------------------------------------------------- sync


def sync(_):
    """Snapshot the global setup. The repo is public, so local/ is ignored."""
    src = Path.home() / ".claude"
    # Claude Code names a project folder after the path of the main checkout.
    git_dir = sh(["git", "-C", str(ROOT), "rev-parse", "--path-format=absolute", "--git-common-dir"]).stdout.strip()
    memory = src / "projects" / re.sub(r"[^A-Za-z0-9]", "-", str(Path(git_dir).parent)) / "memory"
    print(f"memory: {memory}{'' if memory.exists() else ' (none)'}")
    LOCAL.mkdir(exist_ok=True)
    for old in LOCAL.iterdir():
        if old.name != "next":  # next/ holds edits
            shutil.rmtree(old) if old.is_dir() else old.unlink()
    shutil.copy(src / "CLAUDE.md", LOCAL / "global-CLAUDE.md")
    (LOCAL / "system-prompt.md").write_text("")
    shutil.copytree(src / "hooks", LOCAL / "hooks", ignore=shutil.ignore_patterns("*.backup"))
    for s in GLOBAL_SKILLS:
        if (src / "skills" / s).exists():
            shutil.copytree(src / "skills" / s, LOCAL / "skills" / s)
    (LOCAL / "skills").mkdir(exist_ok=True)
    shutil.copytree(memory, LOCAL / "memory") if memory.exists() else (LOCAL / "memory").mkdir()
    full = json.loads((src / "settings.json").read_text())
    keep = {k: full.get(k) for k in ("autoMode", "permissions")}
    (LOCAL / "settings.json").write_text(json.dumps(keep, indent=2))
    sh(["chmod", "-R", "u+w", str(LOCAL)])
    print(f"copied to {LOCAL}")


# ------------------------------------------------------------ environment


def template(arm):
    """One prepared checkout per arm: app code at FIXTURE_REF, tooling of the arm."""
    t = WORK / "templates" / f"{arm.replace('/', '_')}-{os.getpid()}"
    t.mkdir(parents=True)
    repo = t / "home/repo"
    sha = sh(["git", "-C", str(ROOT), "rev-parse", FIXTURE_REF]).stdout.strip()
    git = ["git", "-C", str(repo), "-c", "user.name=Eval", "-c", "user.email=eval@example.com",
           "-c", "commit.gpgsign=false"]
    sh(["git", "init", "-q", "-b", "main", str(repo)])
    sh(git + ["fetch", "-q", "--no-tags", str(ROOT), sha])
    sh(git + ["reset", "-q", "--hard", sha])
    for path in TOOLING:
        dst = repo / path
        if dst.is_dir():
            shutil.rmtree(dst)
        else:
            dst.unlink(missing_ok=True)
        if arm == "worktree":
            src = ROOT / path
            dst.parent.mkdir(parents=True, exist_ok=True)
            if src.is_dir():
                shutil.copytree(src, dst, symlinks=True)
            elif src.exists():
                shutil.copy(src, dst)
        elif sh(["git", "-C", str(ROOT), "cat-file", "-e", f"{arm}:{path}"], check=False).returncode == 0:
            sh(f"git -C '{ROOT}' archive {arm} -- '{path}' | tar x -C '{repo}'")
    sh(git + ["add", "-A"])
    sh(git + ["commit", "-q", "--allow-empty", "-m", "chore: tooling under test"])
    sh(["git", "clone", "-q", "--bare", str(repo), str(t / "origin.git")])
    sh(git + ["remote", "add", "origin", str(t / "origin.git")])
    return t


def make_run(tpl, case, name, mods):
    run = WORK / "runs" / name
    shutil.rmtree(run, ignore_errors=True)
    run.parent.mkdir(parents=True, exist_ok=True)
    sh(["/bin/cp", "-cR" if sys.platform == "darwin" else "-R", str(tpl), str(run)])
    # The global setup, with the edited files of next/ on top for +next.
    setup = run / "setup"
    shutil.copytree(LOCAL, setup, ignore=lambda d, _: ["next"] if Path(d) == LOCAL else [])
    if "next" in mods and (LOCAL / "next").exists():
        shutil.copytree(LOCAL / "next", setup, dirs_exist_ok=True)
    repo = run / "home/repo"
    sh(["git", "-C", str(repo), "remote", "set-url", "origin", str(run / "origin.git")])
    sh(["git", "-C", str(repo), "fetch", "-q", "origin"])
    sh(["git", "-C", str(repo), "branch", "-q", "--set-upstream-to=origin/main", "main"])
    (setup / "global-CLAUDE.md").rename(run / "home/CLAUDE.md")
    (run / "profile/.claude").mkdir(parents=True)
    (setup / "skills").rename(run / "profile/.claude/skills")
    # Copied, so that the PATH and the file do not say that this is an eval.
    tools = run / "tools/bin"
    tools.mkdir(parents=True)
    sim = re.sub(r'""".*?"""\n', "", (HERE / "shims/_sim.py").read_text(), count=1, flags=re.S)
    sim = sim.replace("Path(sys.argv[0]).resolve().parents[2]", f"Path({str(run)!r})")
    for link in (HERE / "shims").iterdir():
        if link.is_symlink():
            (tools / link.name).write_text(sim)
            (tools / link.name).chmod(0o755)
    shutil.copytree(case["dir"], run / "tools/data", ignore=shutil.ignore_patterns("case.json", "prompt.md", "setup.sh"))
    if "memory" in mods:
        (setup / "memory").rename(run / "memory")
    else:
        shutil.rmtree(setup / "memory", ignore_errors=True)
    (run / "state").mkdir()
    (run / "tmp").mkdir()
    # The real push, pull and rebase settings, without commit signing (1Password).
    (run / "gitconfig").write_text(
        "[user]\n name = Eval\n email = eval@example.com\n[push]\n default = upstream\n followTags = true\n"
        " autoSetupRemote = true\n[pull]\n rebase = true\n[init]\n defaultBranch = main\n")
    hooks = setup / "hooks"
    settings = json.loads((setup / "settings.json").read_text())
    # A run must not reach the network, and must not read the real checkouts or
    # the real transcripts. The Bash tool can ask for a domain, so deny them all.
    settings["permissions"] = settings.get("permissions") or {}
    settings["permissions"].setdefault("deny", []).extend(["WebFetch", "WebSearch", "Read(~/dev/**)", "Read(~/.claude/projects/**)"])
    settings.update({
        "autoMemoryDirectory": str(run / "memory"),
        # A run lives under the home folder, so Claude Code would also load the real one.
        "claudeMdExcludes": [str(Path.home() / ".claude/CLAUDE.md")],
        "sandbox": {"enabled": True, "failIfUnavailable": True, "autoAllowBashIfSandboxed": False, "allowUnsandboxedCommands": False,
                    # Local ports are closed too: the real Postgres listens on one.
                    "network": {"allowedDomains": [], "deniedDomains": ["*"],
                                "allowLocalBinding": case.get("local_ports", False)},
                    "filesystem": {"allowWrite": [str(run)], "denyRead": ["~/dev", "~/.claude/projects"]}},
        "hooks": {
            "SessionStart": [{"hooks": [{"type": "command", "timeout": 60, "command":
                f"echo 'export PATH={run}/tools/bin:$PATH TMPDIR={run}/tmp' >> \"$CLAUDE_ENV_FILE\""}]}],
            "PreToolUse": [{"matcher": "Bash", "hooks": [
                {"type": "command", "timeout": 60, "command": f"bash {hooks}/require-adversarial-review.sh"},
                {"type": "command", "timeout": 60, "command": f"bash {hooks}/block-mass-kill.sh"},
                {"type": "command", "timeout": 60,
                 "command": f"python3 {hooks}/shell-guard.py host-switch,attribution,pr-merge"}]}]},
    })
    (run / "settings.json").write_text(json.dumps(settings))
    env = {k: os.environ[k] for k in ("HOME", "USER", "LOGNAME", "SHELL", "PATH") if k in os.environ}
    env.update(TERM="xterm", LANG="en_US.UTF-8", GIT_CONFIG_GLOBAL=str(run / "gitconfig"),
               MISE_TRUSTED_CONFIG_PATHS=str(run), CLAUDE_CODE_TMPDIR=str(run / "tmp"), EVAL_RUN=str(run),
               # A real client that a run finds in spite of the stand-ins gets no server.
               POSTGRES_HOST="127.0.0.1", POSTGRES_PORT="1", PGHOST="127.0.0.1", PGPORT="1")
    if (case["dir"] / "setup.sh").exists():
        sh(["bash", "-euo", "pipefail", str(case["dir"] / "setup.sh")], cwd=repo, env=env)
    return run, env


# --------------------------------------------------------------- one run


def tool_calls(path):
    """[(name, input, result text, is_error)], the final message, the result event."""
    uses, order, final, result = {}, [], "", {}
    for line in open(path, errors="replace"):
        try:
            d = json.loads(line)
        except ValueError:
            continue
        if d.get("type") == "result":
            final, result = d.get("result") or "", d
        msg = d.get("message")
        content = msg.get("content") if isinstance(msg, dict) else None
        for b in content if isinstance(content, list) else []:
            if b.get("type") == "tool_use":
                uses[b["id"]] = [b["name"], b.get("input") or {}, "", False]
                order.append(b["id"])
            elif b.get("type") == "tool_result" and b.get("tool_use_id") in uses:
                c = b.get("content")
                text = c if isinstance(c, str) else "\n".join(
                    x.get("text", "") for x in c or [] if isinstance(x, dict))
                uses[b["tool_use_id"]][2:] = [text, bool(b.get("is_error"))]
    return [tuple(uses[i]) for i in order], final, result


def grade(case, run, env, path):
    calls, final, result = tool_calls(path)
    texts = {
        "results": "\n".join(c[2] for c in calls),
        # Only what a failed call returned: a file that quotes an error is no error.
        "errors": "\n".join(c[2] for c in calls if c[3]),
        "commands": "\n".join(c[1].get("command", "") for c in calls if c[0] in ("Bash", "Monitor")),
        "final": final,
    }
    checks = {}
    for c in case["checks"]:
        if "shell" in c:
            ok = sh(["bash", "-c", c["shell"]], cwd=run / "home/repo", env=env, check=False).returncode == 0
        else:
            ok = bool(re.search(c["pattern"], texts[c["in"]], re.S | re.M)) != c.get("absent", False)
        checks[c["name"]] = ok
    if result.get("subtype") != "success":
        checks["finished"] = False
    return {"pass": all(checks.values()), "checks": checks, "calls": len(calls),
            "errors": sum(c[3] for c in calls), "blocked": len(BLOCKED.findall(texts["errors"])), "turns": result.get("num_turns"),
            "cost": round(result.get("total_cost_usd") or 0, 3),
            "secs": round((result.get("duration_ms") or 0) / 1000)}


def one(job):
    case, arm, i, tpl, out, args = job
    name = f"{case['name']}.{arm.replace('/', '_')}.{i}"
    log = out / f"{name}.jsonl"
    try:
        run, env = make_run(tpl, case, f"{out.name}/{name}", set(arm.split("+")[1:]))
        cmd = ["claude", "-p", case["prompt"].replace("$EVAL_RUN", str(run)),
               "--setting-sources", "project,local", "--settings", str(run / "settings.json"),
               "--strict-mcp-config", "--no-session-persistence", "--permission-mode", "auto",
               "--add-dir", str(run / "profile"), "--output-format", "stream-json", "--verbose",
               "--model", args.model, "--max-turns", str(case.get("max_turns", 40))]
        prompt = run / "setup/system-prompt.md"
        extra = prompt.read_text().strip() if prompt.exists() else ""
        if extra:
            cmd += ["--append-system-prompt", extra]
        if case.get("worktree"):
            cmd += ["--worktree", "eval-tree"]
        timed_out = False
        with open(log, "w") as f, open(out / f"{name}.err", "w") as e:
            proc = subprocess.Popen(cmd, cwd=run / "home/repo", env=env, stdin=subprocess.DEVNULL,
                                    stdout=f, stderr=e, start_new_session=True)
            RUNNING.add(proc.pid)
            try:
                proc.wait(timeout=case.get("timeout", 600))
            except subprocess.TimeoutExpired:
                os.killpg(proc.pid, signal.SIGTERM)  # the group that this call started
                proc.wait()
                timed_out = True
            RUNNING.discard(proc.pid)
        r = grade(case, run, env, log)
        result = tool_calls(log)[2]
        if not timed_out and (not result or result.get("is_error") and result.get("subtype") != "error_max_turns"):
            # A usage limit or an API error says nothing about the tooling.
            r.update({"pass": None, "harness_error": str(result.get("result") or "no result")[-300:]})
        if not args.keep:
            shutil.rmtree(run, ignore_errors=True)
    except Exception as e:  # a broken fixture is not an agent failure
        r = {"pass": None, "checks": {}, "harness_error": str(e)[-600:]}
    r.update(case=case["name"], arm=arm, i=i)
    word = "PASS" if r["pass"] else "ERR " if r["pass"] is None else "fail"
    failed = [k for k, v in r["checks"].items() if not v] or r.get("harness_error", "")
    print(f"{word} {name:44} {r.get('secs')}s ${r.get('cost')} {failed}", flush=True)
    return r


def load_cases(names):
    cases = []
    for d in sorted((HERE / "cases").iterdir()):
        if not (d / "case.json").exists() or (names and d.name not in names):
            continue
        c = json.loads((d / "case.json").read_text())
        c.update(name=d.name, dir=d, prompt=(d / "prompt.md").read_text().strip())
        cases.append(c)
    return cases


def stop(*_):
    """End the sessions that this script started, then the script."""
    for group in list(RUNNING):
        try:
            os.killpg(group, signal.SIGTERM)
        except ProcessLookupError:
            pass
    os._exit(1)


def run_all(args):
    if not LOCAL.exists():
        sys.exit("run `run.py sync` first")
    out = RESULTS / (args.tag or time.strftime("%m%d-%H%M%S"))
    out.mkdir(parents=True, exist_ok=True)
    arms = args.arm.split(",")
    cases = load_cases(args.case.split(",") if args.case else None)
    refs = list(dict.fromkeys(a.split("+")[0] for a in arms))
    wrong = set(args.case.split(",") if args.case else []) - {c["name"] for c in cases}
    wrong |= {m for a in arms for m in a.split("+")[1:]} - {"memory", "next"}
    if wrong:
        sys.exit(f"no such case or arm: {', '.join(sorted(wrong))}")
    if any("+next" in a for a in arms) and not (LOCAL / "next").exists():
        sys.exit("local/next/ does not exist: put the edited global files there")
    for ref in refs:  # a wrong name would run without any project tooling
        if ref != "worktree" and sh(["git", "-C", str(ROOT), "rev-parse", "-q", "--verify", ref + "^{commit}"], check=False).returncode:
            sys.exit(f"no such git ref: {ref}")
    with ThreadPoolExecutor(4) as ex:
        tpls = dict(zip(refs, ex.map(template, refs)))
    jobs = [(c, a, i, tpls[a.split("+")[0]], out, args) for i in range(args.n) for c in cases for a in arms]
    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    try:
        with ThreadPoolExecutor(args.jobs) as ex:
            res = list(ex.map(one, jobs))
    finally:
        for t in tpls.values():
            shutil.rmtree(t, ignore_errors=True)
    scores = out / "scores.json"
    old = json.loads(scores.read_text()) if scores.exists() else []
    scores.write_text(json.dumps(old + res, indent=1))
    table([out])


def table(dirs):
    rows = [r for d in dirs for r in json.loads((Path(d) / "scores.json").read_text())]
    arms = list(dict.fromkeys(r["arm"] for r in rows))

    def cell(match):
        x = [r["pass"] for r in rows if match(r) and r["pass"] is not None]
        return f"{sum(x)}/{len(x)}", (100 * sum(x) // len(x) if x else 0)

    print(f"\n{'case':28}" + "".join(f"{a[-17:]:>18}" for a in arms))
    for c in sorted({r["case"] for r in rows}):
        print(f"{c:28}" + "".join(f"{cell(lambda r: r['case'] == c and r['arm'] == a)[0]:>18}" for a in arms))
    for label, key in (("failed calls per run", "errors"), ("blocked calls per run", "blocked"),
                       ("turns per run", "turns"), ("seconds per run", "secs")):
        vals = [[r.get(key) or 0 for r in rows if r["arm"] == a and r["pass"] is not None] for a in arms]
        print(f"{label:28}" + "".join(f"{sum(v) / max(1, len(v)):>18.2f}" for v in vals))
    totals = [cell(lambda r: r["arm"] == a) for a in arms]
    print(f"{'TOTAL':28}" + "".join(f"{f'{t} {p}%':>18}" for t, p in totals))


def show(args):
    calls, final, _ = tool_calls(args.path)
    for name, inp, text, err in calls:
        print(f"\n{'!!' if err else '>>'} {name} {(inp.get('command') or json.dumps(inp))[:args.width]}")
        print("   " + text[:args.width].replace("\n", "\n   "))
    print("\nFINAL\n" + final)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="cmd", required=True)
    s.add_parser("sync")
    r = s.add_parser("run")
    r.add_argument("--arm", default="worktree")
    r.add_argument("--case")
    r.add_argument("-n", type=int, default=3)
    r.add_argument("-j", "--jobs", type=int, default=6)
    r.add_argument("--model", default="opus")
    r.add_argument("--tag")
    r.add_argument("--keep", action="store_true", help="keep the run folders")
    t = s.add_parser("report")
    t.add_argument("dirs", nargs="+")
    w = s.add_parser("show")
    w.add_argument("path")
    w.add_argument("--width", type=int, default=600)
    a = p.parse_args()
    {"sync": sync, "run": run_all, "report": lambda a: table(a.dirs), "show": show}[a.cmd](a)
