#!/usr/bin/env bash
# run-checks: tier=light  (bookkeeping files and secrets: runs in every tier)
# File: scripts/check-bookkeeping.sh
# Purpose: Format of the work-item bookkeeping files this checkout changes
#          against its upstream (scripts/lib/change-base.sh). Only touched
#          files are held to the rules, so older files are left as they are:
#            - work/<item>/next-session.md carries a START HERE heading (the
#              launcher_shape gate in launch-next-session.sh refuses without one)
#            - work/<item>/decisions.md: every added `## ` heading starts with
#              a date (`## YYYY-MM-DD …`), and no note heading is removed
#              (skills/decision-log/SKILL.md: never delete a note)
#          Ledgers (handoff.md, handoff-archive.md) are check-ledger.py's.
# See: docs/work-directory-conventions.md, skills/decision-log/SKILL.md
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$ROOT/scripts/lib/change-base.sh"

base="$(change_base "$ROOT")" || { echo "check-bookkeeping: not a git checkout — nothing to check"; exit 0; }
fail=0; n=0
bad() { fail=1; echo "  ✗ $1" >&2; }

while IFS= read -r f; do
  case "$f" in
    work/*/next-session.md)
      [[ "$f" =~ ^work/[^/]+/next-session\.md$ ]] && [ -f "$ROOT/$f" ] || continue
      n=$((n+1))
      grep -qE '^#{1,6}[[:space:]].*START HERE' "$ROOT/$f" \
        || bad "$f: no START HERE heading (e.g. '## >>> START HERE <<< — First actions')"
      ;;
    work/*/decisions.md)
      [[ "$f" =~ ^work/[^/]+/decisions\.md$ ]] && [ -f "$ROOT/$f" ] || continue
      n=$((n+1))
      d="$(git -C "$ROOT" diff --no-renames -U0 "$base" -- "$f")"
      while IFS= read -r h; do
        [ -n "$h" ] && bad "$f: note heading without a leading date: ${h#+}"
      done < <(printf '%s\n' "$d" | grep -E '^\+## ' | grep -vE '^\+## [0-9]{4}-[0-9]{2}-[0-9]{2}([^0-9]|$)')
      while IFS= read -r h; do
        [ -z "$h" ] && continue
        # A heading edited in place (e.g. a typo fix) shows as -old/+new; only
        # count it removed when no note heading with that date was added back.
        hd="$(printf '%s' "$h" | grep -oE '^-## [0-9]{4}-[0-9]{2}-[0-9]{2}' | cut -c2-)"
        if [ -n "$hd" ] && printf '%s\n' "$d" | grep -qF "+$hd"; then continue; fi
        bad "$f: note heading removed (never delete a note — retire it instead): ${h#-}"
      done < <(printf '%s\n' "$d" | grep -E '^-## ')
      ;;
  esac
done < <(changed_files "$ROOT")

echo "checked $n changed bookkeeping file(s)"
[ "$fail" -eq 0 ] && echo "check-bookkeeping: ok"
exit "$fail"
