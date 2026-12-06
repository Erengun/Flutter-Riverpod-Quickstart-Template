# Agent benchmark

Measures what the template saves a coding agent. `run.sh` gives Claude Code the same task ([`task.md`](task.md): production sign-in with encrypted tokens that survive a restart, refresh on 401, and a Profile screen that loads `GET api/me`, with tests) in three projects:

- **control**: a blank `flutter create` app.
- **no-rules**: a clone of the template with `CLAUDE.md`, `AGENTS.md` and `.claude/` removed. The code and the analyzer plugin stay.
- **template**: a fresh clone of this repo's committed `HEAD`.

For each run it records cost, tokens, wall time and turns from `claude -p --output-format json`, then runs the project's own analyzer and tests (`flutter analyze` / `flutter test` for control, `melos run analyze` / `test` for the other two).

Each pair of arms answers a different question:
- **control → template** is what the whole template saves, code included. The control has no login, Dio, secure storage or router, so the agent builds them. The task sets the same production bar for every arm; its backend contract matches the template's existing `api/login`, plus a refresh token that the template doesn't wire up yet. Publish this number as "skipping the basics", not as the value of the agent setup.
- **no-rules → template** is what the agent instructions alone are worth: same code, same task, with and without `CLAUDE.md` and the path-scoped rules.

## Run it

Needs `flutter`, `jq`, a global `melos` (see the root README) and a logged-in `claude`. From the repo root:

```bash
tool/agent_benchmark/run.sh            # 3 runs of each arm, Opus, $15 cap per run (up to $135)
tool/agent_benchmark/run.sh -n 5 -m sonnet -b 10 -o ~/bench-out
```

Each run starts `claude` with `--dangerously-skip-permissions` in its own folder under the output directory. It loads only the project's settings (`--setting-sources project --strict-mcp-config`), so your user `CLAUDE.md`, plugins, hooks and MCP servers don't skew the result. Commit first: the template and no-rules arms clone `HEAD`, so uncommitted changes aren't included.

## Output

- `results.jsonl`: one line per run (`cost_usd`, `tokens`, `output_tokens`, `duration_s`, `turns`, `analyze_ok`, `tests_ok`, and a diff summary that leaves out generated files).
- `summary.json`: the mean per arm, and how many runs passed the analyzer and the tests.
- `<arm>-<n>/`: the finished project, with `claude.json`, `analyze.log` and `test.log`, for review.

Run at least 3 per arm; single agent runs vary a lot. Passing the analyzer and tests doesn't prove the bar was met (an agent can store tokens in plain preferences and test that), so before publishing, check each finished project against the requirements in `task.md`.
