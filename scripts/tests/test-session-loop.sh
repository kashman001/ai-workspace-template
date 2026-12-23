#!/usr/bin/env bash
# run-checks: slow
# File: scripts/tests/test-session-loop.sh
# Purpose: session-loop.sh against stub children on a throwaway git workspace —
#          no model, no vendor. The stubs stand in for a session: they register
#          against the record (the `session` block), then either stage through
#          the REAL launcher, quit, fail, log out, or corrupt the record. Every
#          case pins the exit code, the reason/verdict code and record fields —
#          never log prose (evaluation/stage3-design-v2.md, "Tests").
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
# sed -i '' is BSD-only (GNU reads '' as the script); edit through a temp file instead.
sedi() { local s="$1" f; shift; for f in "$@"; do sed "$s" "$f" > "$f.sedi" && mv "$f.sedi" "$f"; done; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
MAIN="$TMP/main"
mkdir -p "$MAIN/scripts/lib" "$MAIN/work/testproj" "$MAIN/.context-budget/sessions"
cp "$SRC_ROOT/scripts/session-loop.sh" "$SRC_ROOT/scripts/launch-next-session.sh" \
   "$SRC_ROOT/scripts/context-budget.sh" "$SRC_ROOT/scripts/plan.sh" "$MAIN/scripts/"
cp "$SRC_ROOT/scripts/lib/session-lib.sh" "$MAIN/scripts/lib/"
chmod +x "$MAIN/scripts/"*.sh
printf 'ROLLOVER_RELAUNCH=manual\nROLLOVER_RUNTIME=claude\n' > "$MAIN/context-budget.env"
echo "# launcher START HERE" > "$MAIN/work/testproj/next-session.md"
echo "# testproj" > "$MAIN/work/testproj/README.md"
# The live-session ignores the real workspace carries: a stub doing `git add -A`
# must not commit the record or the supervisor's files, or every session would
# read as progress to the stall guard.
printf '%s\n' 'work/*/session-state.json*' 'work/*/.session-loop*' 'work/*/.next-command*' \
  'work/*/.session-seq*' 'work/*/.interactive' 'work/*/.hands-off' '.context-budget/' > "$MAIN/.gitignore"
git -C "$MAIN" init -q
git -C "$MAIN" config user.email t@t; git -C "$MAIN" config user.name t
git -C "$MAIN" add -A; git -C "$MAIN" commit -qm init
SL="$MAIN/scripts/session-loop.sh"; LN="$MAIN/scripts/launch-next-session.sh"
W="$MAIN/work/testproj"; REC="$W/session-state.json"; LOOPF="$W/.session-loop"
NOTED="$TMP/notify.log"
cat > "$TMP/notify.sh" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$1" >> "$NOTED"
EOF
chmod +x "$TMP/notify.sh"
export SESSION_LOOP_NOTIFY="$TMP/notify.sh"
# Every launcher-emitted command starts `claude …`: a shim on PATH routes it to
# the stub, so what runs is the command the launcher wrote, not one this suite wrote.
mkdir -p "$TMP/bin"; printf '#!/usr/bin/env bash\nexec "%s"\n' "$TMP/stub.sh" > "$TMP/bin/claude"; chmod +x "$TMP/bin/claude"
export PATH="$TMP/bin:$PATH"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
rec() { jq -r "$1" "$REC" 2>/dev/null; }
# The two pinned facts of a run: exit code and the code on the supervisor's line.
run() {   # args = session-loop.sh options; sets RC and OUT
  "$SL" testproj --min-lifetime 0 --stall-limit 0 "$@" >"$TMP/out" 2>&1 </dev/null; RC=$?
  OUT="$(cat "$TMP/out")"
}
refused() { printf '%s\n' "$OUT" | grep -o 'session-loop: refused reason=[a-z_]*\( leg=[a-z_]*\)\?' | head -1 | sed 's/session-loop: refused reason=//'; }
broken()  { printf '%s\n' "$OUT" | grep -o 'session-loop: broken reason=[a-z_]*\( leg=[a-z_]*\)\?' | head -1 | sed 's/session-loop: broken reason=//'; }
verdicts() { printf '%s\n' "$OUT" | grep -o 'session-loop: verdict=[a-z_]* seq=[0-9]*' | sed 's/session-loop: verdict=//' | tr '\n' ' ' | sed 's/ $//'; }

# A stub session. Reads its number from the env pair the supervisor exports,
# registers the way `register` would (the `session` block), then does what
# STUB_BEHAVIOUR says. The stage-* behaviours run the REAL launcher --emit, so
# the staged verdict is a contract test between launcher writes and supervisor
# reads, not between a stub and itself.
cat > "$TMP/stub.sh" <<'EOF'
#!/usr/bin/env bash
set -u
. "$STUB_MAIN/scripts/lib/session-lib.sh"
W="$STUB_MAIN/work/testproj"; REC="$W/session-state.json"; me="${WORKSPACE_SESSION_SEQ:?}"
printf 'project=%s loop=%s loopproj=%s\n' "${WORKSPACE_SESSION_PROJECT:-}" "${WORKSPACE_SESSION_LOOP:-}" "${WORKSPACE_SESSION_LOOP_PROJECT:-}" > "$STUB_DIR/env-$me"
printf '%s\n' "${CONTEXT_DUMB_ZONE_TOKENS:-}" > "$STUB_DIR/env-dumb-$me"
printf "%s" "${WORKSPACE_SESSION_KILL_AFTER:-}" > "$STUB_DIR/env-kill-$me"
cp "$REC" "$STUB_DIR/seen-$me.json"
now() { date -u +%FT%TZ; }
edit() { session_record_update "$REC" true "$@" || { echo "stub: record edit failed" >&2; exit 9; }; }
register() {  # $1 = registered_at (default now)
  edit '.session = {seq: ($me|tonumber), runtime: "claude", session_id: ("sid-" + $me), pid: ($pid|tonumber),
                    pid_start: $ps, artifact: $art, registered_at: $at, launcher_hash: "seeded", user: "t", ended: null}' \
    --arg me "$me" --arg pid "$$" --arg ps "$(ps -o lstart= -p $$ | sed 's/^ *//;s/ *$//')" \
    --arg art "$STUB_DIR/transcript-$me.jsonl" --arg at "${1:-$(now)}"
}
transcript() {  # $1 = terminal | transient | textonly
  t="$STUB_DIR/transcript-$me.jsonl"
  err='{"type":"assistant","isApiErrorMessage":true,"error":"authentication_failed","message":{"role":"assistant","model":"<synthetic>","content":[{"type":"text","text":"Not logged in · Please run /login"}]}}'
  printf '{"type":"user","message":{"role":"user","content":"go"}}\n' > "$t"
  case "$1" in
    terminal)  printf '%s\n{"type":"system","subtype":"turn_duration"}\n' "$err" >> "$t" ;;
    transient) printf '%s\n{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"back"}]}}\n' "$err" >> "$t" ;;
    textonly)  printf '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"Not logged in · Please run /login"}]}}\n' >> "$t" ;;
  esac
}
bump() {  # $1 = delta, $2 = disposition, $3 = staged.by ("" = nothing staged)
  edit '.seq += ($d|tonumber)
        | .launch.predecessor = {seq: ($me|tonumber), session_id: ("sid-" + $me), registered_at: .session.registered_at, disposition: $disp}
        | .session = null
        | .staged = (if $by == "" then null else {successor: .seq, command: "true", by: $by} end)' \
    --arg d "$1" --arg me "$me" --arg disp "$2" --arg by "$3"
}
case "${STUB_BEHAVIOUR:-quit}" in
  stage|stage-commit|stage-bookkeeping|stage-plan|stage-edit|stage-inbox-add|stage-inbox-close)
    register
    printf '# launcher START HERE (session %s, %s)\n' "$me" "$RANDOM$RANDOM" > "$W/next-session.md"
    # stage-plan keeps the launcher's position markers: what the supervisor's `plan.sh sync` writes between
    [ "$STUB_BEHAVIOUR" = stage-plan ] && printf '\n<!-- plan:begin position -->\n<!-- plan:end position -->\n' >> "$W/next-session.md"
    printf '# Session Handoff — session %s\n' "$me" > "$W/handoff.md"
    [ "$STUB_BEHAVIOUR" = stage-commit ] && printf 'work %s\n' "$me" >> "$STUB_MAIN/src.txt"
    # stage-edit: the work is a file in the work directory, left uncommitted (a planning session)
    [ "$STUB_BEHAVIOUR" = stage-edit ] && printf 'decision %s\n' "$me" >> "$W/decisions.md"
    # stage-inbox-add: a helper's entry lands, uncommitted, while the session runs
    [ "$STUB_BEHAVIOUR" = stage-inbox-add ] && mkdir -p "$W/inbox" \
      && printf 'kind: note\nfrom: claude-helper\ncreated: x\n\nnote %s\n' "$me" > "$W/inbox/20260101T00000${me}Z-helper-abcd.md"
    # stage-inbox-close: the session's only work is closing one pending entry, committed
    if [ "$STUB_BEHAVIOUR" = stage-inbox-close ]; then
      e="$(ls "$W/inbox/"*.md | head -1)"; mkdir -p "$W/inbox/done"
      printf 'done: #%s — handled\n' "$me" >> "$e"; mv "$e" "$W/inbox/done/"
    fi
    case "$STUB_BEHAVIOUR" in stage-commit|stage-bookkeeping|stage-inbox-close) git -C "$STUB_MAIN" add -A; git -C "$STUB_MAIN" commit -qm "session $me" ;; esac
    CLAUDE_CODE_SESSION_ID="sid-$me" "$STUB_MAIN/scripts/launch-next-session.sh" testproj --emit --skip-freshness \
      >"$STUB_DIR/launcher-$me.log" 2>&1 || { echo "stub: launcher rc=$? $(cat "$STUB_DIR/launcher-$me.log")" >&2; exit 9; }
    kill -TERM $$ ;;                  # what the turn-end hook does to a session that staged
  quit)      register; exit 0 ;;
  quit-stop) register; edit '.session.ended = {at: $at, door: "stop"}' --arg at "$(now)"; exit 0 ;;
  fail)      register; exit 7 ;;
  noreg)     exit 0 ;;
  old-reg)   register "2020-01-01T00:00:00Z"; exit 0 ;;
  logout)    transcript terminal;  register; exit 0 ;;
  logout-transient) transcript transient; register; exit 0 ;;
  logout-textonly)  transcript textonly;  register; exit 0 ;;
  seq2)      register; bump 2 rolled_over "sid-$me"; exit 0 ;;
  pred-bad)  register; bump 1 abandoned  "sid-$me"; exit 0 ;;
  by-bad)    register; bump 1 rolled_over "sid-other"; exit 0 ;;
  nostage)   register; bump 1 rolled_over ""; exit 0 ;;
  garbage)   register; echo 'not json' > "$REC"; exit 0 ;;
  schema2)   register; jq '.schema = 2' "$REC" > "$REC.new" && mv "$REC.new" "$REC"; exit 0 ;;
  sleep)     : > "$STUB_DIR/transcript-$me.jsonl"; register; sleep "${STUB_SLEEP:-3}"; exit 0 ;;
  sleep-touch) register; t="$STUB_DIR/transcript-$me.jsonl"
             printf '{"message":{"usage":{"input_tokens":%s,"cache_read_input_tokens":0,"cache_creation_input_tokens":0}},"isSidechain":false}\n' \
               "${STUB_TOKENS:-1000}" > "$t"
             n=$(( ${STUB_SLEEP:-3} * 2 )); while [ "$n" -gt 0 ]; do touch "$t"; sleep 0.5; n=$((n-1)); done; exit 0 ;;
