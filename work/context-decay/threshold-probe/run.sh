#!/usr/bin/env bash
# usage: run.sh <model-alias> <target_tokens> [tok_per_line]
# One headless Claude Code call, no tools, no project settings/hooks/MCP, run
# from a directory outside the repo so no CLAUDE.md or hooks load.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
model="$1"; size="$2"; tpl="${3:-27.6}"
mkdir -p "$here/fixtures" "$here/results"
fx="$here/fixtures/s$size"
python3 "$here/gen.py" "$size" "$fx" "$tpl" >&2
out="$here/results/$model-s$size.json"
cd "${TMPDIR:-/tmp}"
claude -p --model "$model" --system-prompt "You are a careful analyst." --tools "" \
  --strict-mcp-config --setting-sources "" --disable-slash-commands \
  --no-session-persistence --autocompact 1M --output-format json \
  < "$fx.prompt.txt" > "$out"
python3 "$here/score.py" "$fx.truth.json" "$out"
