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

# S10: a fetch that hangs (dropped packets, a stalled ssh server) is cut off by
# the watchdog: skipped within the bound, never a blocked session start.
fresh; cat > "$TMP/bin/git" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do [ "\$a" = fetch ] && exec sleep 30; done
exec "$real_git" "\$@"
EOF
t0=$(date +%s)
out=$(PATH="$TMP/bin:$PATH" SYNC_FETCH_TIMEOUT=2 "$SC" "$TMP/A" 2>/dev/null); rc=$?
el=$(( $(date +%s) - t0 ))
assert_eq "S10 hung fetch rc" "$rc" 0
assert_eq "S10 hung fetch line" "$out" "sync: skipped (fetch failed)"
[ "$el" -le 6 ] && ok "S10 bounded (${el}s)" || bad "S10 bounded (took ${el}s, want <=6)"

# S11: the user's core.sshCommand (e.g. a per-repo key) is kept, not replaced.
fresh; g "$TMP/A" config core.sshCommand "ssh -i /k/work_key"
cat > "$TMP/bin/git" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do [ "\$a" = fetch ] && env > "$TMP/fetch-env"; done
exec "$real_git" "\$@"
EOF
rm -f "$TMP/fetch-env"; PATH="$TMP/bin:$PATH" "$SC" "$TMP/A" >/dev/null 2>&1
assert_has "S11 core.sshCommand kept" "$(grep '^GIT_SSH_COMMAND=' "$TMP/fetch-env" 2>/dev/null)" "GIT_SSH_COMMAND=ssh -i /k/work_key -o BatchMode=yes"

# S12: a named branch with no upstream whose commits are on no remote is the
# riskiest leave: warn (as AHEAD, rc 2), even with --quiet.
fresh; g "$TMP/A" checkout -q -b feat/x; commit "$TMP/A" x1
run "$TMP/A"; assert_eq "S12 unpushed branch rc" "$rc" 2
assert_eq "S12 line" "$out" "sync: AHEAD — feat/x has no remote upstream; 1 commit(s) on no remote — push before switching machines: git push -u origin feat/x"
run --quiet "$TMP/A"; assert_has "S12 --quiet still warns" "$out" "sync: AHEAD — feat/x"
# S13: same branch with nothing unpushed (just cut from main) stays skipped.
fresh; g "$TMP/A" checkout -q -b feat/y
run "$TMP/A"; assert_eq "S13 empty branch line" "$out" "sync: skipped (no upstream)"

# S14/S15: the uncommitted work/ warning survives the early exits — offline or
# no upstream is exactly when the user most needs it before leaving.
WL="sync: uncommitted changes under work/ — commit before switching machines"
fresh; g "$TMP/A" remote set-url origin "$TMP/missing.git"
mkdir -p "$TMP/A/work/x"; echo n > "$TMP/A/work/x/note.md"
run "$TMP/A"; assert_eq "S14 offline + dirty work/" "$out" "sync: skipped (fetch failed)
$WL"
fresh; g "$TMP/A" checkout -q --detach; mkdir -p "$TMP/A/work/x"; echo n > "$TMP/A/work/x/note.md"
run --quiet "$TMP/A"; assert_eq "S15 no upstream --quiet + dirty work/" "$out" "$WL"

# S16: a branch tracking a LOCAL branch (remote ".") has no remote copy: it is
# judged like a branch never pushed, not fetched under a bogus remote name.
fresh; g "$TMP/A" checkout -q -b feat/z --track main; commit "$TMP/A" z1
run "$TMP/A"; assert_eq "S16 local upstream rc" "$rc" 2
assert_eq "S16 line" "$out" "sync: AHEAD — feat/z has no remote upstream; 1 commit(s) on no remote — push before switching machines: git push -u origin feat/z"
# S17: a remote whose name contains "/" is fetched by its real name.
fresh; g "$TMP/A" remote add up/stream "$TMP/origin.git"; g "$TMP/A" fetch -q up/stream
g "$TMP/A" branch -q -u up/stream/main main
run "$TMP/A"; assert_eq "S17 slash remote line" "$out" "sync: ok (in step with up/stream/main)"
# S18: killing the watchdog after a quick fetch is silent — bash used to report
# "Terminated: 15 ( sleep …; kill … )" on stderr for the unreaped subshell.
fresh; err=$("$SC" "$TMP/A" 2>&1 >/dev/null)
assert_eq "S18 no stderr noise" "$err" ""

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

# R4: the session is registered BEFORE the fetch — a hook killed mid-fetch
# (Codex/Copilot cap hooks at 30s) still leaves the record.
cat > "$TMP/A/scripts/sync-check.sh" <<'EOF'
#!/usr/bin/env bash
ls "$PWD"/.context-budget/sessions/*.json >/dev/null 2>&1 && echo "sync: record-present" || echo "sync: record-absent"
EOF
chmod +x "$TMP/A/scripts/sync-check.sh"; rm -rf "$TMP/A/.context-budget/sessions"
out=$(reg); assert_has "R4 record written before sync-check" "$out" "sync: record-present"

echo "sync-check: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