esac
EOF
chmod +x "$TMP/stub.sh"
export STUB_MAIN="$MAIN" STUB_DIR="$TMP"

# The seeded record: a migrated item whose session #7 rolled over and staged
# #8 (the stub) before it ended. `chain` is absent: the supervisor opens it.
seed() {   # $1 = staged.by (default sid-7), $2 = launch.mode (default handsoff)
  jq -n --arg cmd "$TMP/stub.sh" --arg by "${1:-sid-7}" --arg mode "${2:-handsoff}" \
    '{schema: 1, seq: 8,
      launch: {launched_at: "2026-09-18T00:00:00Z", by: "session", mode: $mode,
               predecessor: {seq: 7, session_id: "sid-7", registered_at: "2026-09-17T00:00:00Z", disposition: "rolled_over"},
               pending: null},
      session: null,
      staged: {successor: 8, command: $cmd, by: $by}}' > "$REC"
}
reset() {
  rm -f "$LOOPF" "$W/.next-command" "$W/.session-loop.log" "$W/context-budget.env" "$W/handoff.md" "$W/.interactive" \
        "$TMP"/env-* "$TMP"/seen-* "$TMP"/launcher-* "$TMP"/transcript-*
  echo "# launcher START HERE" > "$W/next-session.md"
  git -C "$MAIN" checkout -q -- . 2>/dev/null; git -C "$MAIN" clean -qfd 2>/dev/null
  seed; : > "$NOTED"
  export STUB_BEHAVIOUR=quit; unset STUB_SLEEP STUB_TOKENS
}

