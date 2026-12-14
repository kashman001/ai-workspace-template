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
# Exit:    0 ok/skipped, 1 behind, 2 ahead (or a named branch with no remote
#          upstream whose commits are on no remote), 3 diverged.
# Bound:   the fetch is killed after SYNC_FETCH_TIMEOUT seconds (default 10) —
#          a portable watchdog, since macOS has no timeout(1).
set -u
quiet=false
[ "${1:-}" = --quiet ] && { quiet=true; shift; }
dir="${1:-$PWD}"

say()  { printf 'sync: %s\n' "$1"; }
# Every exit reports uncommitted work/ — offline or no upstream included.
finish() {
  [ -n "$(git -C "$dir" status --porcelain -- ":(top)work/" 2>/dev/null)" ] \
    && say "uncommitted changes under work/ — commit before switching machines"
  exit "$1"
}
skip() { $quiet || say "skipped ($1)"; finish 0; }

git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || { $quiet || say "skipped (not a git repo)"; exit 0; }
branch="$(git -C "$dir" symbolic-ref --quiet --short HEAD 2>/dev/null)" || branch=""
remote="$(git -C "$dir" config "branch.$branch.remote" 2>/dev/null)" || remote=""
upstream="$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)" || upstream=""
if [ -z "$upstream" ] || [ "$remote" = . ]; then
  # A named branch with no remote upstream: commits on no remote exist only on
  # this machine. Detached HEAD (worktrees, plan nodes) stays skipped.
  [ -n "$branch" ] || skip "no upstream"
  remotes="$(git -C "$dir" remote 2>/dev/null)"; [ -n "$remotes" ] || skip "no upstream"
  r="${remotes%%[[:space:]]*}"; printf '%s\n' "$remotes" | grep -qx origin && r=origin
  n="$(git -C "$dir" rev-list --count HEAD --not --remotes 2>/dev/null)"
  [ "${n:-0}" -gt 0 ] || skip "no upstream"
  say "AHEAD — $branch has no remote upstream; $n commit(s) on no remote — push before switching machines: git push -u $r $branch"
  finish 2
fi
ssh_base="${GIT_SSH_COMMAND:-$(git -C "$dir" config core.sshCommand 2>/dev/null || echo ssh)}"
GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never \
  GIT_SSH_COMMAND="$ssh_base -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=1" \
  git -C "$dir" -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=5 fetch --quiet "$remote" \
  >/dev/null 2>&1 &
fetch_pid=$!
( sleep "${SYNC_FETCH_TIMEOUT:-10}"; kill "$fetch_pid" 2>/dev/null ) >/dev/null 2>&1 &
watchdog=$!
wait "$fetch_pid"; fetch_rc=$?
kill "$watchdog" 2>/dev/null; wait "$watchdog" 2>/dev/null  # reap: no "Terminated" notice
[ "$fetch_rc" -eq 0 ] || skip "fetch failed"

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
finish "$rc"
