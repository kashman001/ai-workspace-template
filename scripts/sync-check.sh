#!/usr/bin/env bash
# File: scripts/sync-check.sh
# Purpose: Machine-switch sync check (docs/work-directory-conventions.md →
#          "Switching machines"). work/<item>/ is one shared copy that git
#          carries between machines, and sessions never push — so warn when
#          this checkout is behind, ahead of, or diverged from its upstream,
#          and when work/ has uncommitted changes. Fetches only (updates
#          remote-tracking refs); never pulls or pushes. Never prompts for
#          credentials, terminal or GUI (GCM_INTERACTIVE=never, for WSL).
# Callers: `context-budget.sh register` (session start, --quiet); the
#          checkpoint and session-rollover skills (leave check); by hand.
# Usage:   sync-check.sh [--quiet] [<dir>]   (<dir> defaults to $PWD)
#          --quiet: print nothing for ok/skipped.
# Prints:  one `sync: …` line; plus a work/ line when work/ is dirty.
# Exit:    0 ok/skipped, 1 behind, 2 ahead, 3 diverged.
set -u
quiet=false
[ "${1:-}" = --quiet ] && { quiet=true; shift; }
dir="${1:-$PWD}"

say()  { printf 'sync: %s\n' "$1"; }
skip() { $quiet || say "skipped ($1)"; exit 0; }

git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || skip "not a git repo"
upstream="$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)" \
  || skip "no upstream"
remote="${upstream%%/*}"
GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never \
  GIT_SSH_COMMAND="ssh -o BatchMode=yes -o ConnectTimeout=5" \
  git -C "$dir" -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=5 fetch --quiet "$remote" \
  >/dev/null 2>&1 || skip "fetch failed"

counts="$(git -C "$dir" rev-list --left-right --count 'HEAD...@{u}' 2>/dev/null)" || skip "no upstream"
ahead="${counts%%[[:space:]]*}"; behind="${counts##*[[:space:]]}"

if [ "$ahead" -gt 0 ] && [ "$behind" -gt 0 ]; then
  rc=3; say "DIVERGED from $upstream (ahead $ahead, behind $behind) — reconcile before working"
elif [ "$behind" -gt 0 ]; then
  rc=1; say "BEHIND $upstream by $behind commit(s) — pull before working"
elif [ "$ahead" -gt 0 ]; then
  rc=2; say "AHEAD of $upstream by $ahead commit(s) — push before switching machines: git push"
else
  rc=0; $quiet || say "ok (in step with $upstream)"
fi

[ -n "$(git -C "$dir" status --porcelain -- ":(top)work/" 2>/dev/null)" ] \
  && say "uncommitted changes under work/ — commit before switching machines"
exit "$rc"