# ---------------------------------------------------------------------------
echo "V1: staged — a child that rolls over through the launcher; the chain runs to its cap"
reset; export STUB_BEHAVIOUR=stage
run --max-sessions 2
assert_eq "V1a: exit 0 (cap is a clean end)"              "$RC" "0"
assert_eq "V1b: verdicts staged, staged, cap"             "$(verdicts)" "staged seq=8 staged seq=9 cap seq=10"
assert_eq "V1c: seq advanced 8 -> 10"                     "$(rec .seq)" "10"
assert_eq "V1d: session #10 stays staged for a restart"   "$(rec '.staged.successor')" "10"
assert_eq "V1e: staged.by is the child that staged it"    "$(rec '.staged.by')" "sid-9"
assert_eq "V1f: chain.used counts both sessions"          "$(rec '.chain.used')" "2"
assert_eq "V1g: chain.cap recorded"                       "$(rec '.chain.cap')" "2"
assert_eq "V1h: chain.supervisor cleared at exit"         "$(rec '.chain.supervisor')" "null"
assert_eq "V1i: no close on a cap"                        "$(rec '.chain.closed')" "null"
assert_eq "V1j: the child saw its number and item"        "$(cat "$TMP/env-8")" "project=testproj loop=1 loopproj=testproj"
assert_eq "V1k: staged was consumed before the child ran" "$(jq -r .staged "$TMP/seen-8.json")" "null"
assert_eq "V1l: chain.used was written before the child"  "$(jq -r .chain.used "$TMP/seen-8.json")" "1"
assert_eq "V1m: chain.supervisor named this supervisor"   "$(jq -r '.chain.supervisor | has("pid") and has("pid_start") and has("started_at")' "$TMP/seen-8.json")" "true"
[ ! -f "$LOOPF" ] && [ ! -f "$W/.next-command" ] && [ ! -f "$W/.session-seq.bump.json" ] \
  && ok "V1n: no marker, command file or bump record written (the record is the only state)" || bad "V1n: a retired mirror file was written"

echo "V2: quit_plain — a child that registered and exited 0 with nothing staged"
reset; export STUB_BEHAVIOUR=quit
run --max-sessions 3
assert_eq "V2a: exit 0"                          "$RC" "0"
assert_eq "V2b: verdict quit_plain"              "$(verdicts)" "quit_plain seq=8"
assert_eq "V2c: seq unchanged"                   "$(rec .seq)" "8"
assert_eq "V2d: chain.closed names the session"  "$(rec '.chain.closed.by_seq')" "8"
assert_eq "V2e: chain.closed.reason"             "$(rec '.chain.closed.reason')" "quit_plain"
assert_eq "V2f: chain.used charged"              "$(rec '.chain.used')" "1"
assert_contains "V2g: the notify hook was paged" "$(cat "$NOTED")" "quit_plain"

echo "V2r: --runtime with a command already staged is ignored, and says so (not silently)"
reset; export STUB_BEHAVIOUR=quit
run --max-sessions 1 --runtime codex
assert_eq "V2r1: the staged command still runs (exit 0, quit_plain)" "$RC $(verdicts)" "0 quit_plain seq=8"
assert_contains "V2r2: the ignore is announced, naming the flag and the staged session" "$OUT" "--runtime codex ignored: session #8 is already staged"

echo "V2h: an exported threshold beats the global env file's value in the child (V9d)"
reset; printf 'CONTEXT_DUMB_ZONE_TOKENS=150000\n' >> "$MAIN/context-budget.env"
CONTEXT_DUMB_ZONE_TOKENS=2000 run --max-sessions 1
assert_eq "V2h: the child inherited the exported 2000" "$(cat "$TMP/env-dumb-8" 2>/dev/null)" "2000"

echo "V3: quit_stop — the child closed through the stop door"
reset; export STUB_BEHAVIOUR=quit-stop
run --max-sessions 3
assert_eq "V3a: exit 0"                 "$RC" "0"
assert_eq "V3b: verdict quit_stop"      "$(verdicts)" "quit_stop seq=8"
assert_eq "V3c: chain.closed.reason"    "$(rec '.chain.closed.reason')" "quit_stop"

echo "V4: cap — a start on a spent chain ends without staging or starting anything"
reset; jq '.chain = {supervisor: null, used: 3, cap: 3, closed: null}' "$REC" > "$REC.new" && mv "$REC.new" "$REC"
cp "$REC" "$TMP/before"
run --max-sessions 3
assert_eq "V4a: exit 0"              "$RC" "0"
assert_eq "V4b: verdict cap"         "$(verdicts)" "cap seq=8"
cmp -s "$REC" "$TMP/before" && ok "V4c: the record is byte-identical" || bad "V4c: a refused start wrote the record"
[ -f "$TMP/env-8" ] && bad "V4d: the staged session ran" || ok "V4d: nothing ran"

# ---------------------------------------------------------------------------
echo "B1: rc_nonzero — a child that registered and failed"
reset; export STUB_BEHAVIOUR=fail
run --max-sessions 3
assert_eq "B1a: exit 1"            "$RC" "1"
assert_eq "B1b: reason rc_nonzero" "$(broken)" "rc_nonzero"
assert_eq "B1c: no close"          "$(rec '.chain.closed')" "null"
assert_contains "B1d: the notify hook carries the code" "$(cat "$NOTED")" "rc_nonzero"

echo "B2: logout — a transcript ending in a terminal authentication_failed is not a quit"
reset; export STUB_BEHAVIOUR=logout
run --max-sessions 3
assert_eq "B2a: exit 1"                 "$RC" "1"
assert_eq "B2b: reason logout"          "$(broken)" "logout"
assert_eq "B2c: the slot was refunded"  "$(rec '.chain.used')" "0"
assert_eq "B2d: no close"               "$(rec '.chain.closed')" "null"
reset; export STUB_BEHAVIOUR=logout-transient
run --max-sessions 3
assert_eq "B2e: an auth error the session recovered from is a quit" "$(verdicts)" "quit_plain seq=8"
reset; export STUB_BEHAVIOUR=logout-textonly
run --max-sessions 3
assert_eq "B2f: a session that merely quoted the marker is a quit"  "$(verdicts)" "quit_plain seq=8"

echo "B3: no_own_measurement — a child that never registered, or registered before it started"
reset; export STUB_BEHAVIOUR=noreg
run --max-sessions 3
assert_eq "B3a: exit 1"                       "$RC" "1"
assert_eq "B3b: reason no_own_measurement"    "$(broken)" "no_own_measurement"
reset; export STUB_BEHAVIOUR=old-reg
run --max-sessions 3
assert_eq "B3c: a stale registration is no measurement of its own" "$(broken)" "no_own_measurement"

echo "B4: staged_invalid — every leg of a staging the supervisor cannot trust"
reset; export STUB_BEHAVIOUR=seq2;     run --max-sessions 3
assert_eq "B4a: exit 1"                "$RC" "1"
assert_eq "B4b: leg=seq (delta 2)"     "$(broken)" "staged_invalid leg=seq"
reset; export STUB_BEHAVIOUR=pred-bad; run --max-sessions 3
assert_eq "B4c: leg=predecessor"       "$(broken)" "staged_invalid leg=predecessor"
reset; export STUB_BEHAVIOUR=by-bad;   run --max-sessions 3
assert_eq "B4d: leg=by"                "$(broken)" "staged_invalid leg=by"
reset; export STUB_BEHAVIOUR=nostage;  run --max-sessions 3
assert_eq "B4e: leg=staged (number moved, nothing staged)" "$(broken)" "staged_invalid leg=staged"
reset; export STUB_BEHAVIOUR=stage
"$SL" testproj --max-sessions 3 --min-lifetime 60 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B4f: exit 1 under min-lifetime"  "$RC" "1"
assert_eq "B4g: leg=lifetime"               "$(broken)" "staged_invalid leg=lifetime"

