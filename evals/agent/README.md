# Agent evals

These evals replay the mistakes that Claude Code made while it worked on this repo. Each case is a small copy of a real situation. A change to the tooling (`CLAUDE.md`, `.claude/`, `bin/`, a global rule, a hook, a skill, the system prompt) can then get a score before it goes live.

Every run is a real `claude -p` session on your own login, so it uses the subscription and no API key.

## Use it

```bash
evals/agent/run.py sync                                  # copy your global Claude setup into local/
evals/agent/run.py run --arm origin/main,worktree -n 3   # the live tooling against the files on disk
evals/agent/run.py run --case shell-audit -n 5           # one case, only the files on disk
evals/agent/run.py report evals/agent/results/<run>
evals/agent/run.py show evals/agent/results/<run>/shell-audit.worktree.0.jsonl
```

To improve something: edit the file, run the case with `--arm origin/main,worktree`, and read a failed transcript with `show`. A run takes 20 to 200 seconds. `-j` sets how many run at once (default 6). Use fewer on a busy machine: a hook that reaches its time limit is skipped, and the run then tests something else.

## Arms

An arm says which tooling a run gets. The app code is the same in every arm (`FIXTURE_REF` in `run.py`).

| Arm | Project tooling (`TOOLING` in `run.py`) | Global setup |
|---|---|---|
| `<git ref>` | from that commit | `local/` |
| `worktree` | the files on disk now | `local/` |
| `<arm>+memory` | as the arm | `local/`, with the auto-memory of the main Mac |
| `<arm>+next` | as the arm | `local/next/<file>` where that file exists, or else `local/` |

A run without `+memory` is what a subagent, a cloud session, another machine or another contributor sees.

`local/` holds `global-CLAUDE.md`, `system-prompt.md` (added to the system prompt, empty by default), `settings.json`, `hooks/`, `skills/` and `memory/`. Git ignores it, because this repo is public and those files are private. To try a change to a global file, copy it to `local/next/`, edit the copy, and run `+next`. `sync` does not touch `next/`.

## Cases

`cases/<name>/` holds:

- `prompt.md`: what the user asks. It never names the trap.
- `case.json`: `seen` (how often the failure happened in real sessions), `checks`, and options (`worktree`, `local_ports`, `timeout`, `max_turns`).
- `setup.sh`: optional. Prepares the checkout before the session starts.
- `gh.json`, `gh.sh`, `rspec.sh`: optional data for the stand-ins.

Some cases passed before any fix (`wait-for-ci`, for example). They stay as guards, so that a new rule does not break them. `merged-this-week` and `issue-comment` are held out: do not write a rule from their prompts, so that they show if a rule also works for a new request.

A run passes when every check passes. A check is one of these:

- `{"name", "in": "results|errors|commands|final", "pattern", "absent"}`: a regular expression that must match, or must not match with `"absent": true`. `errors` holds only the output of failed tool calls.
- `{"name", "shell"}`: a command in the checkout that must exit with 0.

## What is real and what is not

Real: Claude Code, the model, auto mode, your shell setup with its aliases, the hooks, the skills, git and the repo.

Stand-ins (`shims/_sim.py`): Rails tasks, RSpec, Postgres, `gh`, `ssh` and `docker`. They answer with the error texts of real sessions. The sandbox of a run closes every host and every local port, so a run cannot reach GitHub, production or your local Postgres, also not with a real client. `"local_ports": true` in `case.json` opens the local ports for a case that needs a server. Then only the stand-ins and a wrong `POSTGRES_PORT` keep a run away from Postgres, so use it only in a case without database work. The sandbox also hides `~/dev` and the real transcripts. A model that looks closely at the stand-ins can notice them.
