#!/usr/bin/env bash
# File: scripts/tests/test-sync-check.sh
# Purpose: Contract of scripts/sync-check.sh (machine-switch sync design,
#          docs/superpowers/specs/2026-12-13-machine-switch-sync-design.md):
#          one `sync:` line for in step / behind / ahead / diverged against the
#          upstream, exit 0/1/2/3; `skipped` (rc 0) when offline, with no
#          upstream, or outside git; an extra line for uncommitted work/ state;
#          --quiet hides ok/skipped only; the fetch never prompts for
#          credentials (GIT_TERMINAL_PROMPT=0, GCM_INTERACTIVE=never — WSL).
#          R1-R3: `context-budget.sh register` surfaces a non-ok line and keeps
#          its exit code. Self-contained: throwaway repos in mktemp -d.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; TMP="$(cd "$TMP" && pwd -P)"
trap 'rm -rf "$TMP"' EXIT
SC="$SRC_ROOT/scripts/sync-check.sh"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
g() { git -C "$1" -c user.name=t -c user.email=t@t "${@:2}"; }
commit() { echo "$2" >> "$1/f"; g "$1" add f; g "$1" commit -qm "$2"; }

# Fixture: bare origin, clones A and B on main tracking origin/main.
fresh() {
  rm -rf "$TMP/origin.git" "$TMP/A" "$TMP/B"
  git init -q --bare -b main "$TMP/origin.git"
  git init -q -b main "$TMP/A"; commit "$TMP/A" seed
  g "$TMP/A" remote add origin "$TMP/origin.git"; g "$TMP/A" push -q -u origin main
  git clone -q "$TMP/origin.git" "$TMP/B"; g "$TMP/B" checkout -q -B main --track origin/main
}
run() { out=$("$SC" "$@" 2>/dev/null); rc=$?; }

echo "sync-check.sh"
fresh
run "$TMP/A"; assert_eq "S1 in step rc" "$rc" 0
assert_eq "S1 line" "$out" "sync: ok (in step with origin/main)"
run --quiet "$TMP/A"; assert_eq "S1 --quiet prints nothing" "$out" ""

commit "$TMP/B" b1; g "$TMP/B" push -q
run "$TMP/A"; assert_eq "S2 behind rc" "$rc" 1
assert_eq "S2 line" "$out" "sync: BEHIND origin/main by 1 commit(s) — pull before working"

fresh; commit "$TMP/A" a1
run "$TMP/A"; assert_eq "S3 ahead rc" "$rc" 2
assert_eq "S3 line" "$out" "sync: AHEAD of origin/main by 1 commit(s) — push before switching machines: git push"
run --quiet "$TMP/A"; assert_has "S3 --quiet still warns" "$out" "sync: AHEAD"

commit "$TMP/B" b1; g "$TMP/B" push -q
run "$TMP/A"; assert_eq "S4 diverged rc" "$rc" 3
assert_eq "S4 line" "$out" "sync: DIVERGED from origin/main (ahead 1, behind 1) — reconcile before working"

fresh; g "$TMP/A" remote set-url origin "$TMP/missing.git"
run "$TMP/A"; assert_eq "S5 fetch failed rc" "$rc" 0
assert_eq "S5 line" "$out" "sync: skipped (fetch failed)"

fresh; g "$TMP/A" checkout -q --detach
run "$TMP/A"; assert_eq "S6 no upstream rc" "$rc" 0
assert_eq "S6 line" "$out" "sync: skipped (no upstream)"

mkdir -p "$TMP/plain"
run "$TMP/plain"; assert_eq "S7 not git rc" "$rc" 0
assert_eq "S7 line" "$out" "sync: skipped (not a git repo)"

fresh; mkdir -p "$TMP/A/work/x"; echo n > "$TMP/A/work/x/note.md"
run "$TMP/A"; assert_eq "S8 rc" "$rc" 0
assert_eq "S8 lines" "$out" "sync: ok (in step with origin/main)
sync: uncommitted changes under work/ — commit before switching machines"

# S9: the fetch runs with prompts disabled (a git wrapper records its env).
fresh; mkdir -p "$TMP/bin"; real_git="$(command -v git)"
cat > "$TMP/bin/git" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do [ "\$a" = fetch ] && env > "$TMP/fetch-env"; done
exec "$real_git" "\$@"
EOF
chmod +x "$TMP/bin/git"; rm -f "$TMP/fetch-env"
out=$(PATH="$TMP/bin:$PATH" "$SC" "$TMP/A" 2>/dev/null)
fe="$(cat "$TMP/fetch-env" 2>/dev/null)"
assert_has "S9 GIT_TERMINAL_PROMPT=0 on fetch" "$fe" "GIT_TERMINAL_PROMPT=0"
assert_has "S9 GCM_INTERACTIVE=never on fetch" "$fe" "GCM_INTERACTIVE=never"

echo "context-budget.sh register"
# Sandbox workspace = clone A with the measurer, its lib and sync-check copied in.
fresh
mkdir -p "$TMP/A/scripts/lib" "$TMP/home"; : > "$TMP/t.jsonl"
cp "$SRC_ROOT/scripts/context-budget.sh" "$SC" "$TMP/A/scripts/"
cp "$SRC_ROOT/scripts/lib/session-lib.sh" "$TMP/A/scripts/lib/"
printf 'CONTEXT_DUMB_ZONE_TOKENS=150000\nCONTEXT_DUMB_ZONE_WARN_TOKENS=120000\n' > "$TMP/A/context-budget.env"
printf '.context-budget/\nscripts/\ncontext-budget.env\n' > "$TMP/A/.gitignore"
g "$TMP/A" add .gitignore; g "$TMP/A" commit -qm ignore; g "$TMP/A" push -q
reg() { (cd "$TMP/A" && HOME="$TMP/home" ./scripts/context-budget.sh register --runtime claude --transcript "$TMP/t.jsonl" 2>/dev/null); }
out=$(reg); assert_eq "R3 in step: no sync line" "$(printf '%s\n' "$out" | grep -c '^sync:')" 0
g "$TMP/B" pull -q; commit "$TMP/B" b1; g "$TMP/B" push -q
out=$(reg); rc_with=$?
assert_has "R1 behind: register shows the line" "$out" "sync: BEHIND origin/main by 1 commit(s)"
mv "$TMP/A/scripts/sync-check.sh" "$TMP/sync-check.off"
reg >/dev/null; rc_without=$?
mv "$TMP/sync-check.off" "$TMP/A/scripts/sync-check.sh"
assert_eq "R2 register rc unchanged by the check" "$rc_with" "$rc_without"; assert_eq "R2 register succeeded" "$rc_with" 0

echo "sync-check: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