echo "B5/B6: record_unreadable and schema_mismatch after the child"
reset; export STUB_BEHAVIOUR=garbage; run --max-sessions 3
assert_eq "B5a: exit 1"                  "$RC" "1"
assert_eq "B5b: reason record_unreadable" "$(broken)" "record_unreadable"
reset; export STUB_BEHAVIOUR=schema2; run --max-sessions 3
assert_eq "B6a: exit 1"                  "$RC" "1"
assert_eq "B6b: reason schema_mismatch"  "$(broken)" "schema_mismatch"

echo "B7: stall — commits that touch only README, launcher and ledger are not progress"
reset; export STUB_BEHAVIOUR=stage-bookkeeping
"$SL" testproj --max-sessions 5 --min-lifetime 0 --stall-limit 2 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B7a: exit 1"            "$RC" "1"
assert_eq "B7b: reason stall"      "$(broken)" "stall"
assert_eq "B7c: two sessions ran"  "$(verdicts)" "staged seq=8 staged seq=9"
reset; export STUB_BEHAVIOUR=stage-commit
"$SL" testproj --max-sessions 3 --min-lifetime 0 --stall-limit 2 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B7d: a commit outside the three files is progress — chain runs to cap" "$(verdicts)" "staged seq=8 staged seq=9 staged seq=10 cap seq=11"
reset; touch "$W/.interactive"; export STUB_BEHAVIOUR=stage-bookkeeping   # the child stages with mode=interactive
"$SL" testproj --max-sessions 5 --min-lifetime 0 --stall-limit 1 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B7e: no stall verdict in interactive mode" "$(broken)" ""
assert_eq "B7f: the pause with no tty ends the chain, exit 0" "$RC" "0"
assert_eq "B7g: leaving at the pause is not a close"  "$(rec '.chain.closed')" "null"
reset; export STUB_BEHAVIOUR=stage-edit
"$SL" testproj --max-sessions 3 --min-lifetime 0 --stall-limit 2 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B7h: an uncommitted edit in the work directory is progress — chain runs to cap" "$(verdicts)" "staged seq=8 staged seq=9 staged seq=10 cap seq=11"
reset; export STUB_BEHAVIOUR=stage   # rewrites launcher and ledger, commits nothing
"$SL" testproj --max-sessions 5 --min-lifetime 0 --stall-limit 2 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B7i: uncommitted bookkeeping alone is still a stall" "$(broken)" "stall"
reset; seed sid-7 interactive; export STUB_BEHAVIOUR=stage-bookkeeping   # #8 runs interactive, stages a hands-off #9
"$SL" testproj --max-sessions 5 --min-lifetime 0 --stall-limit 1 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B7j: a session is judged by the mode it ran in — interactive #8 is not counted" "$(verdicts)" "staged seq=8 staged seq=9"
assert_eq "B7k: the hands-off #9 is"  "$(broken)" "stall"

echo "B8: the inbox — a helper's entry or closing entries is not progress; the supervisor logs the pending count"
inbox_entry() { mkdir -p "$W/inbox"; printf 'kind: note\nfrom: claude-helper\ncreated: x\n\n%s\n' "$1" > "$W/inbox/$1.md"; }
reset; export STUB_BEHAVIOUR=stage-inbox-add
"$SL" testproj --max-sessions 5 --min-lifetime 0 --stall-limit 2 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B8a: a child that only adds an inbox entry is a stall" "$(broken)" "stall"
assert_eq "B8b: two sessions ran"  "$(verdicts)" "staged seq=8 staged seq=9"
reset; inbox_entry e1; inbox_entry e2; inbox_entry e3; export STUB_BEHAVIOUR=stage-inbox-close
"$SL" testproj --max-sessions 5 --min-lifetime 0 --stall-limit 2 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "B8c: a child that only closes inbox entries (committed) is a stall" "$(broken)" "stall"
assert_eq "B8d: two sessions ran"  "$(verdicts)" "staged seq=8 staged seq=9"
git -C "$MAIN" rm -rqf "work/testproj/inbox" && git -C "$MAIN" commit -qm "drop B8c inbox"   # the stub committed it; later cases start empty
reset; inbox_entry e1; inbox_entry e2; mkdir -p "$W/inbox/done"; inbox_entry e0; mv "$W/inbox/e0.md" "$W/inbox/done/"
: > "$W/inbox/.tmp-half.md"; export STUB_BEHAVIOUR=stage
run --max-sessions 2
assert_eq "B8e: 'inbox pending=' before each child (closed and temp files not counted)" \
  "$(printf '%s\n' "$OUT" | grep -o 'inbox pending=[0-9]*\|starting session #[0-9]*' | tr '\n' ' ' | sed 's/ $//')" \
  "inbox pending=2 starting session #8 inbox pending=2 starting session #9"
assert_contains "B8f: the line is in the log file too" "$(cat "$W/.session-loop.log")" "inbox pending=2"
reset; touch "$W/.interactive"; inbox_entry e1; export STUB_BEHAVIOUR=stage   # the child stages with mode=interactive
run --max-sessions 5
assert_eq "B8g: 'inbox pending=' after the child and before the pause" \
  "$(printf '%s\n' "$OUT" | grep -o 'inbox pending=[0-9]*\|ended rc=\|Press Enter' | tr '\n' ' ' | sed 's/ $//')" \
  "inbox pending=1 ended rc= inbox pending=1 Press Enter"

# ---------------------------------------------------------------------------
echo "R1/R2: a start refuses an unreadable or foreign-schema record"
reset; echo 'not json' > "$REC"; run --max-sessions 3
assert_eq "R1a: exit 4"                    "$RC" "4"
assert_eq "R1b: reason record_unreadable"  "$(refused)" "record_unreadable"
reset; jq '.schema = 2' "$REC" > "$REC.new" && mv "$REC.new" "$REC"; cp "$REC" "$TMP/before"; run --max-sessions 3
assert_eq "R2a: exit 4"                    "$RC" "4"
assert_eq "R2b: reason schema_mismatch"    "$(refused)" "schema_mismatch"
cmp -s "$REC" "$TMP/before" && ok "R2c: record untouched" || bad "R2c: a refused start wrote the record"

echo "R3: chain_closed — a deliberately ended chain stays ended unless reopened"
reset; export STUB_BEHAVIOUR=quit; run --max-sessions 3
assert_eq "R3a: the quit closed the chain"   "$(rec '.chain.closed.reason')" "quit_plain"
run --max-sessions 3
assert_eq "R3b: exit 4"                       "$RC" "4"
assert_eq "R3c: reason chain_closed"          "$(refused)" "chain_closed"
run --max-sessions 3 --reopen
assert_eq "R3d: --reopen starts the chain"    "$RC" "0"
assert_eq "R3e: the dead owner #8 is bootstrapped past; #9 ran and quit" "$(verdicts)" "quit_plain seq=9"

