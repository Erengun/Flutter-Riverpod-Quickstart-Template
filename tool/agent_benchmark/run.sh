#!/usr/bin/env bash
# Gives the same task (task.md) to Claude Code headless, once in a blank
# `flutter create` app ("control") and once in a fresh clone of this template
# ("template"), and records cost, tokens, time, turns and whether the result
# passes the analyzer and tests. See README.md next to this file.
set -euo pipefail

runs=3
model=opus
budget=15
out="${TMPDIR:-/tmp}/agent-benchmark-$(date +%Y%m%d-%H%M%S)"
arms="control no-rules template"

while getopts 'n:m:b:o:a:' opt; do
  case "$opt" in
    n) runs="$OPTARG" ;;
    m) model="$OPTARG" ;;
    b) budget="$OPTARG" ;;
    o) out="$OPTARG" ;;
    a) arms="$OPTARG" ;;
    *) echo "usage: $0 [-n runs] [-m model] [-b max USD per run] [-o out dir] [-a 'control no-rules template']" >&2; exit 2 ;;
  esac
done

here="$(cd "$(dirname "$0")" && pwd)"
repo="$(git -C "$here" rev-parse --show-toplevel)"
task="$(cat "$here/task.md")"
mkdir -p "$out"
results="$out/results.jsonl"
echo "Writing to $out (template = committed HEAD $(git -C "$repo" rev-parse --short HEAD))"

setup() { # arm dir
  case "$1" in
    control)
      flutter create --org com.example --project-name bench_app "$2" >/dev/null
      (cd "$2" && flutter pub get >/dev/null && git init -q && git add -A && git commit -qm baseline)
      ;;
    template)
      git clone -q "file://$repo" "$2"
      (cd "$2" && flutter pub get >/dev/null)
      ;;
    no-rules) # the template's code without its agent instructions
      git clone -q "file://$repo" "$2"
      (cd "$2" && rm -rf CLAUDE.md AGENTS.md .claude && git add -A && git commit -qm 'remove agent instructions' \
        && flutter pub get >/dev/null)
      ;;
  esac
}

check() { # arm -> sets analyze_ok tests_ok
  analyze_ok=false; tests_ok=false
  case "$1" in
    control)
      flutter analyze >analyze.log 2>&1 && analyze_ok=true
      flutter test >test.log 2>&1 && tests_ok=true
      ;;
    template | no-rules)
      melos run analyze >analyze.log 2>&1 && analyze_ok=true
      melos run test >test.log 2>&1 && tests_ok=true
      ;;
  esac
}

for i in $(seq 1 "$runs"); do
  for arm in $arms; do
    dir="$out/$arm-$i"
    echo "== $arm run $i: $dir"
    setup "$arm" "$dir"
    cd "$dir"
    # A clean environment: no parent-session variables, and only the project's
    # own settings (no user CLAUDE.md, plugins, hooks or MCP servers).
    env -i HOME="$HOME" USER="$USER" PATH="$PATH" LANG="${LANG:-en_US.UTF-8}" TERM=dumb \
      claude -p "$task" \
        --model "$model" \
        --output-format json \
        --setting-sources project \
        --strict-mcp-config \
        --dangerously-skip-permissions \
        --no-session-persistence \
        --max-budget-usd "$budget" \
        >claude.json 2>claude.err || true
    jq -e . claude.json >/dev/null 2>&1 || echo '{"is_error": true}' >claude.json
    check "$arm"
    git add -A
    stat="$(git diff --cached --shortstat -- . ':!*.g.dart' ':!*.freezed.dart' ':!*.lock' ':!claude.json' ':!claude.err' ':!*.log'':!**/l10n/*_localizations*.dart')"
    jq -c \
      --arg arm "$arm" --argjson run "$i" --arg model "$model" \
      --argjson analyze_ok "$analyze_ok" --argjson tests_ok "$tests_ok" \
      --arg diff "$stat" \
      '{arm: $arm, run: $run, model: $model,
        cost_usd: .total_cost_usd, duration_s: ((.duration_ms // 0) / 1000 | floor),
        turns: .num_turns, is_error: .is_error,
        tokens: ([.modelUsage[]? | (.inputTokens + .outputTokens + .cacheReadInputTokens + .cacheCreationInputTokens)] | add),
        output_tokens: ([.modelUsage[]? | .outputTokens] | add),
        analyze_ok: $analyze_ok, tests_ok: $tests_ok, diff: $diff}' \
      claude.json | tee -a "$results"
    cd "$here"
  done
done

echo "== Mean per arm"
jq -s 'group_by(.arm) | map({
  arm: .[0].arm, runs: length,
  cost_usd: (map(.cost_usd) | add / length * 100 | round / 100),
  tokens: (map(.tokens) | add / length | round),
  minutes: (map(.duration_s) | add / length / 60 * 10 | round / 10),
  turns: (map(.turns) | add / length | round),
  analyze_pass: (map(select(.analyze_ok)) | length),
  tests_pass: (map(select(.tests_ok)) | length)})' "$results" | tee "$out/summary.json"
