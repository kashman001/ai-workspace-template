#!/usr/bin/env bash
# run-checks: tier=docs  (reads real-tree Markdown outside code)
# File: scripts/check-workspace-structure.sh
# Purpose: Validate the workspace — required dirs exist, symlinks resolve, scripts executable,
#          .gitignore keeps the registry README visible, and .gitattributes keeps
#          shebang scripts eol=lf. Exits non-zero on any failure.
# See: docs/workspace-structure.md → "scripts/ — Bootstrap and Utility Scripts"
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

fail=0
ok(){   printf '  \033[32m✓\033[0m %s\n' "$*"; }
bad(){  printf '  \033[31m✗\033[0m %s\n' "$*" >&2; fail=1; }
warn(){ printf '  \033[33m!\033[0m %s\n' "$*" >&2; }

echo "Checking workspace structure at $ROOT"

# Required directories
for d in docs skills work prompt-library references repos scripts; do
  [ -d "$d" ] && ok "dir $d" || bad "missing dir $d"
done

# Agent entrypoint + registry symlinks resolve
for l in CLAUDE.md AGENTS.md GEMINI.md .github/copilot-instructions.md repos/README.md; do
  if [ -L "$l" ] && [ -e "$l" ]; then ok "symlink $l → $(readlink "$l")"; else bad "broken/missing symlink $l — run scripts/setup.sh"; fi
done

# Scripts executable
for s in scripts/*.sh; do
  [ -x "$s" ] && ok "executable $s" || bad "not executable $s (chmod +x)"
done

# repo-context doc templates present (onboard-repo depends on these)
for f in code-structure.md design.md api.md; do
  [ -f "docs/repo-context/_templates/$f" ] && ok "template _templates/$f" \
    || bad "missing template docs/repo-context/_templates/$f"
done

# Every top-level entry in the scripts/ tree of docs/workspace-structure.md
# exists (check-drift.sh can't see tree lines — they aren't backticked paths).
if [ -f docs/workspace-structure.md ]; then
  tree="$(awk '/^## `scripts\/`/{s=1} s&&/^```/{n++; if(n==2) exit; next} s&&n==1' docs/workspace-structure.md \
    | sed -nE 's/^(├|└)── ([^ ]+).*/\2/p')"
  if [ -n "$tree" ]; then
    missing=0
    while IFS= read -r e; do
      [ -e "scripts/${e%/}" ] || { bad "workspace-structure.md scripts/ tree lists missing scripts/${e%/}"; missing=1; }
    done <<<"$tree"
    [ "$missing" = 0 ] && ok "scripts/ tree in workspace-structure.md matches disk"
  fi
fi

# Generated guide HTML in sync with its Markdown source (regenerate if drifted).
# Soft warning — the structure is valid, the published HTML just needs rebuilding.
if [ -f docs/workspace-structure.html ]; then
  rec="$(grep -m1 -oE 'source-md-sha1: [0-9a-f]+' docs/workspace-structure.html | awk '{print $2}')"
  cur="$( { shasum docs/workspace-structure.md 2>/dev/null || sha1sum docs/workspace-structure.md; } | awk '{print $1}')"
  if [ -n "$rec" ] && [ "$rec" = "$cur" ]; then ok "guide HTML in sync with workspace-structure.md"
  else warn "docs/workspace-structure.html is stale — run scripts/build-guide-html.sh"; fi
fi

# CONTEXT.md loads into every session as the cached prefix: a date there
# usually means volatile text that busts the cache (docs/context-budget.md →
# "Cache the prefix, vary the tail"). Soft warning — a static date is legal.
if [ -f CONTEXT.md ]; then
  dated="$(grep -nE '20[0-9][0-9]-[01][0-9]-' CONTEXT.md | head -3)"
  if [ -n "$dated" ]; then
    while IFS= read -r l; do warn "CONTEXT.md has a date-like line (CONTEXT.md:${l%%:*}) — move volatile text to a launcher"; done <<<"$dated"
  else ok "CONTEXT.md has no date-like lines"; fi
fi

# .gitignore must keep repos/README.md visible to git
if git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
  if git check-ignore -q repos/README.md; then bad "repos/README.md is gitignored (should be tracked)"
  else ok "repos/README.md not ignored"; fi
  # Required ignore rules (secrets + runtime state); scripts/setup.sh adds missing ones.
  # Only the committed .gitignore counts, not a machine-local exclude file.
  . scripts/lib/required-ignores.sh
  missing=0
  while read -r pat; do bad ".gitignore lacks $pat — run scripts/setup.sh"; missing=1; done < <(ri_missing)
  [ "$missing" = 0 ] && ok "required .gitignore rules present"
  # A rule does not untrack a file committed before it; setup.sh never untracks.
  tracked=0
  while IFS= read -r f; do
    bad "$f is tracked but must be ignored — run: git rm --cached '$f' (the file stays on disk)"; tracked=1
  done < <(ri_tracked)
  [ "$tracked" = 0 ] && ok "no tracked file under a required ignore rule"
  # Tracked shebang scripts must be eol=lf in .gitattributes: a Windows checkout
  # (core.autocrlf) would otherwise give them CRLF and break them under WSL.
  crlf=0
  while IFS= read -r f; do
    bad "$f lacks an eol=lf rule in .gitattributes — add the line: $f text eol=lf"; crlf=1
  done < <(git ls-files -z | xargs -0 awk 'FNR == 1 { if (/^#!/) print FILENAME; nextfile }' 2>/dev/null \
           | git check-attr --stdin eol | grep -v ': eol: lf$' | sed 's/: eol: .*//')
  [ "$crlf" = 0 ] && ok "shebang scripts are eol=lf"
fi

if [ "$fail" = 0 ]; then echo "All checks passed."; exit 0
else echo "Some checks FAILED." >&2; exit 1; fi