echo "R4: supervisor_live — one supervisor per work item; a stale block is overwritten"
reset; jq --argjson pid "$$" --arg ps "$(ps -o lstart= -p $$ | sed 's/^ *//;s/ *$//')" \
  '.chain = {supervisor: {pid: $pid, pid_start: $ps, started_at: "2026-09-18T00:00:00Z"}, used: 0, cap: 10, closed: null}' \
  "$REC" > "$REC.new" && mv "$REC.new" "$REC"
run --max-sessions 3
assert_eq "R4a: exit 4"                   "$RC" "4"
assert_eq "R4b: reason supervisor_live"   "$(refused)" "supervisor_live"
reset; jq '.chain = {supervisor: {pid: 4194304, pid_start: "never", started_at: "2026-09-18T00:00:00Z"}, used: 0, cap: 10, closed: null}' \
  "$REC" > "$REC.new" && mv "$REC.new" "$REC"
run --max-sessions 3
assert_eq "R4c: a dead supervisor's block does not refuse" "$(verdicts)" "quit_plain seq=8"

echo "R5: relaunch_off — the item's committed ROLLOVER_RELAUNCH=off refuses an unattended chain"
reset; echo 'ROLLOVER_RELAUNCH=off' > "$W/context-budget.env"; cp "$REC" "$TMP/before"
run --max-sessions 3
assert_eq "R5a: exit 4"                 "$RC" "4"
assert_eq "R5b: reason relaunch_off"    "$(refused)" "relaunch_off"
cmp -s "$REC" "$TMP/before" && ok "R5c: record untouched" || bad "R5c: a refused start wrote the record"
run --max-sessions 3 --relaunch-override
assert_eq "R5d: --relaunch-override starts it" "$(verdicts)" "quit_plain seq=8"

echo "R5r: checks_red — a chain does not start on a tree whose fast checks fail"
# A stub run-checks.sh: records its arguments and the session variables it sees,
# then does what $TMP/checks-do says. reset removes it (untracked in $MAIN).
checks_stub() {   # $1 = shell run by the stub before it returns
  printf '%s\n' "$1" > "$TMP/checks-do"; rm -f "$TMP/checks-args" "$TMP/checks-env"
  cat > "$MAIN/scripts/run-checks.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" > "$TMP/checks-args"; env | grep '^WORKSPACE_' > "$TMP/checks-env"
. "$TMP/checks-do"
EOF
}
RED='echo "PASS  test-a.sh  (0s)"; echo "FAIL  test-b.sh  (rc=1, 0s)"; echo "FAIL  check-c.py  (rc=1, 0s)"; exit 1'
reset; checks_stub "$RED"; cp "$REC" "$TMP/before"
WORKSPACE_SESSION_SEQ=3 WORKSPACE_ROOT=/nonexistent run --max-sessions 3
assert_eq "R5r-a: exit 4"               "$RC" "4"
assert_eq "R5r-b: reason checks_red"    "$(refused)" "checks_red"
assert_contains "R5r-c: names the failing checks" "$OUT" "failed=test-b.sh,check-c.py"
assert_contains "R5r-d: names the override" "$OUT" "--checks-override"
cmp -s "$REC" "$TMP/before" && ok "R5r-e: record untouched" || bad "R5r-e: a refused start wrote the record"
assert_eq "R5r-f: the fast checks, whatever tier the unpushed changes give" "$(cat "$TMP/checks-args" 2>/dev/null)" "--fast --all"
assert_eq "R5r-g: the checks do not see the caller's session" "$(cat "$TMP/checks-env" 2>/dev/null)" ""
run --max-sessions 3 --checks-override
assert_eq "R5r-h: --checks-override starts it" "$(verdicts)" "quit_plain seq=8"
reset; checks_stub 'exit 0'; run --max-sessions 3
assert_eq "R5r-i: green checks start it" "$(verdicts)" "quit_plain seq=8"
assert_eq "R5r-j: and they were run" "$(cat "$TMP/checks-args" 2>/dev/null)" "--fast --all"
reset; checks_stub "$RED"; echo 'ROLLOVER_RELAUNCH=off' > "$W/context-budget.env"; run --max-sessions 3
assert_eq "R5r-k: the cheap gates refuse first" "$(refused)" "relaunch_off"
[ ! -e "$TMP/checks-args" ] && ok "R5r-l: and the checks are not run" || bad "R5r-l: the checks ran before a cheap refusal"
# The checks take long enough for a second supervisor to start meanwhile.
reset; sleep 60 & other=$!
checks_stub "jq --argjson p $other --arg s \"\$(ps -o lstart= -p $other | sed 's/^ *//;s/ *\$//')\" '.chain = {supervisor: {pid: \$p, pid_start: \$s}, used: 0, cap: 10, closed: null}' '$REC' > '$REC.new' && mv '$REC.new' '$REC'; exit 0"
run --max-sessions 3
assert_eq "R5r-m: a supervisor that started during the checks refuses this one" "$(refused)" "supervisor_live"
kill "$other" 2>/dev/null; wait "$other" 2>/dev/null
reset; run --max-sessions 3
assert_contains "R5r-n: a workspace without run-checks.sh starts, and says so" "$OUT" "starting without a check of the tree"

echo "R6: an already-spent stage — the staged number has a registered owner — is refused"
reset; jq '.session = {seq: 8, runtime: "claude", session_id: "sid-8", artifact: "/nonexistent", registered_at: "2026-09-18T00:00:00Z", launcher_hash: "x", user: "t", ended: {at: "2026-09-18T01:00:00Z"}}' \
  "$REC" > "$REC.new" && mv "$REC.new" "$REC"
run --max-sessions 3
assert_eq "R6a: exit 4"                            "$RC" "4"
assert_eq "R6b: reason staged_invalid leg=spent"   "$(refused)" "staged_invalid leg=spent"
[ -f "$TMP/env-8" ] && bad "R6c: the spent command was run again" || ok "R6c: nothing ran"
assert_eq "R6d: staged left in place as evidence"  "$(rec '.staged.successor')" "8"

echo "R7: a hand stage from a supervised session with no live supervisor is refused (no_supervisor)"
reset
jq '.session = {seq: 8, runtime: "claude", session_id: "sid-8", registered_at: "2026-09-18T00:00:00Z", launcher_hash: "x", user: "t", ended: null} | .staged = null' \
  "$REC" > "$REC.new" && mv "$REC.new" "$REC"
printf '# Session Handoff — session 8\n' > "$W/handoff.md"
out="$(WORKSPACE_SESSION_LOOP=1 CLAUDE_CODE_SESSION_ID=sid-8 "$LN" testproj --emit --skip-freshness 2>&1 </dev/null)"; rc=$?
assert_eq "R7a: exit 4"                "$rc" "4"
assert_contains "R7b: reason no_supervisor" "$out" "refused reason=no_supervisor"
assert_eq "R7c: nothing staged"        "$(rec '.staged')" "null"

