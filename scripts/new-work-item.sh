#!/usr/bin/env bash
# File: scripts/new-work-item.sh
# Purpose: Scaffold work/<name>/ — README.md, next-session.md (launcher) and
#          handoff.md (ledger) — from the create-work-item skill's templates
#          (skills/create-work-item/templates/), then register the item with
#          `scripts/board.sh --write-readme`. Fills in the name, the purpose
#          (when given) and today's date; every other <placeholder> is left for
#          the session to write. The templates carry what the pre-commit checks
#          need (the ledger's PURPOSE comment and `# Session Handoff` heading,
#          the launcher's START HERE heading), so the scaffold passes them as
#          written. --plan appends the plan position markers to the launcher
#          (docs/plans.md).
#          Skill: skills/create-work-item/SKILL.md.
#          Test: scripts/tests/test-new-work-item.sh.
# Usage:   new-work-item.sh <name> [--purpose "<one line>"] [--plan]
# Exit:    0 created and registered; 1 work/<name> already exists, or
#          board.sh failed (the files are written; rerun board.sh); 2 usage.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TPL="$ROOT/skills/create-work-item/templates"

usage() { sed -n '15p' "$0" | sed 's/^# Usage: *//' >&2; exit 2; }

NAME="" PURPOSE="" PLAN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --purpose) [ $# -ge 2 ] || usage; PURPOSE="$2"; shift ;;
    --plan) PLAN=1 ;;
    -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "new-work-item.sh: unknown option: $1" >&2; usage ;;
    *) [ -z "$NAME" ] || usage; NAME="$1" ;;
  esac
  shift
done
[ -n "$NAME" ] || usage
printf '%s' "$NAME" | grep -qE '^[A-Za-z0-9][A-Za-z0-9-]*$' \
  || { echo "new-work-item.sh: name must be letters, digits and hyphens: $NAME" >&2; exit 2; }
case "$PURPOSE" in *"
"*) echo "new-work-item.sh: --purpose must be one line" >&2; exit 2 ;; esac
for f in README.md next-session.md handoff.md plan-position.md; do
  [ -f "$TPL/$f" ] || { echo "new-work-item.sh: missing template $TPL/$f" >&2; exit 2; }
done

DIR="$ROOT/work/$NAME"
[ -e "$DIR" ] && { echo "new-work-item.sh: work/$NAME already exists — nothing written" >&2; exit 1; }

# Substitute literally. Patterns are quoted (no globbing). Replacements stay
# unquoted — bash 3.2 keeps quote characters in a quoted replacement — with
# bash 5.2's patsub_replacement off, so `&` in a value is not the match.
shopt -u patsub_replacement 2>/dev/null || true
TODAY="$(date +%F)" SUMMARY="work item scaffolded"
fill() { # <template> <dest>
  local s
  s="$(cat "$1")" || return 1
  s="${s//"<Project>"/$NAME}"
  s="${s//"<project>"/$NAME}"
  s="${s//"<YYYY-MM-DD>"/$TODAY}"
  s="${s//"<one-line summary>"/$SUMMARY}"
  [ -n "$PURPOSE" ] && s="${s//"<one-line what-it-is>"/$PURPOSE}"
  printf '%s\n' "$s" > "$2"
}

mkdir -p "$DIR" || exit 1
fill "$TPL/README.md" "$DIR/README.md" || exit 1
fill "$TPL/next-session.md" "$DIR/next-session.md" || exit 1
fill "$TPL/handoff.md" "$DIR/handoff.md" || exit 1
[ "$PLAN" -eq 1 ] && { echo; cat "$TPL/plan-position.md"; } >> "$DIR/next-session.md"

echo "created work/$NAME/ (README.md, next-session.md, handoff.md)"
bash "$ROOT/scripts/board.sh" --write-readme >/dev/null \
  || { echo "new-work-item.sh: board.sh --write-readme failed — rerun it to register work/$NAME" >&2; exit 1; }
echo "registered in work/README.md — now fill in the remaining <placeholders>"
