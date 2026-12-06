# File: scripts/lib/required-ignores.sh
# Purpose: Test scripts/lib/required-ignores.txt against the repo's own root
#          .gitignore. Shared by scripts/setup.sh (adds missing rules) and
#          scripts/check-workspace-structure.sh (fails on them).
#          Only the committed .gitignore counts: core.excludesFile and
#          .git/info/exclude are per machine, so another clone lacks them
#          (PR #78 review). Nested .gitignore files cover no required path.
# Usage:   . scripts/lib/required-ignores.sh   (cwd = workspace root)
#          required_ignores -> "<pattern> <sample>" lines (CR stripped: a CRLF
#                              checkout of the .txt must still parse)
#          ri_missing       -> each pattern whose sample the .gitignore misses
#          ri_tracked       -> each tracked file a required rule covers (a rule
#                              does not untrack a file already committed)

required_ignores() {
  local pat sample
  while read -r pat sample; do
    pat="${pat%$'\r'}"; sample="${sample%$'\r'}"
    case "$pat" in ''|'#'*) continue ;; esac
    printf '%s %s\n' "$pat" "$sample"
  done < scripts/lib/required-ignores.txt
}

ri_missing() {
  local d pat sample
  if ! command -v git >/dev/null 2>&1; then
    required_ignores | while read -r pat sample; do
      [ -f .gitignore ] && grep -qxF "$pat" .gitignore || printf '%s\n' "$pat"
    done
    return 0
  fi
  # A scratch repo holding only a copy of .gitignore; GIT_DIR is set
  # explicitly so an inherited one (e.g. inside a git hook) is not used.
  d="$(mktemp -d)" || return 1
  GIT_DIR="$d/.git" git init -q "$d" >/dev/null 2>&1
  [ -f .gitignore ] && cp .gitignore "$d/.gitignore"
  required_ignores | while read -r pat sample; do
    (cd "$d" && GIT_DIR="$d/.git" GIT_WORK_TREE="$d" \
      git -c core.excludesFile=/dev/null check-ignore -q --no-index "$sample") \
      || printf '%s\n' "$pat"
  done
  rm -rf "$d"
}

ri_tracked() {
  git rev-parse --git-dir >/dev/null 2>&1 || return 0
  # A temp file, not /dev/stdin: git 2.43 on Linux read no patterns from a pipe.
  local p; p="$(mktemp)" || return 1
  required_ignores | cut -d' ' -f1 > "$p"
  git ls-files -ci --exclude-from="$p"
  rm -f "$p"
}