echo "R8: a refused bootstrap stage relays the launcher's code"
reset; jq --argjson pid "$$" --arg ps "$(ps -o lstart= -p $$ | sed 's/^ *//;s/ *$//')" \
  '.session = {seq: 8, runtime: "claude", session_id: "sid-8", pid: $pid, pid_start: $ps, registered_at: "2026-09-18T00:00:00Z", launcher_hash: "x", user: "t", ended: null} | .staged = null' \
  "$REC" > "$REC.new" && mv "$REC.new" "$REC"
run --max-sessions 3
assert_eq "R8a: exit 4"                 "$RC" "4"
assert_eq "R8b: reason owner_live"      "$(refused)" "owner_live"
assert_eq "R8c: chain.supervisor cleared" "$(rec '.chain.supervisor')" "null"

echo "R9: --reopen-only clears chain.closed and starts nothing (for a hand-started --clear rollover)"
reset; export STUB_BEHAVIOUR=quit; run --max-sessions 3
assert_eq "R9a: the quit closed the chain"      "$(rec '.chain.closed.reason')" "quit_plain"
echo 'ROLLOVER_RELAUNCH=off' > "$W/context-budget.env"
run --reopen-only
assert_eq "R9b: exit 0 (even under ROLLOVER_RELAUNCH=off)" "$RC" "0"
assert_eq "R9c: chain.closed cleared"           "$(rec '.chain.closed')" "null"
[ -f "$TMP/env-9" ] && bad "R9d: --reopen-only started the chain" || ok "R9d: --reopen-only did not start the chain"
assert_eq "R9e: no supervisor recorded"         "$(rec '.chain.supervisor')" "null"
cp "$REC" "$TMP/before"; run --reopen-only
assert_eq "R9f: an open chain is a no-op, exit 0" "$RC" "0"
cmp -s "$REC" "$TMP/before" && ok "R9g: record untouched" || bad "R9g: a no-op reopen wrote the record"
rm -f "$W/context-budget.env"

# ---------------------------------------------------------------------------
echo "C1/C2: --reset-cap opens a new budget; refused under a live supervisor"
reset; jq '.chain = {supervisor: null, used: 3, cap: 3, closed: null}' "$REC" > "$REC.new" && mv "$REC.new" "$REC"
run --reset-cap
assert_eq "C1a: exit 0"                  "$RC" "0"
assert_eq "C1b: used reset"              "$(rec '.chain.used')" "0"
[ -f "$TMP/env-8" ] && bad "C1c: --reset-cap started the chain" || ok "C1c: --reset-cap did not start the chain"
run --max-sessions 3
assert_eq "C1d: the next start runs"     "$(verdicts)" "quit_plain seq=8"
reset; jq --argjson pid "$$" --arg ps "$(ps -o lstart= -p $$ | sed 's/^ *//;s/ *$//')" \
  '.chain = {supervisor: {pid: $pid, pid_start: $ps, started_at: "x"}, used: 3, cap: 3, closed: null}' \
  "$REC" > "$REC.new" && mv "$REC.new" "$REC"
run --reset-cap
assert_eq "C2a: exit 4"                  "$RC" "4"
assert_eq "C2b: reason supervisor_live"  "$(refused)" "supervisor_live"
assert_eq "C2c: used untouched"          "$(rec '.chain.used')" "3"

# ---------------------------------------------------------------------------
# A three-node plan for the loop's plan hook: one wave — a work node, a hitl
# node, and the reconcile node that joins them. The smallest plan that can show
# a hitl-only frontier and a done terminal reconcile node.
mkplan() {   # $1 plan status; $2 $3 $4 status of 01-work / 02-ask / 03-reconcile; $5 extra frontmatter line for 02-ask
  local d="$W/plans/01-demo"; rm -rf "$W/plans"; mkdir -p "$d/nodes"
  printf -- '---\nplan: 01-demo\nstatus: %s\n---\n\n# Plan 01\n\n<!-- plan:begin board -->\n<!-- plan:end board -->\n' "$1" > "$d/plan.md"
  mknode() {  # $1 id, $2 status, $3 kind, $4 blocked_by, $5 extra line
    printf -- '---\nid: %s\ntitle: %s\nstatus: %s\nkind: %s\nwave: 1\nblocked_by: %s\ntier: frontier\nsessions: [7]\n%s---\n\n## Goal\n%s\n\n## Log\n' \
      "$1" "$1" "$2" "$3" "$4" "${5:+$5
}" "$1" > "$d/nodes/$1.md"
  }
  mknode 01-work "$2" work '[]'
  mknode 02-ask "$3" hitl '[]' "${5:-}"
  mknode 03-reconcile "$4" reconcile '[01-work, 02-ask]'
  printf '# launcher START HERE\n\n<!-- plan:begin position -->\n<!-- plan:end position -->\n' > "$W/next-session.md"
}

echo "P1: chain.plan — the loop knows its plan, or knows it has none"
reset; run --max-sessions 3
assert_eq "P1a: no plans directory: chain.plan is null"   "$(rec '.chain.plan')" "null"
reset; mkplan open done todo todo; run --max-sessions 3
assert_eq "P1b: the single open plan is bound"            "$(rec '.chain.plan')" "01-demo"
assert_eq "P1c: the chain otherwise runs as before"       "$(verdicts)" "quit_plain seq=8"
reset; mkplan closed done done done; run --max-sessions 3
assert_eq "P1d: no open plan: nothing bound"              "$(rec '.chain.plan')" "null"
reset; mkplan open done todo todo; run --max-sessions 3 --plan 01-demo
assert_eq "P1e: --plan binds the named plan"              "$(rec '.chain.plan')" "01-demo"
reset; mkplan open done todo todo; cp "$REC" "$TMP/before"; run --max-sessions 3 --plan 02-nope
assert_eq "P1f: exit 4"                                   "$RC" "4"
assert_eq "P1g: reason plan_invalid leg=unresolved"       "$(refused)" "plan_invalid leg=unresolved"
cmp -s "$REC" "$TMP/before" && ok "P1h: record untouched" || bad "P1h: a refused start wrote the record"
[ -f "$TMP/env-8" ] && bad "P1i: a session ran" || ok "P1i: nothing ran"
reset; mkplan open done todo todo; cp -R "$W/plans/01-demo" "$W/plans/02-demo"; run --max-sessions 3
assert_eq "P1j: two open plans and no --plan: exit 4"     "$RC" "4"
assert_eq "P1k: reason plan_invalid leg=ambiguous"        "$(refused)" "plan_invalid leg=ambiguous"

