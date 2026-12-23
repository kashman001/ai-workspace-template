#!/usr/bin/env bash
# File: scripts/check-backlog-counts.sh
# Purpose: The template backlog's scorecard is a hand-kept copy of a derived
#          count, which a clean auto-merge can leave wrong. Compare its Open,
#          Resolved, Decided and Won't fix numbers with the status badges in the
#          card headings of the backlog and its archive together.
#          Passes when the backlog is absent (an adapted workspace drops it).
# Usage:   scripts/check-backlog-counts.sh [workspace-root]
# See: docs/operational-knowledge.md → "A clean auto-merge is not a correct merge"
# Test: scripts/tests/test-check-backlog-counts.sh
set -uo pipefail

ROOT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
LIVE="$ROOT/docs/template-workspace-backlog.html"
ARCHIVE="$ROOT/docs/template-workspace-backlog-archive.html"
[ -f "$LIVE" ] || { echo "check-backlog-counts: no template backlog here — nothing to check"; exit 0; }
[ -f "$ARCHIVE" ] || { echo "check-backlog-counts: $ARCHIVE is missing — restore it (settled cards live there)" >&2; exit 1; }

fail=0
check() { # <scorecard label> <badge class>
  local card cards
  card="$(sed -n "s|.*<div class=\"num\">\([0-9]*\)</div><div class=\"lab\">$1</div>.*|\1|p" "$LIVE")"
  # A badge counts only next to its severity badge: the rules text shows bare ones.
  cards="$(cat "$LIVE" "$ARCHIVE" | grep -c "class=\"sev [a-z]*\">.*class=\"status $2\"")"
  if [ -z "$card" ]; then
    echo "  ✗ $1: no scorecard number in ${LIVE#"$ROOT"/}" >&2; fail=1
  elif [ "$card" != "$cards" ]; then
    echo "  ✗ $1: scorecard says $card, cards say $cards — set the scorecard to $cards (or fix the card's badge)" >&2; fail=1
  else
    echo "  ✓ $1: $card"
  fi
}
check "Open" open
check "Resolved" resolved
check "Decided" decided
check "Won't fix" wontfix
exit "$fail"
