# File: scripts/lib/change-base.sh
# Purpose: The commit a checkout's changes are measured from, shared by
#          scripts/run-checks.sh (bookkeeping-only scope) and
#          scripts/check-secrets.sh (what to scan): the merge-base with
#          origin/HEAD (else origin/main); with no such remote branch, HEAD.
#          CHANGE_BASE=<commit> (set by CI to the PR base or the pushed-over
#          commit) takes precedence when it names a commit.
# Usage:   . scripts/lib/change-base.sh
#          change_base <root>    -> prints the base commit; fails if git can't say
#          changed_files <root>  -> tracked files changed since the base,
#                                   committed or not (untracked files ignored)

change_base() {
  local up
  git -C "$1" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 1
  if [ -n "${CHANGE_BASE:-}" ] && git -C "$1" cat-file -e "$CHANGE_BASE^{commit}" 2>/dev/null; then
    git -C "$1" merge-base HEAD "$CHANGE_BASE" && return 0
  fi
  up="$(git -C "$1" rev-parse --abbrev-ref origin/HEAD 2>/dev/null)" || up=origin/main
  git -C "$1" merge-base HEAD "$up" 2>/dev/null || git -C "$1" rev-parse --verify -q HEAD
}

changed_files() {
  local base
  base="$(change_base "$1")" || return 1
  git -C "$1" diff --no-renames --name-only "$base"
}