echo "P5: a stale chain.plan naming a closed plan rebinds to the one open plan (s18)"
reset; mkplan closed done done done; cp -R "$W/plans/01-demo" "$W/plans/02-demo"
sedi 's/^plan: 01-demo$/plan: 02-demo/; s/^status: closed$/status: open/' "$W/plans/02-demo/plan.md"
sedi 's/^status: done$/status: todo/' "$W/plans/02-demo/nodes/"*.md
jq '.chain = {supervisor: null, used: 0, cap: 3, closed: null, plan: "01-demo"}' "$REC" > "$REC.new" && mv "$REC.new" "$REC"
export STUB_BEHAVIOUR=stage-plan; run --max-sessions 2
assert_eq "P5a: the open plan is bound"                   "$(rec '.chain.plan')" "02-demo"
assert_eq "P5b: no false plan_closed"                     "$(verdicts)" "staged seq=8 staged seq=9 cap seq=10"
assert_contains "P5c: the Position block shows plan 02"   "$(cat "$W/next-session.md")" "Position: plan 02-demo, open"
cp -R "$W/plans/02-demo" "$W/plans/03-demo"; sedi 's/^plan: 02-demo$/plan: 03-demo/' "$W/plans/03-demo/plan.md"
jq '.chain = {supervisor: null, used: 0, cap: 3, closed: null, plan: "01-demo"}' "$REC" > "$REC.new" && mv "$REC.new" "$REC"
run --max-sessions 2
assert_eq "P5d: two open plans besides it: plan_invalid leg=ambiguous" "$(refused)" "plan_invalid leg=ambiguous"
reset; mkplan closed done done done
jq '.chain = {supervisor: null, used: 0, cap: 3, closed: null, plan: "01-demo"}' "$REC" > "$REC.new" && mv "$REC.new" "$REC"
export STUB_BEHAVIOUR=stage-plan; run --max-sessions 2
assert_eq "P5e: no other plan open: the closed plan is unbound" "$(rec '.chain.plan')" "null"
assert_eq "P5f: no false plan_closed"                     "$(verdicts)" "staged seq=8 staged seq=9 cap seq=10"

echo "P2: plan_invalid — a failing sync or check after the child refuses the next session"
reset; mkplan open done todo todo 'check: true'; export STUB_BEHAVIOUR=stage-plan   # hitl-check violation
run --max-sessions 3
assert_eq "P2a: exit 1"                                   "$RC" "1"
assert_eq "P2b: reason plan_invalid leg=check"            "$(broken)" "plan_invalid leg=check"
assert_eq "P2c: session 8 rolled over first"              "$(verdicts)" "staged seq=8"
[ -f "$TMP/env-9" ] && bad "P2d: session 9 ran on a broken plan" || ok "P2d: session 9 did not run"
assert_eq "P2e: the staged command stays for a restart"   "$(rec '.staged.successor')" "9"
assert_eq "P2f: no close"                                 "$(rec '.chain.closed')" "null"
assert_contains "P2g: the notify hook carries the code"   "$(cat "$NOTED")" "plan_invalid"
reset; mkplan open done todo todo; export STUB_BEHAVIOUR=stage-plan
grep -v 'plan:begin board\|plan:end board' "$W/plans/01-demo/plan.md" > "$TMP/pm" && mv "$TMP/pm" "$W/plans/01-demo/plan.md"
run --max-sessions 3
assert_eq "P2h: a sync that cannot write (no markers) refuses too" "$(broken)" "plan_invalid leg=sync"
[ -f "$TMP/env-9" ] && bad "P2i: session 9 ran" || ok "P2i: session 9 did not run"

echo "P3: plan_closed — the terminal reconcile node done and the plan closed ends the chain"
reset; mkplan closed done done done; export STUB_BEHAVIOUR=stage-plan
run --max-sessions 3 --plan 01-demo
assert_eq "P3a: exit 0"                                   "$RC" "0"
assert_eq "P3b: verdicts"                                 "$(verdicts)" "staged seq=8 plan_closed seq=8"
assert_eq "P3c: the chain is closed by the plan"          "$(rec '.chain.closed.reason')" "plan_closed"
[ -f "$TMP/env-9" ] && bad "P3d: session 9 ran" || ok "P3d: session 9 did not run"
assert_contains "P3e: the notify hook carries the verdict" "$(cat "$NOTED")" "plan_closed"
run --max-sessions 3
assert_eq "P3f: a restart is refused chain_closed"        "$(refused)" "chain_closed"
reset; mkplan closed done done dropped; export STUB_BEHAVIOUR=stage-plan
run --max-sessions 2 --plan 01-demo
assert_eq "P3g: closed but the reconcile node not done: not plan_closed" "$(verdicts)" "staged seq=8 staged seq=9 cap seq=10"
reset; mkplan closed done done done; export STUB_BEHAVIOUR=stage   # the closing session's launcher drops the position markers
run --max-sessions 3 --plan 01-demo
assert_eq "P3h: a closed plan is not synced — no markers still ends plan_closed" "$(verdicts)" "staged seq=8 plan_closed seq=8"

echo "P4: a frontier holding only hitl nodes makes the next launch interactive"
reset; mkplan open done todo todo; export STUB_BEHAVIOUR=stage-plan
run --max-sessions 3
assert_eq "P4a: exit 0 — the pause with no tty ends the chain" "$RC" "0"
assert_contains "P4b: the staged verdict carries the mode" "$OUT" "verdict=staged seq=8 successor=9 mode=interactive"
assert_eq "P4c: the record says interactive"              "$(rec '.launch.mode')" "interactive"
[ -f "$TMP/env-9" ] && bad "P4d: session 9 ran without the pause" || ok "P4d: session 9 waited at the pause"
assert_eq "P4e: leaving at the pause is not a close"      "$(rec '.chain.closed')" "null"
assert_contains "P4f: sync rendered the board between children" "$(cat "$W/plans/01-demo/plan.md")" "| 1 | 02-ask | hitl |"
reset; mkplan open done todo todo; export STUB_BEHAVIOUR=stage-plan
SESSION_LOOP_ALARM=900 SESSION_LOOP_KILL_AFTER=14400 run --max-sessions 3
assert_eq "P4i: with a silence limit, still interactive"  "$(rec '.launch.mode')" "interactive"
case "$(rec '.staged.command')" in
  *silent*) bad "P4j: the interactive successor's prompt still names the silence kill" ;;
  *'START\ HERE'*) ok "P4j: the silence-kill sentence is dropped, the prompt kept" ;;
  *) bad "P4j: the staged prompt was damaged: $(rec '.staged.command')" ;;
esac
reset; mkplan open todo todo todo; export STUB_BEHAVIOUR=stage-plan
SESSION_LOOP_ALARM=900 SESSION_LOOP_KILL_AFTER=14400 run --max-sessions 1
assert_contains "P4k: a hands-off successor keeps the sentence" "$(rec '.staged.command')" "silent\\ for\\ 14400s."
reset; mkplan open todo todo todo; export STUB_BEHAVIOUR=stage-plan
run --max-sessions 2
assert_eq "P4g: a work node on the frontier keeps hands-off" "$(verdicts)" "staged seq=8 staged seq=9 cap seq=10"
assert_eq "P4h: the record still says handsoff"           "$(rec '.launch.mode')" "handsoff"

# ---------------------------------------------------------------------------
echo "F1: a fresh work item — no record — the supervisor stages session 1 through the launcher"
# The child is reached through a `claude` shim on PATH: what is under test is
# the command the launcher emits at the bootstrap. The bootstrap call must be
# DIRECT (the launcher's exemption tests its strict parent pid): wrapping it in
# $(...) turns F1 red.
reset; rm -f "$REC" "$W/handoff.md"; export STUB_BEHAVIOUR=stage
env -u CLAUDE_CODE_SESSION_ID -u CODEX_THREAD_ID -u COPILOT_AGENT_SESSION_ID \
  -u VSCODE_TARGET_SESSION_LOG -u OPENCODE_SESSION_ID \
  "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "F1a: exit 0"                          "$RC" "0"
assert_eq "F1b: session 1 ran and rolled over"   "$(verdicts)" "staged seq=1 cap seq=2"
assert_eq "F1c: the bootstrap stage was the supervisor's" "$(jq -r '.launch.by' "$TMP/seen-1.json")" "supervisor"
assert_eq "F1d: seq opened at 1 and advanced"    "$(rec .seq)" "2"

echo "A1-A3: the watchdog reads the record — pages a silent child, kills it past SESSION_LOOP_KILL_AFTER, and never outlives it"
reset; export STUB_BEHAVIOUR=sleep STUB_SLEEP=3
SESSION_LOOP_ALARM=1 SESSION_LOOP_ALARM_MAX=1 \
  "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null
pages() { grep -c 'page=' "$NOTED" | tr -d ' '; }
[ "$(pages)" -ge 1 ] && ok "A1a: the alarm paged" || bad "A1a: the alarm was silent"
[ "$(pages)" -ge 2 ] && ok "A1b: it repeats" || bad "A1b: it fired once"
at_return="$(pages)"; sleep 2
assert_eq "A1c: no page after the supervisor returned" "$(pages)" "$at_return"
reset; export STUB_BEHAVIOUR=sleep STUB_SLEEP=20
t0="$(date +%s)"
SESSION_LOOP_ALARM=1 SESSION_LOOP_KILL_AFTER=1 \
  "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
[ $(( $(date +%s) - t0 )) -lt 15 ] && ok "A2a: the silent child was ended" || bad "A2a: the child ran to its own end"
assert_eq "A2b: a killed child is rc_nonzero"      "$(broken)" "rc_nonzero"
reset; export STUB_BEHAVIOUR=sleep-touch STUB_SLEEP=3   # touches its transcript every 0.5s: age is always under 2
SESSION_LOOP_ALARM=2 SESSION_LOOP_KILL_AFTER=2 \
  "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "A3a: a child still writing its transcript is not killed" "$(verdicts)" "quit_plain seq=8"
[ "$(pages)" -eq 0 ] && ok "A3b: a writing child draws no page" || bad "A3b: a writing child was paged"
grep -q 'is still running' "$W/.session-loop.log" && ok "A3d: the heartbeat reaches the log" || bad "A3d: no heartbeat in the log"
grep -q 'is still running' "$TMP/out" && bad "A3e: the heartbeat printed over the child's terminal" || ok "A3e: the heartbeat stays off the terminal"
reset; export STUB_BEHAVIOUR=sleep-touch STUB_SLEEP=5   # several ticks, nothing staged by the child
SESSION_LOOP_ALARM=1 SESSION_LOOP_KILL_AFTER=0 \
  "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null
assert_eq "A3c: a child that staged nothing never pages staged_alive (the consumed staged block is not re-read stale)" \
  "$(grep -c 'page=staged_alive' "$NOTED" | tr -d ' ')" "0"
echo "A5: interactive mode — silence neither pages nor kills (the human at the keyboard is the stall detector)"
reset; seed sid-7 interactive; export STUB_BEHAVIOUR=sleep STUB_SLEEP=5
SESSION_LOOP_ALARM=1 SESSION_LOOP_ALARM_MAX=1 SESSION_LOOP_KILL_AFTER=1 \
  "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "A5a: an interactive child silent past the limit runs to its own end" "$(verdicts)" "quit_plain seq=8"
assert_eq "A5b: and draws no silent page" "$(grep -c 'page=silent' "$NOTED" | tr -d ' ')" "0"

echo "A6: the silence limit is exported to the child (WORKSPACE_SESSION_KILL_AFTER) only when the watchdog can kill"
reset; export STUB_BEHAVIOUR=quit
SESSION_LOOP_ALARM=900 SESSION_LOOP_KILL_AFTER=14400 \
  "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null
assert_eq "A6a: the child sees the limit" "$(cat "$TMP/env-kill-8" 2>/dev/null)" "14400"
reset; export STUB_BEHAVIOUR=quit
WORKSPACE_SESSION_KILL_AFTER=99 SESSION_LOOP_ALARM=900 SESSION_LOOP_KILL_AFTER=0 \
  "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null
assert_eq "A6b: no kill configured, no limit exported (an inherited value is cleared)" "$(cat "$TMP/env-kill-8" 2>/dev/null)" ""

reset; export STUB_BEHAVIOUR=sleep STUB_SLEEP=1
t0="$(date +%s)"
out="$(SESSION_LOOP_ALARM=20 "$SL" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 2>&1 </dev/null)"
[ $(( $(date +%s) - t0 )) -lt 10 ] && ok "A4: the alarm never holds the caller's pipe after the loop returns" \
  || bad "A4: the caller was held by a leaked alarm sleep"

echo "W1: a supervisor run from a worktree's own copy drives the MAIN checkout's record"
# Every other case runs the main checkout's script. This one runs the copy a
# worktree checks out, from inside the worktree: the record is gitignored, so
# the worktree has none, and a resolver that fell back to SCRIPT_ROOT would
# find no staged session there. The worktree sits outside $MAIN so reset's
# `git clean` leaves it alone.
reset; export STUB_BEHAVIOUR=quit
WT="$TMP/wt-loop"
git -C "$MAIN" worktree add -q --detach "$WT" HEAD
[ -x "$WT/scripts/session-loop.sh" ] && [ ! -e "$WT/work/testproj/session-state.json" ] \
  && ok "W1a: precondition — the worktree has its own supervisor copy and no record" \
  || bad "W1a: precondition — worktree copy missing or a record already there"
(cd "$WT" && "$WT/scripts/session-loop.sh" testproj --max-sessions 1 --min-lifetime 0 --stall-limit 0 \
  >"$TMP/out" 2>&1 </dev/null); RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "W1b: exit 0"                                       "$RC" "0"
assert_eq "W1c: it ran the session staged in the MAIN record" "$(verdicts)" "quit_plain seq=8"
assert_eq "W1d: the MAIN record's chain was charged"          "$(rec '.chain.used')" "1"
assert_eq "W1e: nothing was written into the worktree" \
  "$(git -C "$WT" status --porcelain --ignored -- work scripts | tr -d '\n')" ""
git -C "$MAIN" worktree remove --force "$WT"

echo
echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
