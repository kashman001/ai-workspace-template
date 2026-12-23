#!/usr/bin/env bash
# run-checks: slow
# File: scripts/tests/test-context-budget-registry.sh
# Purpose: Regression tests for context-budget.sh's session verbs on the
#          per-item record (work/<item>/session-state.json, Stage 4 phase 3):
#          register fills `session` and binds to an open launch; release and
#          close merge `ended` only for the owner; close runs the ledger checks.
#          Plus the kept registry behaviours (M13 self-measure, M16 re-pin, the
#          --session-id pin, the process walk, the supervised query, S1).
#          Self-contained: throwaway workspace + fake $HOME in mktemp -d.
set -u
unset WORKSPACE_ROOT   # else the sandbox hooks write to the inherited root
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; TMP="$(cd "$TMP" && pwd -P)"
mkdir -p "$TMP/scripts/lib" "$TMP/work/testproj" "$TMP/home"
cp "$SRC_ROOT/scripts/context-budget.sh" "$TMP/scripts/"
cp "$SRC_ROOT/scripts/lib/session-lib.sh" "$TMP/scripts/lib/"
printf 'CONTEXT_DUMB_ZONE_TOKENS=150000\nCONTEXT_DUMB_ZONE_WARN_TOKENS=120000\n' \
  > "$TMP/context-budget.env"
printf '# launcher\n' > "$TMP/work/testproj/next-session.md"
export HOME="$TMP/home"
cd "$TMP"
CB="$TMP/scripts/context-budget.sh"
REC="$TMP/work/testproj/session-state.json"
SESS="$TMP/.context-budget/sessions"
HF="$TMP/work/testproj/handoff.md"
SLUG="$(pwd | tr '/.' '--')"
PROJ_DIR="$HOME/.claude/projects/$SLUG"; mkdir -p "$PROJ_DIR"
# A process that is live for the whole suite (a seeded owner's pid).
sleep 600 & LIVE_PID=$!
LIVE_START="$(ps -o lstart= -p "$LIVE_PID" | sed 's/^ *//;s/ *$//')"
trap 'kill "$LIVE_PID" 2>/dev/null; wait "$LIVE_PID" 2>/dev/null; rm -rf "$TMP"' EXIT
sleep 0 & DEAD_PID=$!; wait "$DEAD_PID" 2>/dev/null
# Hermetic: the suite may itself run under a supervised session.
unset WORKSPACE_SESSION_PROJECT WORKSPACE_SESSION_SEQ WORKSPACE_SESSION_LOOP_PROJECT

PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); echo "  ok: $1"; }
bad()  { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
assert_absent() { case "$2" in *"$3"*) bad "$1 (unwanted [$3] in [$2])" ;; *) ok "$1" ;; esac; }
assert_same() { cmp -s "$2" "$3" && ok "$1" || bad "$1 (record changed)"; }

mk_transcript() {  # $1=session-id $2=input-tokens
  jq -cn --argjson t "$2" \
    '{message:{usage:{input_tokens:$t,cache_read_input_tokens:0,cache_creation_input_tokens:0}},isSidechain:false}' \
    > "$PROJ_DIR/$1.jsonl"
}
run_as() {  # $1=claude-session-id, rest = context-budget.sh args
  local sid="$1"; shift
  CLAUDE_CODE_SESSION_ID="$sid" "$CB" "$@" --runtime claude
}
rec() { jq -r "$1" "$REC" 2>/dev/null; }
# The suite may run inside a real claude session, where the process walk finds
# a live claude ancestor and records its pid; outside one it records none.
# Owner-liveness cases must not depend on that, so they seed the owner.
seed_owner() {  # $1=sid $2=pid ("" = none) $3=pid_start $4=seq
  jq -n --arg sid "$1" --arg pid "$2" --arg ps "$3" --argjson seq "$4" \
    --arg af "$PROJ_DIR/$1.jsonl" \
    '{schema:1, seq:$seq, launch:{launched_at:"2026-01-01T00:00:00Z", pending:null},
      session:({seq:$seq, runtime:"claude", session_id:$sid, artifact:$af,
                registered_at:"2026-01-01T00:00:00Z", launcher_hash:"", user:"t", ended:null}
               + (if $pid == "" then {} else {pid:($pid|tonumber), pid_start:$ps} end))}' > "$REC"
}
strip_pid() { jq 'del(.session.pid, .session.pid_start)' "$REC" > "$REC.t" && mv "$REC.t" "$REC"; }

echo "T1: two concurrent sessions each measure their own transcript (M13)"
mk_transcript aaa 50000
mk_transcript bbb 90000
run_as aaa register --quiet >/dev/null
run_as bbb register --quiet >/dev/null          # must NOT clobber aaa's registration
out=$(run_as aaa check)
assert_contains "T1a: aaa check binds aaa's transcript" "$out" "artifact=$PROJ_DIR/aaa.jsonl"
assert_contains "T1b: aaa check measures aaa's tokens"  "$out" "tokens=50000"
out=$(run_as bbb check)
assert_contains "T1c: bbb check measures bbb's tokens"  "$out" "tokens=90000"
[ ! -f "$REC" ] && ok "T1d: a project-less register writes no item record" \
                || bad "T1d: record written without a work item"

echo "R1: register --project on a record-less item opens seq and fills session"
rm -f "$REC" "$HF"
err=$(run_as aaa register --project testproj 2>&1 >/dev/null); rc=$?
assert_eq "R1a: measurement exit code" "$rc" "0"
assert_eq "R1b: schema 1"              "$(rec .schema)" "1"
assert_eq "R1c: seq opened at 1 (no ledger)" "$(rec .seq)" "1"
assert_eq "R1d: session.seq"           "$(rec .session.seq)" "1"
assert_eq "R1e: session.runtime"       "$(rec .session.runtime)" "claude"
assert_eq "R1f: session.session_id"    "$(rec .session.session_id)" "aaa"
assert_eq "R1g: session.artifact"      "$(rec .session.artifact)" "$PROJ_DIR/aaa.jsonl"
[ -n "$(rec '.session.registered_at // empty')" ] && ok "R1h: registered_at" || bad "R1h: no registered_at"
[ -n "$(rec '.session.launcher_hash // empty')" ] && ok "R1i: launcher_hash taken from next-session.md" || bad "R1i: no launcher_hash"
[ -n "$(rec '.session.user // empty')" ] && ok "R1j: user" || bad "R1j: no user"
assert_eq "R1k: ended is null"         "$(rec '.session.ended')" "null"
assert_contains "R1l: register says it bound the item" "$err" "bound work/testproj seq=1"
assert_eq "R1m: registry record carries the project" "$(jq -r .project "$SESS/claude-aaa.json")" "testproj"
[ ! -f "$TMP/work/testproj/.active-session" ] && ok "R1n: no .active-session lock written" \
                                              || bad "R1n: .active-session written"
# Cron, systemd, CI and bare containers often leave USER unset.
mkdir -p "$TMP/work/projnu"; mk_transcript nnn 1000
err=$( (unset USER; run_as nnn register --project projnu) 2>&1 >/dev/null); rc=$?
assert_eq "R1o: register with USER unset exits 0" "$rc" "0"
assert_eq "R1p: ... and binds the item" "$(jq -r '.session.session_id' "$TMP/work/projnu/session-state.json" 2>/dev/null)" "nnn"
mkdir -p "$TMP/work/proj2"
printf '# Session Handoff — 6 (2026-09-10): block six\n\nbody\n' > "$TMP/work/proj2/handoff.md"
run_as aaa register --project proj2 --quiet >/dev/null
assert_eq "R1o: a ledger with top block 6 opens seq at 7" \
  "$(jq -r .seq "$TMP/work/proj2/session-state.json")" "7"
assert_eq "R1p: and session.seq follows" \
  "$(jq -r .session.seq "$TMP/work/proj2/session-state.json")" "7"

echo "R2: re-registering the same session keeps seq and refreshes the block"
run_as aaa register --project testproj --quiet >/dev/null
assert_eq "R2a: seq unchanged" "$(rec .seq)" "1"
assert_eq "R2b: still the owner" "$(rec .session.session_id)" "aaa"
# R2c-e (harness audit F8): SessionStart also fires on resume/compact (matcher
# `*`) and re-registers with no binding input. A manual binding survives while
# the item still names this session as its open owner, and only then.
run_as aaa register --quiet >/dev/null
assert_eq "R2c: a bare re-register keeps the manual binding" "$(jq -r '.project // ""' "$SESS/claude-aaa.json")" "testproj"
jq '.session.ended = {at: "2026-01-01T00:00:00Z"}' "$REC" > "$REC.t" && mv "$REC.t" "$REC"
run_as aaa register --quiet >/dev/null
assert_eq "R2d: not after the owner's session ended" "$(jq -r '.project // ""' "$SESS/claude-aaa.json")" ""
run_as aaa register --project testproj --takeover --quiet >/dev/null 2>&1
assert_eq "R2e0: precondition — aaa bound again" "$(jq -r '.project // ""' "$SESS/claude-aaa.json")" "testproj"
mk_transcript bbb 90000
seed_owner bbb "$LIVE_PID" "$LIVE_START" 1
run_as aaa register --quiet >/dev/null
assert_eq "R2e: not after another session took the slot" "$(jq -r '.project // ""' "$SESS/claude-aaa.json")" ""
seed_owner aaa "" "" 1   # restore R2's state for the cases below

echo "R3: a stub successor binds to an open launch through WORKSPACE_SESSION_PROJECT + WORKSPACE_SESSION_SEQ"
jq -n '{schema:1, seq:5, launch:{launched_at:"2026-01-01T00:00:00Z", by:"session", pending:null}, session:null}' > "$REC"
mk_transcript succ 1000
err=$(WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ=5 run_as succ register 2>&1 >/dev/null)
assert_eq "R3a: session filled by the successor" "$(rec .session.session_id)" "succ"
assert_eq "R3b: session.seq is the advanced number" "$(rec .session.seq)" "5"
assert_eq "R3c: seq not advanced by registration" "$(rec .seq)" "5"
assert_contains "R3d: bound via env" "$err" "bound work/testproj seq=5 via=env"
assert_eq "R3e: registry record carries the project" "$(jq -r .project "$SESS/claude-succ.json")" "testproj"
# R3f: the number must match — a stale variable never claims a launch.
jq -n '{schema:1, seq:5, launch:{pending:null}, session:null}' > "$REC"; cp "$REC" "$TMP/before"
mk_transcript stale 1000
err=$(WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ=4 run_as stale register 2>&1 >/dev/null)
assert_same "R3f: seq mismatch leaves the record untouched" "$REC" "$TMP/before"
assert_contains "R3g: and says why" "$err" "not bound"
assert_eq "R3h: registered project-less" "$(jq -r '.project // ""' "$SESS/claude-stale.json")" ""
# R3i: both variables are required.
err=$(WORKSPACE_SESSION_PROJECT=testproj run_as stale register 2>&1 >/dev/null)
assert_same "R3i: project without a number does not bind" "$REC" "$TMP/before"
# R3j: a variable naming no work directory invents nothing.
WORKSPACE_SESSION_PROJECT=nosuchproj WORKSPACE_SESSION_SEQ=1 run_as stale register --quiet >/dev/null
[ ! -e "$TMP/work/nosuchproj" ] && ok "R3j: no work item invented" || bad "R3j: work/nosuchproj created"
# R3k: the record must exist — an env launch always has one (the launcher wrote it).
rm -f "$REC"
err=$(WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ=1 run_as stale register 2>&1 >/dev/null)
[ ! -f "$REC" ] && ok "R3k: env binding never creates a record" || bad "R3k: record created from env"
assert_contains "R3l: says not bound" "$err" "not bound"
# R3m: an env-bound successor nulls launch.pending (binding consumes the launch).
jq -n '{schema:1, seq:6, launch:{pending:{pid:1, pid_start:"x", prompt:"p"}}, session:null}' > "$REC"
WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ=6 run_as succ register --quiet >/dev/null
assert_eq "R3m: launch.pending emptied on bind" "$(rec .launch.pending)" "null"
assert_eq "R3n: the rest of launch survives" "$(rec '.launch | type')" "object"
# R3o: children are excluded by construction — a sub-agent inheriting the pair
# must not take the item.
jq -n '{schema:1, seq:6, launch:{pending:null}, session:null}' > "$REC"; cp "$REC" "$TMP/before"
mk_transcript agent-env 1000
WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ=6 run_as succ register \
  --transcript "$PROJ_DIR/agent-env.jsonl" --parent-session succ --quiet >/dev/null 2>&1
assert_same "R3o: a child leaves the open launch alone" "$REC" "$TMP/before"

echo "R5: a live different owner keeps the slot (owner_live); --takeover overwrites it"
mk_transcript aaa 50000; mk_transcript bbb 90000
seed_owner bbb "$LIVE_PID" "$LIVE_START" 5; cp "$REC" "$TMP/before"
err=$(run_as aaa register --project testproj 2>&1 >/dev/null); rc=$?
assert_eq       "R5a: register still exits with the measurement" "$rc" "0"
assert_contains "R5b: reason=owner_live"    "$err" "reason=owner_live"
assert_contains "R5c: names the owner"      "$err" "owner=claude-bbb"
assert_contains "R5c2: points a helper to the brief" "$err" "scripts/inbox.sh brief testproj"
assert_same     "R5d: record byte-identical" "$REC" "$TMP/before"
assert_eq       "R5e: non-owner registered without the project" \
  "$(jq -r '.project // ""' "$SESS/claude-aaa.json")" ""
err=$(run_as aaa register --project testproj --takeover 2>&1 >/dev/null)
assert_eq       "R5f: --takeover moves the slot" "$(rec .session.session_id)" "aaa"
assert_eq       "R5g: seq kept"                  "$(rec .seq)" "5"
assert_contains "R5h: takeover logged with the loser" "$err" "reason=takeover loser=claude-bbb"

echo "R6: a dead owner is adopted; a pid-less owner falls back to its transcript age"
seed_owner ccc "$DEAD_PID" "Thu Jan  1 00:00:00 2026" 5
err=$(run_as aaa register --project testproj 2>&1 >/dev/null)
assert_eq       "R6a: dead owner adopted"        "$(rec .session.session_id)" "aaa"
assert_eq       "R6b: seq kept"                  "$(rec .seq)" "5"
assert_contains "R6c: reason=adopted with the loser" "$err" "reason=adopted loser=claude-ccc"
# an owner that left through the stop door is complete: the next number is minted
seed_owner ccc "$DEAD_PID" "Thu Jan  1 00:00:00 2026" 5
jq '.session.ended = {at:"2026-01-01T00:00:01Z", door:"stop"}' "$REC" > "$REC.t" && mv "$REC.t" "$REC"
err=$(run_as aaa register --project testproj 2>&1 >/dev/null)
assert_eq       "R6i: stop-door owner -> slot taken"  "$(rec .session.session_id)" "aaa"
assert_eq       "R6j: stop-door owner -> seq minted"  "$(rec .seq)" "6"
assert_contains "R6k: reason=minted with the loser"   "$err" "reason=minted loser=claude-ccc"
# pid-less owner (registered from outside the process tree): transcript age decides.
mk_transcript ddd 1000
run_as ddd register --project testproj --takeover --quiet >/dev/null; strip_pid   # ddd owns, no pid (--takeover: aaa may look live outside a claude session)
cp "$REC" "$TMP/before"
err=$(run_as aaa register --project testproj 2>&1 >/dev/null)
assert_contains "R6d: fresh transcript, no pid -> owner_live" "$err" "reason=owner_live"
assert_same     "R6e: record untouched" "$REC" "$TMP/before"
touch -t 202601010000 "$PROJ_DIR/ddd.jsonl"
err=$(run_as aaa register --project testproj 2>&1 >/dev/null)
assert_contains "R6f: stale transcript, no pid -> adopted" "$err" "reason=adopted"
assert_eq       "R6g: slot moved" "$(rec .session.session_id)" "aaa"
# no pid and no registry record either: unknowable is dead.
seed_owner ghost "" "" 5; rm -f "$SESS/claude-ghost.json"
err=$(run_as aaa register --project testproj 2>&1 >/dev/null)
assert_contains "R6h: unknowable owner is adopted" "$err" "reason=adopted loser=claude-ghost"

echo "R7: release merges ended.at for the owner only"
mk_transcript aaa 50000
run_as aaa register --project testproj --quiet >/dev/null
run_as aaa release --project testproj --quiet; rc=$?
assert_eq "R7a: owner release exits 0" "$rc" "0"
[ -n "$(rec '.session.ended.at // empty')" ] && ok "R7b: ended.at set" || bad "R7b: no ended.at"
assert_eq "R7c: no door from release" "$(rec '.session.ended.door // "none"')" "none"
assert_eq "R7d: owner unchanged" "$(rec .session.session_id)" "aaa"
cp "$REC" "$TMP/before"
mk_transcript zzz 1000
err=$(run_as zzz release --project testproj 2>&1 >/dev/null); rc=$?
assert_eq       "R7e: non-owner release exits 1" "$rc" "1"
assert_same     "R7f: non-owner release changes nothing (cmp)" "$REC" "$TMP/before"
assert_contains "R7g: says not_owner" "$err" "reason=not_owner"
err=$(run_as zzz release 2>&1 >/dev/null); rc=$?
assert_eq       "R7h: no project bound anywhere -> exit 0" "$rc" "0"
assert_contains "R7i: says nothing to release" "$err" "no work item bound"
assert_same     "R7j: still untouched" "$REC" "$TMP/before"
jq '.session.ended = {door:"stop", at:"2026-01-01T00:00:00Z"}' "$REC" > "$REC.t" && mv "$REC.t" "$REC"
run_as aaa release --quiet >/dev/null                     # no --project: from own registry record
assert_eq "R7k: bare release derives the project; door survives the merge" "$(rec .session.ended.door)" "stop"
[ "$(rec .session.ended.at)" != "2026-01-01T00:00:00Z" ] && ok "R7l: ended.at refreshed" || bad "R7l: ended.at not refreshed"
err=$(run_as aaa release --project testproj --takeover 2>&1 >/dev/null); rc=$?
assert_eq "R7m: --takeover is not a release option" "$rc" "3"

echo "R8: close — the stop door runs the ledger checks inline; --check is the dry run"
mk_transcript aaa 50000
rm -f "$HF"
run_as aaa register --project testproj --quiet >/dev/null
assert_eq "R8-setup: seq is 5" "$(rec .seq)" "5"
cp "$REC" "$TMP/before"
err=$(run_as aaa close --project testproj 2>&1 >/dev/null); rc=$?
assert_eq       "R8a: no ledger -> exit 4"           "$rc" "4"
assert_contains "R8b: reason=ledger_shape"           "$err" "reason=ledger_shape"
assert_same     "R8c: record untouched"              "$REC" "$TMP/before"
printf '# Session Handoff — 2026-09-17 (no number here)\n' > "$HF"
err=$(run_as aaa close --project testproj 2>&1 >/dev/null); rc=$?
assert_eq       "R8d: unnumbered top heading -> exit 4" "$rc" "4"
assert_contains "R8e: reason=ledger_shape"           "$err" "reason=ledger_shape"
printf 'prose first\n# Session Handoff — 4 (2026-09-17): wrong block\n' > "$HF"
err=$(run_as aaa close --project testproj 2>&1 >/dev/null); rc=$?
assert_eq       "R8f: wrong block number -> exit 4"  "$rc" "4"
assert_contains "R8g: reason=ledger_seq_mismatch"    "$err" "reason=ledger_seq_mismatch"
assert_contains "R8h: detail carries both numbers"   "$err" "ledger=4 seq=5"
assert_same     "R8i: record untouched"              "$REC" "$TMP/before"
printf '# Session Handoff — 5 (2026-09-17): the right block\n\nbody\n' > "$HF"
mk_transcript zzz 1000
err=$(run_as zzz close --project testproj 2>&1 >/dev/null); rc=$?
assert_eq       "R8j: non-owner close -> exit 4"     "$rc" "4"
assert_contains "R8k: reason=not_owner"              "$err" "reason=not_owner"
assert_same     "R8l: record untouched"              "$REC" "$TMP/before"
out=$(run_as aaa close --project testproj --check 2>/dev/null); rc=$?
assert_eq       "R8m: --check passes"                "$rc" "0"
assert_contains "R8n: says check ok"                 "$out" "close: check ok seq=5"
assert_same     "R8o: --check writes nothing"        "$REC" "$TMP/before"
out=$(LC_ALL=C run_as aaa close --project testproj --check 2>&1); rc=$?
assert_eq       "R8o2: '— N' heading parses in a byte locale (LC_ALL=C)" "$rc" "0"
out=$(run_as aaa close --project testproj 2>/dev/null); rc=$?
assert_eq       "R8p: close passes"                  "$rc" "0"
assert_contains "R8q: says ok"                       "$out" "close: ok seq=5"
assert_eq       "R8r: door=stop"                     "$(rec .session.ended.door)" "stop"
[ -n "$(rec '.session.ended.at // empty')" ] && ok "R8s: ended.at set" || bad "R8s: no ended.at"
assert_eq       "R8t: owner still named"             "$(rec .session.session_id)" "aaa"
printf '# Session Handoff — 2026-09-17 (session #5: hash form)\n' > "$HF"
out=$(run_as aaa close --project testproj --check 2>/dev/null); rc=$?
assert_eq       "R8u: the 'session #N' heading form parses" "$rc" "0"
run_as aaa record --project testproj --check --quiet >/dev/null 2>&1; rc=$?
assert_eq       "R8v: --check with another verb is a usage error" "$rc" "3"
rm -f "$HF"

echo "R9: jq missing — refused with reason=jq_missing before anything is read"
mkdir -p "$TMP/nojq"
for t in bash dirname basename git ps stat date cat ls head tail tr sed grep mkdir rm find mv cmp hostname sleep xargs cut sort uniq wc touch; do
  p="$(command -v "$t" 2>/dev/null)" && ln -sf "$p" "$TMP/nojq/$t"
done
cp "$REC" "$TMP/before"
err=$(PATH="$TMP/nojq" CLAUDE_CODE_SESSION_ID=aaa "$CB" close --project testproj --runtime claude 2>&1 >/dev/null); rc=$?
assert_eq       "R9a: exit 4"            "$rc" "4"
assert_contains "R9b: reason=jq_missing" "$err" "reason=jq_missing"
assert_same     "R9c: record untouched"  "$REC" "$TMP/before"
err=$(PATH="$TMP/nojq" CLAUDE_CODE_SESSION_ID=aaa "$CB" check --runtime claude 2>&1 >/dev/null); rc=$?
assert_eq       "R9d: check refuses too" "$rc" "4"

echo "R10: the retired verbs refuse with a pointer, exit 3"
for v in seq-sync opts-sync rollover-complete; do
  err=$(run_as aaa "$v" --project testproj 2>&1 >/dev/null); rc=$?
  assert_eq       "R10 $v: exit 3" "$rc" "3"
  assert_contains "R10 $v: names the record" "$err" "session-state.json"
done

echo "T5: gemini register — fresh telemetry log means a concurrent session owns it"
mkdir -p "$TMP/.gemini" "$HOME/.gemini/tmp/h0"
printf '{"note":"chat log"}' > "$HOME/.gemini/tmp/h0/logs.json"
printf '{"gen_ai.usage.input_tokens": 42}\n' > "$TMP/.gemini/telemetry.log"   # fresh + non-empty
"$CB" register --runtime gemini --quiet >/dev/null 2>&1
[ -s "$TMP/.gemini/telemetry.log" ] && ok "T5a: fresh telemetry log NOT reset" || bad "T5a: log was reset"
assert_contains "T5b: registered estimate artifact instead" \
  "$(jq -r .artifact "$SESS/gemini-workspace.json")" "logs.json"
touch -t 202601010000 "$TMP/.gemini/telemetry.log"                            # now stale
"$CB" register --runtime gemini --quiet >/dev/null 2>&1
[ ! -s "$TMP/.gemini/telemetry.log" ] && ok "T5c: stale telemetry log reset" || bad "T5c: not reset"

echo "T7: child registration — parent-side, artifact-keyed, parent/depth recorded, no item state"
rm -f "$REC"
mk_transcript aaa 50000
run_as aaa register --project testproj --quiet >/dev/null      # parent, owner
cp "$REC" "$TMP/before"
mk_transcript agent-c1 12000
run_as aaa register --transcript "$PROJ_DIR/agent-c1.jsonl" \
  --parent-session aaa --agent-id c1 --project testproj --quiet >/dev/null 2>&1
REC_C1="$SESS/claude-agent-c1.json"
[ -f "$REC_C1" ] && ok "T7a: record keyed by artifact id, not env sid" \
  || bad "T7a: no record at claude-agent-c1.json"
assert_eq "T7b: parent_session_id recorded" "$(jq -r '.parent_session_id // "none"' "$REC_C1" 2>/dev/null)" "aaa"
assert_eq "T7c: depth = parent depth + 1"   "$(jq -r '.depth // "none"' "$REC_C1" 2>/dev/null)" "1"
assert_eq "T7d: agent_id recorded"          "$(jq -r '.agent_id // "none"' "$REC_C1" 2>/dev/null)" "c1"
assert_eq "T7e: no role field any more"     "$(jq -r 'has("role")' "$REC_C1")" "false"
assert_same "T7f: the item record is the parent's, untouched" "$REC" "$TMP/before"
[ ! -d "$TMP/work/testproj/.agent-locks" ] && ok "T7g: no child lock written" || bad "T7g: .agent-locks written"
err=$(run_as aaa register --transcript "$PROJ_DIR/agent-c1.jsonl" \
  --parent-session ghost --project testproj 2>&1 >/dev/null); rc=$?
[ "$rc" -eq 3 ] && ok "T7h: unregistered parent session dies" || bad "T7h: rc=$rc (want 3)"
assert_eq "T7i: registry record has no role" "$(jq -r 'has("role")' "$SESS/claude-aaa.json")" "false"

echo "G1: register from a git worktree lands the item record in the shared root"
GW="$(mktemp -d)"; GW="$(cd "$GW" && pwd -P)"
trap 'kill "$LIVE_PID" 2>/dev/null; wait "$LIVE_PID" 2>/dev/null; rm -rf "$TMP" "$GW"' EXIT
mkdir -p "$GW/scripts/lib" "$GW/work/testproj"
cp "$SRC_ROOT/scripts/context-budget.sh" "$GW/scripts/"
cp "$SRC_ROOT/scripts/lib/session-lib.sh" "$GW/scripts/lib/"
printf 'CONTEXT_DUMB_ZONE_TOKENS=150000\nCONTEXT_DUMB_ZONE_WARN_TOKENS=120000\n' \
  > "$GW/context-budget.env"
touch "$GW/work/testproj/.gitkeep"
git -C "$GW" init -q -b main
git -C "$GW" -c user.email=t@t -c user.name=t add -A >/dev/null
git -C "$GW" -c user.email=t@t -c user.name=t commit -qm init
git -C "$GW" worktree add -q "$GW/wt" -b wt-branch
cd "$GW/wt"
WSLUG="$(pwd | tr '/.' '--')"
WPROJ_DIR="$HOME/.claude/projects/$WSLUG"; mkdir -p "$WPROJ_DIR"
jq -cn '{message:{usage:{input_tokens:40000,cache_read_input_tokens:0,cache_creation_input_tokens:0}},isSidechain:false}' \
  > "$WPROJ_DIR/ggg.jsonl"
CLAUDE_CODE_SESSION_ID=ggg "$GW/wt/scripts/context-budget.sh" \
  register --project testproj --runtime claude --quiet >/dev/null 2>&1
assert_eq "G1a: item record lands in main-root work/testproj" \
  "$(jq -r '.session.session_id // "none"' "$GW/work/testproj/session-state.json" 2>/dev/null)" "ggg"
[ ! -e "$GW/wt/work/testproj/session-state.json" ] \
  && ok "G1b: no record in the worktree's own checkout" \
  || bad "G1b: record written under the worktree"
[ -f "$GW/.context-budget/sessions/claude-ggg.json" ] \
  && ok "G1c: session record in main-root state dir" \
  || bad "G1c: no record in main-root .context-budget"
[ ! -d "$GW/wt/.context-budget" ] \
  && ok "G1d: no state dir created in the worktree" \
  || bad "G1d: worktree grew its own .context-budget"

echo "G2: record from the worktree appends to the main-root ledger"
CLAUDE_CODE_SESSION_ID=ggg "$GW/wt/scripts/context-budget.sh" \
  record --label "wt-unit" --runtime claude --quiet >/dev/null 2>&1
grep -q "wt-unit" "$GW/.context-budget/context-ledger.jsonl" 2>/dev/null \
  && ok "G2a: ledger line in main root" || bad "G2a: no main-root ledger line"
[ ! -e "$GW/wt/.context-budget/context-ledger.jsonl" ] \
  && ok "G2b: no ledger in the worktree" || bad "G2b: worktree ledger written"

echo "G3: legacy work/context-decay ledger is folded into .context-budget (M19)"
mkdir -p "$GW/work/context-decay"
printf '%s\n' '{"ts":"old","session":"legacy.jsonl","tokens":1,"threshold":150000,"label":"legacy-line"}' \
  > "$GW/work/context-decay/context-ledger.jsonl"
CLAUDE_CODE_SESSION_ID=ggg "$GW/wt/scripts/context-budget.sh" \
  record --label "post-migrate" --runtime claude --quiet >/dev/null 2>&1
grep -q "legacy-line" "$GW/.context-budget/context-ledger.jsonl" 2>/dev/null \
  && ok "G3a: legacy lines folded into the new ledger" \
  || bad "G3a: legacy ledger lines lost"
[ ! -e "$GW/work/context-decay/context-ledger.jsonl" ] \
  && ok "G3b: legacy ledger file removed" || bad "G3b: legacy ledger file remains"
grep -q "post-migrate" "$GW/.context-budget/context-ledger.jsonl" 2>/dev/null \
  && ok "G3c: new records append after migration" || bad "G3c: post-migration record missing"
CLAUDE_CODE_SESSION_ID=ggg "$GW/wt/scripts/context-budget.sh" \
  release --project testproj --runtime claude --quiet >/dev/null 2>&1
[ -n "$(jq -r '.session.ended.at // empty' "$GW/work/testproj/session-state.json")" ] \
  && ok "G3d: release from the worktree ended the main-root record" || bad "G3d: no ended.at"
cd "$TMP"

echo "T16: explicit env override beats context-budget.env (L18)"
printf 'CONTEXT_LOCK_STALE_SECS=10800\n' >> "$TMP/context-budget.env"
rm -f "$REC"
mk_transcript aaa 50000; mk_transcript bbb 90000
run_as aaa register --project testproj --quiet >/dev/null; strip_pid   # transcript-age fallback
touch -t 202601010000 "$PROJ_DIR/aaa.jsonl"   # hours-stale under the env file's 10800
CONTEXT_LOCK_STALE_SECS=999999999 CLAUDE_CODE_SESSION_ID=bbb \
  "$CB" register --project testproj --runtime claude --quiet >/dev/null 2>&1
assert_eq "T16a: huge explicit stale-secs keeps the owner live — slot not taken" \
  "$(rec .session.session_id)" "aaa"

echo "T20: supervised — the record's chain.supervisor block (C1)"
sup_block() {  # $1 = pid; merges a chain.supervisor block naming it into the record
  local ps; ps="$(ps -o lstart= -p "$1" 2>/dev/null | sed 's/^ *//;s/ *$//')"
  [ -f "$REC" ] || echo '{"schema":1}' > "$REC"
  jq --argjson pid "$1" --arg ps "$ps" \
    '.chain.supervisor = {pid:$pid, pid_start:$ps, started_at:"2026-01-01T00:00:00Z"}' "$REC" > "$REC.t" && mv "$REC.t" "$REC"
}
rm -f "$REC"
out=$(run_as aaa supervised --project testproj 2>/dev/null); rc=$?
assert_eq "T20a: unsupervised line" "$out" "unsupervised"
assert_eq "T20a: unsupervised rc"   "$rc"  "1"
sup_block "$$"
out=$(run_as aaa supervised --project testproj 2>/dev/null); rc=$?
assert_eq "T20b: supervised rc" "$rc" "0"
case "$out" in "supervised pid=$$ project=testproj started_at="*) ok "T20b: supervised line" ;;
               *) bad "T20b: supervised line was: $out" ;; esac
sup_block "$DEAD_PID"
out=$(run_as aaa supervised --project testproj 2>/dev/null); rc=$?
assert_eq "T20c: ambiguous rc" "$rc" "2"
case "$out" in ambiguous*) ok "T20c: ambiguous line" ;; *) bad "T20c: line was: $out" ;; esac
assert_eq "T20c: stale block NOT cleared" "$(rec .chain.supervisor.pid)" "$DEAD_PID"
# A pid this process may not signal (EPERM — pid 1 here, the supervisor inside
# Codex's sandbox live) exists: say it cannot be checked, never "not alive".
sup_block 1
out=$(run_as aaa supervised --project testproj 2>/dev/null); rc=$?
assert_eq "T20g: unprobeable pid rc" "$rc" "2"
case "$out" in *"cannot be checked from here"*) ok "T20g: unprobeable line" ;; *) bad "T20g: line was: $out" ;; esac
rm -f "$REC"
out=$(WORKSPACE_SESSION_LOOP_PROJECT=testproj run_as aaa supervised --project testproj 2>/dev/null); rc=$?
assert_eq "T20d: env-only ambiguous rc" "$rc" "2"
out=$(run_as aaa supervised --project testproj --quiet 2>/dev/null); rc=$?
assert_eq "T20e: quiet is silent" "$out" ""
assert_eq "T20e: quiet rc"        "$rc"  "1"
run_as aaa supervised >/dev/null 2>&1; rc=$?
assert_eq "T20f: missing --project errors" "$rc" "3"

echo "T22: record refreshes the session record's mtime (7-day purge liveness, R9)"
mk_transcript aaa 50000
run_as aaa register --quiet >/dev/null
touch -t 202001010000 "$SESS/claude-aaa.json"      # back-date: looks >7 days dead
run_as aaa record --label "r9-liveness" --quiet >/dev/null 2>&1
mt=$(stat -f%m "$SESS/claude-aaa.json" 2>/dev/null || stat -c%Y "$SESS/claude-aaa.json" 2>/dev/null)
age=$(( $(date +%s) - mt ))
[ "$age" -lt 600 ] && ok "T22a: record refreshed session record mtime (age=${age}s)" \
  || bad "T22a: session record mtime not refreshed by record (age=${age}s)"

echo "M16: relocated transcript (EnterWorktree) — re-pin + liveness survive"
WTPROJ="$HOME/.claude/projects/wt-slug--claude-worktrees-m16"
mkdir -p "$WTPROJ"
rm -f "$REC"
mk_transcript aaa 50000
run_as aaa register --quiet >/dev/null
mv "$PROJ_DIR/aaa.jsonl" "$WTPROJ/aaa.jsonl"
out=$(run_as aaa record --label m16-a 2>/dev/null)
assert_contains "M16a: record binds the moved transcript" "$out" "artifact=$WTPROJ/aaa.jsonl"
assert_eq "M16b: registry record re-pinned to the new path" \
  "$(jq -r .artifact "$SESS/claude-aaa.json")" "$WTPROJ/aaa.jsonl"
mk_transcript aaa 50000                              # stale copy at the old path
touch -t 202601010000 "$PROJ_DIR/aaa.jsonl"
jq -cn '{message:{usage:{input_tokens:60000,cache_read_input_tokens:0,cache_creation_input_tokens:0}},isSidechain:false}' \
  > "$WTPROJ/aaa.jsonl"                              # live relocated transcript, fresher
jq --arg af "$PROJ_DIR/aaa.jsonl" '.artifact = $af' "$SESS/claude-aaa.json" \
  > "$SESS/tmp.json" && mv "$SESS/tmp.json" "$SESS/claude-aaa.json"   # pinned at old path
out=$(run_as aaa record --label m16-c 2>/dev/null)
assert_contains "M16c: freshest match beats the stale pinned copy" "$out" "tokens=60000"
assert_eq "M16d: record re-pinned off the stale copy" \
  "$(jq -r .artifact "$SESS/claude-aaa.json")" "$WTPROJ/aaa.jsonl"
rm -f "$PROJ_DIR/aaa.jsonl"
# Other-side liveness (pid-less owner): a relocated, fresh transcript still reads live.
rm -f "$REC" "$WTPROJ/aaa.jsonl"
mk_transcript aaa 50000; mk_transcript bbb 90000
run_as aaa register --project testproj --quiet >/dev/null; strip_pid
mv "$PROJ_DIR/aaa.jsonl" "$WTPROJ/aaa.jsonl"                # relocated; still fresh
err=$(run_as bbb register --project testproj 2>&1 >/dev/null)
assert_eq "M16e: relocated live owner keeps the slot" "$(rec .session.session_id)" "aaa"
assert_contains "M16f: challenger sees owner_live" "$err" "reason=owner_live"
run_as aaa register --project testproj --quiet >/dev/null
assert_eq "M16h: register re-discovers the relocated transcript" \
  "$(jq -r .session.artifact "$REC")" "$WTPROJ/aaa.jsonl"
strip_pid
touch -t 202601010000 "$WTPROJ/aaa.jsonl"
run_as bbb register --project testproj --quiet >/dev/null
assert_eq "M16i: genuinely stale relocated owner is adopted" "$(rec .session.session_id)" "bbb"
rm -rf "$WTPROJ"

echo "P: D8/R2.10 — the session block names a PROCESS, not only a transcript"
mkdir -p "$TMP/bin" "$TMP/fake"
ln -sf "$(command -v bash)" "$TMP/bin/claude"
ln -sf "$(command -v bash)" "$TMP/bin/copilot-vscode"
export TMP CB REC
cat > "$TMP/fake/session-loop.sh" <<'EOS'
#!/usr/bin/env bash
echo $$ > "$TMP/sup.pid"
"$TMP/bin/$FAKE_RT" -c 'echo $$ > "$TMP/rt.pid"; ps -o lstart= -p $$ | sed "s/^ *//;s/ *$//" > "$TMP/rt.start"; "$CB" register --project testproj --runtime "$FAKE_RT" --quiet >/dev/null 2>&1; :'
EOS
chmod +x "$TMP/fake/session-loop.sh"

echo "P1: ancestry walk — the block names the runtime process and its supervisor"
rm -f "$REC" "$TMP/sup.pid" "$TMP/rt.pid"
mk_transcript ppp 40000
FAKE_RT=claude CLAUDE_CODE_SESSION_ID=ppp env FAKE_RT=claude bash "$TMP/fake/session-loop.sh"
assert_eq "P1a: session.pid is the runtime process, not the hook shell" \
  "$(rec '.session.pid // "none"')" "$(cat "$TMP/rt.pid" 2>/dev/null || echo none)"
assert_eq "P1b: registry record supervisor_pid is the runtime's parent" \
  "$(jq -r '.supervisor_pid // "none"' "$SESS/claude-ppp.json" 2>/dev/null)" "$(cat "$TMP/sup.pid" 2>/dev/null || echo none)"
assert_eq "P1c: pid_start recorded beside the pid" \
  "$(rec '.session.pid_start // "none"')" "$(cat "$TMP/rt.start" 2>/dev/null || echo none)"
assert_eq "P1d: the registry record carries the same pid" \
  "$(jq -r '.pid // "none"' "$SESS/claude-ppp.json" 2>/dev/null)" "$(cat "$TMP/rt.pid" 2>/dev/null || echo none)"

echo "P1n: a runtime nested under a same-named process (codex 0.169: TUI -> codex app-server -> hook) names the OUTER one"
mkdir -p "$TMP/fake/nested"; cat > "$TMP/fake/nested/session-loop.sh" <<'EOS'
#!/usr/bin/env bash
echo $$ > "$TMP/sup.pid"
"$TMP/bin/$FAKE_RT" -c 'echo $$ > "$TMP/rt.pid"; "$TMP/bin/$FAKE_RT" -c "echo \$\$ > \"$TMP/inner.pid\"; \"$CB\" register --project testproj --runtime $FAKE_RT --quiet >/dev/null 2>&1; :" app-server; :'
EOS
chmod +x "$TMP/fake/nested/session-loop.sh"
rm -f "$REC" "$TMP/sup.pid" "$TMP/rt.pid" "$TMP/inner.pid"
FAKE_RT=claude CLAUDE_CODE_SESSION_ID=ppp env FAKE_RT=claude bash "$TMP/fake/nested/session-loop.sh"
assert_eq "P1n-a: session.pid is the outer runtime (the one the supervisor waits on), not the inner same-named child" \
  "$(rec '.session.pid // "none"')" "$(cat "$TMP/rt.pid" 2>/dev/null || echo none)"
assert_eq "P1n-b: supervisor still found as the outer runtime's parent" \
  "$(jq -r '.supervisor_pid // "none"' "$SESS/claude-ppp.json" 2>/dev/null)" "$(cat "$TMP/sup.pid" 2>/dev/null || echo none)"

echo "P1m: a genuinely nested session (same runtime, not an app-server) names ITSELF, never its parent"
mkdir -p "$TMP/fake/nested2"; cat > "$TMP/fake/nested2/session-loop.sh" <<'EOS'
#!/usr/bin/env bash
"$TMP/bin/$FAKE_RT" -c 'echo $$ > "$TMP/rt.pid"; "$TMP/bin/$FAKE_RT" -c "echo \$\$ > \"$TMP/inner.pid\"; \"$CB\" register --project testproj --runtime $FAKE_RT --quiet >/dev/null 2>&1; :"; :'
EOS
chmod +x "$TMP/fake/nested2/session-loop.sh"
rm -f "$REC" "$TMP/rt.pid" "$TMP/inner.pid"
FAKE_RT=claude CLAUDE_CODE_SESSION_ID=ppp env FAKE_RT=claude bash "$TMP/fake/nested2/session-loop.sh"
assert_eq "P1m: session.pid is the inner session, not the outer one it would SIGTERM" \
  "$(rec '.session.pid // "none"')" "$(cat "$TMP/inner.pid" 2>/dev/null || echo none)"

echo "P5: the same process under a new session id adopts the slot (/clear)"
mk_transcript qqq 1000
cat > "$TMP/fake/clear.sh" <<'EOS'
#!/usr/bin/env bash
"$TMP/bin/claude" -c 'CLAUDE_CODE_SESSION_ID=ppp "$CB" register --project testproj --runtime claude --quiet >/dev/null 2>&1; CLAUDE_CODE_SESSION_ID=qqq "$CB" register --project testproj --runtime claude 2>"$TMP/p5.err" >/dev/null; :'
EOS
chmod +x "$TMP/fake/clear.sh"; rm -f "$REC"
bash "$TMP/fake/clear.sh"
assert_eq       "P5a: qqq adopted the slot" "$(rec .session.session_id)" "qqq"
assert_contains "P5b: reason=adopted names ppp" "$(cat "$TMP/p5.err")" "reason=adopted loser=claude-ppp"

echo "P6: an in-place restart binds through a matching launch.pending pid"
cat > "$TMP/fake/pending.sh" <<'EOS'
#!/usr/bin/env bash
"$TMP/bin/claude" -c 'st="$(ps -o lstart= -p $$ | sed "s/^ *//;s/ *$//")"
jq -n --argjson pid $$ --arg st "$st" "{schema:1, seq:8, launch:{launched_at:\"x\", pending:{pid:\$pid, pid_start:\$st, prompt:\"seed\"}}, session:null}" > "$REC"
CLAUDE_CODE_SESSION_ID=rrr "$CB" register --runtime claude 2>"$TMP/p6.err" >"$TMP/p6.out"; :'
EOS
chmod +x "$TMP/fake/pending.sh"
mk_transcript rrr 1000
bash "$TMP/fake/pending.sh"
assert_eq       "P6a: bound to the pending launch" "$(rec .session.session_id)" "rrr"
assert_eq       "P6b: session.seq is the record's seq" "$(rec .session.seq)" "8"
assert_eq       "P6c: launch.pending emptied" "$(rec .launch.pending)" "null"
assert_contains "P6d: bound via pending" "$(cat "$TMP/p6.err")" "via=pending"
assert_eq       "P6e: registry record carries the project" "$(jq -r .project "$SESS/claude-rrr.json")" "testproj"
assert_contains "P6f: the pending prompt is printed on stdout (the /clear seed, SessionStart hook stdout -> context)" "$(cat "$TMP/p6.out")" "seed"
jq -n '{schema:1, seq:8, launch:{launched_at:"x", pending:{pid:1, pid_start:"x", prompt:"seed"}}, session:null}' > "$REC"
out=$(run_as sss register --project testproj 2>/dev/null)
assert_absent   "P6g: a --project bind prints no prompt" "$out" "seed"

echo "P2: no runtime ancestor — degrade to no pid, never to a wrong one"
rm -f "$REC"
: > "$TMP/gemini-telemetry.log"
"$CB" register --runtime gemini --project testproj --quiet >/dev/null 2>&1
assert_eq "P2a: record written" "$(rec .session.runtime)" "gemini"
assert_eq "P2b: no pid invented from the nearest ancestor" "$(rec '.session | has("pid")')" "false"
assert_eq "P2c: no supervisor invented either" "$(jq -r 'has("supervisor_pid")' "$SESS/gemini-workspace.json")" "false"

echo "P3: the walk matches argv[0], so a runtime named only in an argument is not adopted"
rm -f "$REC"
bash -c '"$CB" register --runtime gemini --project testproj --quiet >/dev/null 2>&1 # gemini
:'
assert_eq "P3a: a mention in the argv tail resolves no pid" "$(rec '.session | has("pid")')" "false"

echo "P4: copilot-vscode has no process an operator may be told to end"
rm -f "$REC" "$TMP/sup.pid" "$TMP/rt.pid"
VSCODE_TARGET_SESSION_LOG="$TMP/copilot.log"; : > "$VSCODE_TARGET_SESSION_LOG"
export VSCODE_TARGET_SESSION_LOG
env FAKE_RT=copilot-vscode bash "$TMP/fake/session-loop.sh"
if [ -f "$REC" ] && [ "$(rec .session.runtime)" = "copilot-vscode" ]; then
  assert_eq "P4a: no pid recorded for copilot-vscode" "$(rec '.session | has("pid")')" "false"
else
  ok "P4a: copilot-vscode did not register in this fixture — no pid to record either way"
fi
unset VSCODE_TARGET_SESSION_LOG
rm -f "$REC"

echo "S1: P1' — record/register name an unstaged successor under a supervisor (B1)"
rm -f "$REC"
s1_supervisor() { sup_block "$$"; }
s1_edit() { jq "$1" "$REC" > "$REC.t" && mv "$REC.t" "$REC"; }
mk_transcript s1ok   50000
mk_transcript s1warn 125000
mk_transcript s1stop 155000
s1_supervisor
err=$(run_as s1ok record --project testproj --label s1a 2>&1 >/dev/null)
assert_eq "S1a: below WARN, silent" "$err" ""
err=$(run_as s1warn record --project testproj --label s1b 2>&1 >/dev/null)
assert_contains "S1b: WARN names the unstaged successor" "$err" "successor: NOT STAGED"
assert_contains "S1b2: it gives the staging command" "$err" "launch-next-session.sh testproj --emit"
assert_contains "S1b3: it names quitting as a correct ending" "$err" "to end it:"
run_as s1warn record --project testproj --label s1c >/dev/null 2>&1; rc=$?
assert_eq "S1c: WARN still exits 1" "$rc" "1"
run_as s1stop record --project testproj --label s1c2 >/dev/null 2>&1; rc=$?
assert_eq "S1c2: STOP still exits 2" "$rc" "2"
out=$(run_as s1stop record --project testproj --label s1d 2>/dev/null)
assert_eq "S1d: stdout is still a single line" "$(printf '%s' "$out" | wc -l | tr -d ' ')" "0"
assert_contains "S1d2: stdout is the status line" "$out" "status=STOP"
s1_edit '.staged = {successor: 9, command: "claude -p next", by: "s1stop"}'
err=$(run_as s1stop record --project testproj --label s1e 2>&1 >/dev/null)
assert_eq "S1e: a staged successor (the record's staged block) silences it" "$err" ""
s1_edit '.staged = null | .chain.supervisor = null'
err=$(run_as s1stop record --project testproj --label s1f 2>&1 >/dev/null)
assert_eq "S1f: unsupervised, silent" "$err" ""
sup_block "$DEAD_PID"
err=$(run_as s1stop record --project testproj --label s1g 2>&1 >/dev/null)
assert_eq "S1g: ambiguous supervision, silent" "$err" ""
s1_supervisor
err=$(run_as s1stop record --label s1h 2>&1 >/dev/null)
assert_eq "S1h: no project, silent" "$err" ""
rm -f "$REC"
run_as s1stop register --project testproj --quiet >/dev/null 2>&1
s1_supervisor
err=$(run_as s1stop record --label s1i 2>&1 >/dev/null)
assert_contains "S1i: bare record resolves its own project" "$err" "successor: NOT STAGED"
s1_edit '.session = null'
err=$(WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ="$(rec .seq)" run_as s1stop register --project testproj 2>&1 >/dev/null)
assert_contains "S1j: register speaks" "$err" "successor: NOT STAGED"
err=$(run_as s1stop record --project testproj --label s1k --quiet 2>&1 >/dev/null)
assert_eq "S1k: --quiet suppresses it" "$err" ""
err=$(run_as s1stop check --project testproj 2>&1 >/dev/null)
assert_eq "S1l: check does not speak" "$err" ""
mk_transcript s1child 155000
err=$(run_as s1stop register --transcript "$PROJ_DIR/s1child.jsonl" \
        --parent-session s1stop --project testproj 2>&1 >/dev/null)
assert_absent "S1m: a child says nothing about the chain" "$err" "successor: NOT STAGED"
rm -f "$REC"

echo "S7: ownership gate — no change of owner while the supervisor is live"
mk_transcript s7h 50000; mk_transcript s7o 50000
s7_seed() {  # $1 = jq edit on a seq-3 record, then a live supervisor block
  seed_owner s7o "" "" 3; jq "$1" "$REC" > "$REC.t" && mv "$REC.t" "$REC"; sup_block "$$"
  cp "$REC" "$TMP/before"
}
s7_seed '.session = null'
err=$(run_as s7h register --project testproj 2>&1 >/dev/null)
assert_same "S7a: live supervisor + session null + no env pair — record unchanged" "$REC" "$TMP/before"
assert_contains "S7a2: refusal names reason=supervised" "$err" "register: reason=supervised"
assert_contains "S7a3: it points to the helper brief" "$err" "scripts/inbox.sh brief testproj"
assert_contains "S7a4: it says how to take over" "$err" "stop the supervisor first"
assert_absent "S7a5: nothing claims a binding" "$err" "register: bound"
assert_eq "S7a6: registry record owns no project" "$(jq -r .project "$SESS/claude-s7h.json")" ""
s7_seed '.session = null'
WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ=3 run_as s7h register --quiet >/dev/null 2>&1
assert_eq "S7b: matching env pair (supervisor's child) fills the slot" "$(rec .session.session_id)" "s7h"
s7_seed '.session = null'
WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ=3 run_as s7h register --project testproj --quiet >/dev/null 2>&1
assert_eq "S7b2: --project plus the matching env pair also fills" "$(rec .session.session_id)" "s7h"
s7_seed '.session = null'
WORKSPACE_SESSION_PROJECT=other WORKSPACE_SESSION_SEQ=3 run_as s7h register --project testproj --quiet >/dev/null 2>&1
assert_same "S7b3: an env pair naming another item does not pass the gate" "$REC" "$TMP/before"
s7_seed ".session.pid = $DEAD_PID | .session.pid_start = \"x\""
run_as s7h register --project testproj --quiet >/dev/null 2>&1
assert_same "S7c: dead owner + live supervisor — not adopted" "$REC" "$TMP/before"
s7_seed ".session.pid = $DEAD_PID | .session.pid_start = \"x\" | .session.ended = {door:\"stop\"}"
run_as s7h register --project testproj --quiet >/dev/null 2>&1
assert_same "S7c2: stop-door owner + live supervisor — nothing minted" "$REC" "$TMP/before"
s7_seed ".session.pid = $LIVE_PID | .session.pid_start = \"$LIVE_START\""
err=$(run_as s7h register --project testproj --takeover 2>&1 >/dev/null)
assert_same "S7d: --takeover + live supervisor — not taken over" "$REC" "$TMP/before"
assert_contains "S7d2: with reason=supervised" "$err" "reason=supervised"
s7_seed ".session.pid = $LIVE_PID | .session.pid_start = \"$LIVE_START\""
err=$(run_as s7h register --project testproj 2>&1 >/dev/null)
assert_same "S7d3: live owner + live supervisor, no --takeover — record unchanged" "$REC" "$TMP/before"
assert_contains "S7d4: refusal names reason=supervised, not owner_live" "$err" "register: reason=supervised"
assert_absent "S7d5: it does not suggest --takeover as the override" "$err" "--takeover to override"
s7_seed '.'
run_as s7o register --project testproj --quiet >/dev/null 2>&1
assert_eq "S7e: owner refresh under a live supervisor still binds" "$(rec .session.session_id)" "s7o"
assert_eq "S7e2: and re-stamps its session block" "$(rec .session.registered_at | grep -c 2026-01-01)" "0"
rm -f "$REC"

echo "N1: --session-id — a read-only pin so check measures a NAMED session (Q3)"
CB_STATE="$TMP/.context-budget"
snap_state() {
  find "$CB_STATE" -type f 2>/dev/null | sort | while read -r f; do
    printf '%s %s %s\n' "$f" \
      "$(stat -f%m "$f" 2>/dev/null || stat -c%Y "$f" 2>/dev/null)" "$(cksum < "$f")"
  done
}
mk_transcript pin-live 155000
run_as pin-live register --quiet >/dev/null 2>&1
mk_transcript pin-asker 1000
run_as pin-asker register --quiet >/dev/null 2>&1
out=$(run_as pin-asker check --session-id pin-live); rc=$?
assert_contains "N1a: the pin measures the named session, not the caller" "$out" "tokens=155000"
assert_contains "N1b: and names the pinned session's artifact" "$out" "artifact=$PROJ_DIR/pin-live.jsonl"
assert_eq "N1c: the exit code is the pinned session's status (STOP)" "$rc" "2"
printf '{"last_token_usage":{"total_tokens":4242}}\n' > "$TMP/home/codex-pin.jsonl"
jq -n --arg af "$TMP/home/codex-pin.jsonl" \
  '{runtime:"codex", session_id:"pin-codex", artifact:$af}' \
  > "$CB_STATE/sessions/codex-pin-codex.json"
out=$(CLAUDE_CODE_SESSION_ID=pin-asker "$CB" check --session-id pin-codex)
assert_contains "N1d: runtime comes from the registry, not the caller's env" "$out" "runtime=codex"
assert_contains "N1e: and the pinned codex session is measured" "$out" "tokens=4242"
before="$(snap_state)"
run_as pin-asker check --session-id pin-live >/dev/null 2>&1
assert_eq "N1f: the pin writes nothing — no re-pin, no record, no ledger" "$(snap_state)" "$before"
err=$(run_as pin-asker check --session-id no-such-session 2>&1 >/dev/null); rc=$?
assert_eq "N1g: an unregistered id is refused, not guessed around" "$rc" "3"
assert_contains "N1h: the refusal names the id it could not find" "$err" "no-such-session"
err=$(run_as pin-asker release --session-id pin-live 2>&1 >/dev/null); rc=$?
assert_eq "N1i: release refuses the pin (record is allowed since node 10, B2f)" "$rc" "3"
assert_contains "N1j: and says the pin is for check and record" "$err" "check and record"
err=$(run_as pin-asker register --session-id pin-live --quiet 2>&1 >/dev/null); rc=$?
assert_eq "N1k: register refuses the pin" "$rc" "3"
err=$(run_as pin-asker check --session-id pin-live \
        --transcript "$PROJ_DIR/pin-asker.jsonl" 2>&1 >/dev/null); rc=$?
assert_eq "N1l: --session-id with --transcript is refused" "$rc" "3"
rm -f "$CB_STATE/sessions/codex-pin-codex.json"

echo "C1: the cache-read share reaches the check line and the ledger row (L50)"
LG="$CB_STATE/context-ledger.jsonl"
last_share() { tail -1 "$LG" | jq -c '.cache_read_share'; }
jq -cn '{message:{usage:{input_tokens:1000,cache_read_input_tokens:8000,cache_creation_input_tokens:1000}},isSidechain:false}' \
  > "$PROJ_DIR/cache-c.jsonl"
out=$("$CB" check --runtime claude --transcript "$PROJ_DIR/cache-c.jsonl")
assert_contains "C1a: claude check shows the share" "$out" "cache=80%"
assert_contains "C1b: artifact stays the last field" "$out" "cache=80% artifact="
"$CB" record --runtime claude --transcript "$PROJ_DIR/cache-c.jsonl" --label c1 --quiet >/dev/null 2>&1
assert_eq "C1c: claude ledger row carries the share" "$(last_share)" "0.8"
printf '{"last_token_usage":{"input_tokens":1900,"cached_input_tokens":500,"output_tokens":100,"total_tokens":2000}}\n' \
  > "$TMP/home/codex-cache.jsonl"
"$CB" record --runtime codex --transcript "$TMP/home/codex-cache.jsonl" --label c2 --quiet >/dev/null 2>&1
assert_eq "C1d: codex ledger row carries the share" "$(last_share)" "0.25"
printf '{"promptTokens":3000}\n' > "$TMP/home/copilot-cache.jsonl"
out=$("$CB" check --runtime copilot-cli --transcript "$TMP/home/copilot-cache.jsonl")
assert_contains "C1e: a runtime without cache data shows cache=-" "$out" "cache=- artifact="
"$CB" record --runtime copilot-cli --transcript "$TMP/home/copilot-cache.jsonl" --label c3 --quiet >/dev/null 2>&1
assert_eq "C1f: and writes null, never an estimate" "$(last_share)" "null"

echo "D1: discovery refuses, never guesses, when >1 live transcript matches the cwd"
# Hermetic: no runtime id var may reach the discovery fallback.
noid() { env -u CODEX_THREAD_ID -u COPILOT_AGENT_SESSION_ID -u VSCODE_TARGET_SESSION_LOG \
  -u CLAUDE_CODE_SESSION_ID -u CLAUDECODE -u CLAUDE_CODE_ENTRYPOINT -u ANTIGRAVITY_CONVERSATION_ID "$@"; }
snap() { { ls "$SESS" 2>/dev/null; cat "$REC" 2>/dev/null; } | cksum; }
expect_refused() {  # $1=label $2=runtime; register must exit non-zero with a reason, writing nothing
  local before err rc
  before=$(snap)
  err=$(noid "$CB" register --runtime "$2" --project testproj 2>&1 >/dev/null); rc=$?
  [ "$rc" -ne 0 ] && ok "$1: register exits non-zero" || bad "$1: register exited 0"
  assert_contains "$1: with a reason code" "$err" "reason=ambiguous_artifact"
  assert_eq "$1: no record written" "$(snap)" "$before"
}
CX="$HOME/.codex/sessions/2026/10/12"; mkdir -p "$CX"
for id in 11111111-aaaa 22222222-bbbb; do
  printf '{"payload":{"cwd":"%s"}}\n{"last_token_usage":{"total_tokens":10}}\n' "$TMP" \
    > "$CX/rollout-2026-10-12T10-00-00-$id.jsonl"
done
expect_refused "D1a codex" codex
touch -t 202601010000 "$CX/rollout-2026-10-12T10-00-00-11111111-aaaa.jsonl"
out=$(noid "$CB" check --runtime codex 2>&1)
assert_contains "D1b codex: one live candidate still binds" "$out" "22222222-bbbb"
rm -rf "$HOME/.codex"
export COPILOT_HOME="$TMP/home/cph"
for id in cp-one cp-two; do
  mkdir -p "$COPILOT_HOME/session-state/$id"
  printf '{"type":"session.start","data":{"context":{"cwd":"%s"}}}\n' "$TMP" \
    > "$COPILOT_HOME/session-state/$id/events.jsonl"
done
expect_refused "D1c copilot-cli" copilot-cli
unset COPILOT_HOME
WSS="$HOME/Library/Application Support/Code/User/workspaceStorage/h1"
mkdir -p "$WSS/chatSessions"
printf '{"folder":"file://%s"}\n' "$TMP" > "$WSS/workspace.json"
printf '{"requests":[]}\n' > "$WSS/chatSessions/vs-one.jsonl"
printf '{"requests":[]}\n' > "$WSS/chatSessions/vs-two.jsonl"
expect_refused "D1d copilot-vscode" copilot-vscode
rm -rf "$HOME/Library"

echo "D2: a nested runtime's own id var outranks an inherited CLAUDECODE"
mkdir -p "$CX"
printf '{"last_token_usage":{"total_tokens":10}}\n' > "$CX/rollout-2026-10-12T10-00-00-nested-cx.jsonl"
out=$(noid CLAUDECODE=1 CODEX_THREAD_ID=nested-cx "$CB" check 2>&1)
assert_contains "D2a: CLAUDECODE + CODEX_THREAD_ID detects codex" "$out" "runtime=codex"
mkdir -p "$TMP/home/.copilot/session-state/nested-cp"
printf '{"promptTokens":10}\n' > "$TMP/home/.copilot/session-state/nested-cp/events.jsonl"
out=$(noid CLAUDECODE=1 COPILOT_AGENT_SESSION_ID=nested-cp "$CB" check 2>&1)
assert_contains "D2b: CLAUDECODE + COPILOT_AGENT_SESSION_ID detects copilot-cli" "$out" "runtime=copilot-cli"
out=$(noid CLAUDECODE=1 ANTIGRAVITY_CONVERSATION_ID=nested-ag "$CB" check 2>&1)
assert_contains "D2c: CLAUDECODE + ANTIGRAVITY_CONVERSATION_ID detects antigravity" "$out" "runtime=antigravity"
rm -rf "$HOME/.codex" "$TMP/home/.copilot"

echo "F1: Copilot CLI sessionStart registers its own transcript under COPILOT_HOME (hook-side)"
# Hooks never see COPILOT_AGENT_SESSION_ID (probes/copilot-cli.md Q1): identity
# comes from the payload sessionId, the transcript from COPILOT_HOME.
mkdir -p "$TMP/scripts/hooks"
cp "$SRC_ROOT"/scripts/hooks/context-budget-* "$TMP/scripts/hooks/"
FCH="$TMP/home/f1-cph"
fhook() {  # $1 = sid; the CLI's sessionStart payload, run as the hook process sees it
  printf '{"sessionId":"%s","timestamp":1791835552928,"cwd":"%s","source":"new"}' "$1" "$TMP" \
    | env -u COPILOT_AGENT_SESSION_ID -u COPILOT_STATE_DIR -u CLAUDE_CODE_SESSION_ID \
        COPILOT_HOME="$FCH" WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 \
        "$TMP/scripts/hooks/context-budget-copilot-hook.sh" sessionStart 2>"$TMP/f1.err"
}
out=$(fhook f1-fresh); rc=$?
assert_eq "F1a: fresh session (no events.jsonl yet) registers the COPILOT_HOME path" \
  "$(jq -r '.artifact // empty' "$SESS/copilot-cli-f1-fresh.json" 2>/dev/null)" \
  "$FCH/session-state/f1-fresh/events.jsonl"
assert_eq "F1b: fresh session — hook exits 0 and stays silent" "$rc:$out" "0:"
mkdir -p "$FCH/session-state/f1-live"
printf '{"type":"assistant.usage","data":{"inputTokens":160000}}\n' > "$FCH/session-state/f1-live/events.jsonl"
out=$(fhook f1-live)
assert_eq "F1c: existing transcript — registered by sessionId" \
  "$(jq -r '.artifact // empty' "$SESS/copilot-cli-f1-live.json" 2>/dev/null)" \
  "$FCH/session-state/f1-live/events.jsonl"
assert_contains "F1d: the check hook measures the COPILOT_HOME transcript (STOP speaks)" "$out" "additionalContext"

echo "H1: copilot-vscode on the Copilot CLI runtime — the hook binds session-state/<sid>/events.jsonl (node 8a)"
# Real dispatcher + real context-budget.sh: the hook's register=hook call is
# what writes the record, so the record's artifact is what the hook derived.
mkdir -p "$TMP/scripts/hooks"
cp "$SRC_ROOT"/scripts/hooks/context-budget-* "$TMP/scripts/hooks/"
vshook() {  # $1=event, payload on stdin
  noid env -u COPILOT_HOME WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 \
    "$TMP/scripts/hooks/context-budget-copilot-vscode-hook.sh" "$1" >/dev/null 2>&1
}
H1T="$HOME/.copilot/session-state/vs-h1/events.jsonl"
mkdir -p "$(dirname "$H1T")"; printf '{"type":"session.start"}\n' > "$H1T"
jq -nc --arg t "$H1T" '{session_id:"vs-h1",transcript_path:$t,stop_reason:"end_turn"}' | vshook Stop
assert_eq "H1a: Stop payload registers the existing events.jsonl, as copilot-cli" \
  "$(jq -r .artifact "$SESS/copilot-cli-vs-h1.json" 2>/dev/null)" "$H1T"
[ ! -e "$SESS/copilot-vscode-events.json" ] && ok "H1b: no record keyed on the transcript basename" \
  || bad "H1b: a copilot-vscode-events record was written"
[ -f "$TMP/.context-budget/hook-copilot-vscode-vs-h1.status" ] && ok "H1c: the hook measured it (not silent)" \
  || bad "H1c: the hook never measured the session-state transcript"
WSH="$HOME/Library/Application Support/Code/User/workspaceStorage/hh"
mkdir -p "$WSH/GitHub.copilot-chat/transcripts" "$WSH/chatSessions"
touch "$WSH/GitHub.copilot-chat/transcripts/vs-h1d.jsonl"
printf '{"promptTokens":10}\n' > "$WSH/chatSessions/vs-h1d.jsonl"
jq -nc --arg t "$WSH/GitHub.copilot-chat/transcripts/vs-h1d.jsonl" '{session_id:"vs-h1d",transcript_path:$t}' | vshook Stop
assert_eq "H1d: an old workspaceStorage transcript still derives chatSessions/<sid>.jsonl, as copilot-vscode" \
  "$(jq -r .artifact "$SESS/copilot-vscode-vs-h1d.json" 2>/dev/null)" "$WSH/chatSessions/vs-h1d.jsonl"
rm -rf "$HOME/Library"

echo "H2: agent register --runtime copilot-vscode with only COPILOT_AGENT_SESSION_ID binds its events.jsonl, as copilot-cli"
H2T="$HOME/.copilot/session-state/vs-h2/events.jsonl"
mkdir -p "$(dirname "$H2T")"; printf '{"type":"session.start"}\n' > "$H2T"
noid env -u COPILOT_HOME COPILOT_AGENT_SESSION_ID=vs-h2 AI_AGENT=github_copilot_vscode_agent \
  "$CB" register --runtime copilot-vscode --quiet >/dev/null 2>&1; rc=$?
assert_eq "H2a: register succeeds" "$rc" "0"
assert_eq "H2b: the record is copilot-cli-<env id> and binds session-state/<sid>/events.jsonl" \
  "$(jq -r .artifact "$SESS/copilot-cli-vs-h2.json" 2>/dev/null)" "$H2T"
[ ! -e "$SESS/copilot-vscode-vs-h2.json" ] && ok "H2c: no copilot-vscode twin" || bad "H2c: a copilot-vscode-vs-h2 twin was written"

echo "H4: one registry name per Copilot session — copilot-vscode then the auto register keep one record (plan 02 node 08)"
H4T="$HOME/.copilot/session-state/vs-h4/events.jsonl"
mkdir -p "$(dirname "$H4T")"; printf '{"type":"session.start"}\n' > "$H4T"
jq -n '{schema:1, seq:6, launch:{pending:null}, session:null}' > "$REC"
noid env -u COPILOT_HOME COPILOT_AGENT_SESSION_ID=vs-h4 AI_AGENT=github_copilot_vscode_agent \
  "$CB" register --runtime copilot-vscode --project testproj --quiet >/dev/null 2>&1
err=$(noid env -u COPILOT_HOME COPILOT_AGENT_SESSION_ID=vs-h4 AI_AGENT=github_copilot_vscode_agent \
  "$CB" register --project testproj 2>&1 >/dev/null)
assert_absent "H4a: the same chat's auto register is not refused as a live sibling" "$err" "owner_live"
assert_eq "H4b: one record, copilot-cli-<sid>" "$(cd "$SESS" && ls -- *-vs-h4.json 2>/dev/null)" "copilot-cli-vs-h4.json"
assert_eq "H4c: the work item is owned under copilot-cli" "$(rec .session.runtime)" "copilot-cli"

echo "H5: a leaked COPILOT_AGENT_SESSION_ID does not re-file a VS Code chatSessions transcript as copilot-cli"
# Env vars leak into nested launches (decisions.md, node 02); only the
# session-state path marks a Copilot CLI runtime chat.
H5T="$TMP/ws/h5hash/chatSessions/vs-h5.jsonl"
mkdir -p "$(dirname "$H5T")"; printf '{"kind":0}\n' > "$H5T"
out=$(noid env -u COPILOT_HOME COPILOT_AGENT_SESSION_ID=vs-h4 \
  "$CB" check --runtime copilot-vscode --transcript "$H5T" 2>&1)
assert_contains "H5: stays copilot-vscode" "$out" "runtime=copilot-vscode"

echo "H3: Copilot CLI run inside a VS Code terminal resolves as copilot-cli on its own session"
# A Copilot-chat-opened terminal may leak VSCODE_TARGET_SESSION_LOG into a CLI
# launched from it; COPILOT_AGENT_SESSION_ID must win (detect_runtime order, s5).
out=$(noid env -u COPILOT_HOME TERM_PROGRAM=vscode COPILOT_AGENT_SESSION_ID=vs-h2 \
  VSCODE_TARGET_SESSION_LOG="$TMP/elsewhere/debug-logs/foreign-sid" "$CB" check 2>&1)
assert_contains "H3a: auto-detects copilot-cli" "$out" "runtime=copilot-cli"
assert_contains "H3b: binds its own session-state transcript" "$out" "artifact=$H2T"
rm -rf "$HOME/.copilot"

echo "U1: an agent shell honours COPILOT_STATE_DIR, as the hook does (decisions.md)"
U1T="$TMP/u1-state/vs-u1/events.jsonl"
mkdir -p "$(dirname "$U1T")"; printf '{"type":"session.start"}\n' > "$U1T"
for rt in copilot-cli copilot-vscode; do
  out=$(noid env -u COPILOT_HOME COPILOT_STATE_DIR="$TMP/u1-state" COPILOT_AGENT_SESSION_ID=vs-u1 \
    "$CB" check --runtime "$rt" 2>&1)
  assert_contains "U1 ($rt): binds \$COPILOT_STATE_DIR/<sid>/events.jsonl" "$out" "artifact=$U1T"
done

echo "U2: copilot-cli discovery never binds another project's session-state transcript"
U2T="$TMP/u2-state/other/events.jsonl"
mkdir -p "$(dirname "$U2T")"; printf '{"type":"session.start","data":{"cwd":"/elsewhere/proj"}}\n' > "$U2T"
out=$(noid env -u COPILOT_HOME COPILOT_STATE_DIR="$TMP/u2-state" "$CB" check --runtime copilot-cli 2>&1)
case "$out" in *"artifact=$U2T"*) bad "U2: bound a session-state transcript whose cwd is another project" ;;
  *) ok "U2: no cwd match in session-state -> not bound" ;; esac

echo "U3: discovery matches the cwd as a whole value, not a prefix (/x/ws must not match /x/ws2)"
mkdir -p "$TMP/u3/ws" "$TMP/u3/ws2"
U3T="$TMP/u3-state/sib/events.jsonl"
mkdir -p "$(dirname "$U3T")"; printf '{"type":"session.start","data":{"cwd":"%s"}}\n' "$TMP/u3/ws2" > "$U3T"
out=$(cd "$TMP/u3/ws" && noid env -u COPILOT_HOME COPILOT_STATE_DIR="$TMP/u3-state" "$CB" check --runtime copilot-cli 2>&1)
case "$out" in *"artifact=$U3T"*) bad "U3a: copilot-cli in /x/ws bound the /x/ws2 session's transcript" ;;
  *) ok "U3a: copilot-cli in /x/ws does not bind the /x/ws2 transcript" ;; esac
out=$(cd "$TMP/u3/ws2" && noid env -u COPILOT_HOME COPILOT_STATE_DIR="$TMP/u3-state" "$CB" check --runtime copilot-cli 2>&1)
assert_contains "U3b: control: copilot-cli in /x/ws2 still binds its own transcript" "$out" "artifact=$U3T"

echo "U4: copilot-vscode workspace.json matches the cwd as a whole folder URI"
U4W="$HOME/Library/Application Support/Code/User/workspaceStorage/u4"
mkdir -p "$U4W/chatSessions"
printf '{"folder":"file://%s"}\n' "$TMP/u3/ws2" > "$U4W/workspace.json"
printf '{"requests":[]}\n' > "$U4W/chatSessions/vs-u4.jsonl"
out=$(cd "$TMP/u3/ws" && noid "$CB" check --runtime copilot-vscode 2>&1)
case "$out" in *"artifact=$U4W/chatSessions/vs-u4.jsonl"*) bad "U4a: copilot-vscode in /x/ws bound the /x/ws2 workspace's chat session" ;;
  *) ok "U4a: copilot-vscode in /x/ws does not bind the /x/ws2 workspace" ;; esac
out=$(cd "$TMP/u3/ws2" && noid "$CB" check --runtime copilot-vscode 2>&1)
assert_contains "U4b: control: copilot-vscode in /x/ws2 still binds its workspace's chat session" "$out" "artifact=$U4W/chatSessions/vs-u4.jsonl"
rm -rf "$HOME/Library"

echo "E1: codex registers from its hooks — id + transcript from the payload, no CODEX_* env"
# Hook processes get no CODEX_* env (probes/codex-cli.md, codex-vscode.md): the
# SessionStart payload alone must name the record and its artifact.
cp -R "$SRC_ROOT/scripts/hooks" "$TMP/scripts/"
CXH="$TMP/scripts/hooks/context-budget-codex-hook.sh"
CX="$HOME/.codex/sessions/2026/10/12"; mkdir -p "$CX"
ESID="01a131b8-7e41-7cd0-823b-e2e99d02c54d"
ETX="$CX/rollout-2026-10-12T15-05-36-$ESID.jsonl"
printf '{"payload":{"cwd":"%s"}}\n{"last_token_usage":{"total_tokens":10}}\n' "$TMP" > "$ETX"
epay() {  # $1=event
  jq -cn --arg s "$ESID" --arg t "$ETX" --arg e "$1" --arg c "$TMP" \
    '{session_id:$s, transcript_path:$t, cwd:$c, hook_event_name:$e, source:"startup"}'
}
out=$(epay SessionStart | noid WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 "$CXH" SessionStart 2>/dev/null)
if [ -f "$SESS/codex-$ESID.json" ]; then
  ok "E1a: SessionStart wrote codex-<sid>.json"
  assert_eq "E1b: its artifact is the payload's transcript_path" "$(jq -r .artifact "$SESS/codex-$ESID.json")" "$ETX"
  assert_eq "E1c: its session_id is the payload's" "$(jq -r .session_id "$SESS/codex-$ESID.json")" "$ESID"
else
  bad "E1a: SessionStart wrote no codex-$ESID.json"
fi
assert_eq "E1d: SessionStart stdout stays silent" "$out" ""
grep -A3 '^\[\[hooks.SessionStart\]\]' "$SRC_ROOT/.codex/config.toml" \
  | grep -q 'context-budget-codex-hook.sh SessionStart' \
  && ok "E1e: .codex/config.toml wires SessionStart to the codex hook" \
  || bad "E1e: .codex/config.toml has no SessionStart -> context-budget-codex-hook.sh SessionStart"
echo "E2: a UserPromptSubmit payload heals a missing codex registration"
rm -f "$SESS/codex-$ESID.json"
epay UserPromptSubmit | noid WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 "$CXH" >/dev/null 2>&1
if [ -f "$SESS/codex-$ESID.json" ]; then
  assert_eq "E2a: UserPromptSubmit re-registered it at the payload's transcript" \
    "$(jq -r .artifact "$SESS/codex-$ESID.json")" "$ETX"
else
  bad "E2a: UserPromptSubmit did not heal the missing codex-$ESID.json"
fi
echo "E3: the payload's id outranks a CODEX_THREAD_ID inherited by the hook process"
rm -f "$SESS"/codex-*.json
epay SessionStart | noid CODEX_THREAD_ID=inherited-outer WORKSPACE_ROOT="$TMP" "$CXH" SessionStart >/dev/null 2>&1
assert_eq "E3a: registered under the payload's session_id only" \
  "$(cd "$SESS" && ls codex-*.json 2>/dev/null)" "codex-$ESID.json"
rm -rf "$HOME/.codex"

echo "L: antigravity runtime — PreInvocation hook registers, env id detects, PLANNER_RESPONSE measures"
mk_ag() {  # $1=conversation id $2=app data dir; prints the transcript path
  local d="$2/brain/$1/.system_generated/logs"
  mkdir -p "$d"
  { jq -cn '{step_index:1,type:"PLANNER_RESPONSE",input_tokens:1000,cache_read_tokens:500,output_tokens:9}'
    jq -cn '{step_index:2,type:"RUN_COMMAND",content:"\"input_tokens\":999999"}'
    jq -cn '{step_index:3,type:"PLANNER_RESPONSE",input_tokens:2282,cache_read_tokens:21783,output_tokens:1858}'
  } > "$d/transcript_full.jsonl"
  echo "$d/transcript_full.jsonl"
}
mkdir -p "$TMP/scripts/hooks"
cp "$SRC_ROOT"/scripts/hooks/context-budget-* "$TMP/scripts/hooks/"
agt=$(mk_ag ag-hook "$HOME/.gemini/antigravity-cli")
out=$(jq -cn --arg tp "$agt" '{conversationId:"ag-hook",invocationNum:0,transcriptPath:$tp}' \
  | noid WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 "$TMP/scripts/hooks/context-budget-antigravity-hook.sh" 2>/dev/null)
assert_eq "L1a: PreInvocation writes antigravity-<id>.json at its transcript" \
  "$(jq -r '.runtime + " " + .artifact' "$SESS/antigravity-ag-hook.json" 2>/dev/null)" "antigravity $agt"
printf '%s' "$out" | jq -e . >/dev/null 2>&1 && ok "L1b: hook stdout is JSON (agy demands it)" \
  || bad "L1b: hook stdout not JSON [$out]"
agt=$(mk_ag ag-env "$HOME/.gemini/antigravity-cli")
out=$(noid ANTIGRAVITY_CONVERSATION_ID=ag-env "$CB" register 2>&1)
assert_contains "L2a: register with only ANTIGRAVITY_CONVERSATION_ID picks antigravity" "$out" "runtime=antigravity method=exact"
assert_eq "L2b: and binds its own transcript" \
  "$(jq -r .artifact "$SESS/antigravity-ag-env.json" 2>/dev/null)" "$agt"
agt=$(mk_ag ag-ide "$TMP/home/.gemini/antigravity-ide")
out=$(noid ANTIGRAVITY_CONVERSATION_ID=ag-ide ANTIGRAVITY_APP_DATA_DIR="$TMP/home/.gemini/antigravity-ide" "$CB" check 2>&1)
assert_contains "L2c: ANTIGRAVITY_APP_DATA_DIR names the transcript root (IDE/app)" "$out" "artifact=$agt"
assert_contains "L3a: measure = last PLANNER_RESPONSE input_tokens + cache_read_tokens" "$out" "method=exact tokens=24065"
assert_contains "L3b: cache share from cache_read_tokens" "$out" "cache=90%"
agt=$(mk_ag ag-ide-noroot "$HOME/.gemini/antigravity-ide")
out=$(noid env -u ANTIGRAVITY_APP_DATA_DIR ANTIGRAVITY_CONVERSATION_ID=ag-ide-noroot "$CB" register 2>&1)
assert_contains "L2d: no ANTIGRAVITY_APP_DATA_DIR (IDE shell) finds brain/<id>/ under antigravity-ide/" \
  "$out" "artifact=$agt"
rm -rf "$HOME/.gemini" "$TMP/scripts/hooks"

echo "Q1: copilot-vscode measures inputTokens on a session-state events.jsonl (node 11)"
Q1T="$HOME/.copilot/session-state/vs-q1/events.jsonl"
mkdir -p "$(dirname "$Q1T")"
{ printf '{"type":"session.start"}\n'
  printf '{"type":"assistant.usage","data":{"inputTokens":41000}}\n'
  printf '{"type":"assistant.usage","data":{"inputTokens":52345}}\n'; } > "$Q1T"
noid env -u COPILOT_HOME COPILOT_AGENT_SESSION_ID=vs-q1 \
  "$CB" register --runtime copilot-vscode --quiet >/dev/null 2>&1
assert_eq "Q1a: the record (copilot-cli) binds the session-state transcript" \
  "$(jq -r .artifact "$SESS/copilot-cli-vs-q1.json" 2>/dev/null)" "$Q1T"
out=$(noid env -u COPILOT_HOME COPILOT_AGENT_SESSION_ID=vs-q1 "$CB" check --runtime copilot-vscode 2>&1)
assert_contains "Q1b: check reports the last inputTokens exactly" "$out" "method=exact tokens=52345"
rm -rf "$HOME/.copilot"
Q2C="$TMP/home/q2-chat.jsonl"
printf '{"promptTokens":7000}\n{"promptTokens":7777}\n' > "$Q2C"
out=$(noid "$CB" check --runtime copilot-vscode --transcript "$Q2C" 2>&1)
assert_contains "Q2a: a chatSessions promptTokens transcript stays exact" "$out" "method=exact tokens=7777"
echo "Q3: Copilot VS Code events.jsonl carries only prompt_tokens in usage_checkpoint (plan 02 node 01)"
Q3T="$TMP/home/q3-events.jsonl"
cp_line() {  # $1=prompt_tokens — shape of a real session.usage_checkpoint line
  printf '{"type":"session.usage_checkpoint","data":{"promptCacheBreakState":[{"conversation":"main","models":{"m":{"prompt_tokens":%s,"frontier_tokens":%s,"tool_tokens":37312}}}]}}\n' "$1" "$(($1 - 3))"
}
{ printf '{"type":"session.start"}\n'; cp_line 45140; cp_line 47574; } > "$Q3T"
out=$(noid "$CB" check --runtime copilot-vscode --transcript "$Q3T" 2>&1)
assert_contains "Q3a: the last checkpoint's prompt_tokens is the exact count" "$out" "method=exact tokens=47574"
{ cp_line 34944; printf '{"type":"session.usage_record","data":{"usage":{"inputTokens":36001}}}\n'; } > "$Q3T"
out=$(noid "$CB" check --runtime copilot-cli --transcript "$Q3T" 2>&1)
assert_contains "Q3b: a CLI usage_record after a checkpoint still wins" "$out" "method=exact tokens=36001"
# CLI checkpoint and shutdown lines also carry session-cumulative inputTokens
# under *Metrics (real 018beebd…: 102610 = the sum of three calls).
metrics='"accountingSnapshot":{"modelMetrics":{"m":{"usage":{"inputTokens":102610}}}},"providerModelMetrics":[{"metrics":{"usage":{"inputTokens":102610}}}]'
{ printf '{"type":"session.usage_record","data":{"usage":{"inputTokens":34944}}}\n'
  cp_line 34944 | sed "s/}]}}\$/}],$metrics}}/"
  printf '{"type":"session.shutdown","data":{%s}}\n' "$metrics"; } > "$Q3T"
out=$(noid "$CB" check --runtime copilot-cli --transcript "$Q3T" 2>&1)
assert_contains "Q3c: cumulative *Metrics totals are not read as the live count" "$out" "method=exact tokens=34944"

echo "A: phantom records (node 8c) — artifact never written past the grace period"
# The Claude Code VS Code extension pre-spawns idle sessions whose SessionStart
# registers a transcript that is never written. pid is no liveness signal here
# (the idle process is alive; codex-in-VS-Code and agy records carry none).
seed_reg() {  # $1=runtime $2=sid $3=artifact $4=pid ("" = none)
  jq -n --arg rt "$1" --arg sid "$2" --arg af "$3" --arg pid "$4" --arg ps "$LIVE_START" \
    '{runtime:$rt, session_id:$sid, artifact:$af, project:"", registered_at:"2026-01-01T00:00:00Z", user:"t"}
     + (if $pid == "" then {} else {pid:($pid|tonumber), pid_start:$ps} end)' > "$SESS/$1-$2.json"
}
old() { touch -t "$(date -v-2H +%Y%m%d%H%M 2>/dev/null || date -d '-2 hours' +%Y%m%d%H%M)" "$@"; }
mk_transcript areal 40000
run_as areal register --quiet >/dev/null
seed_reg claude aphantom "$PROJ_DIR/aphantom.jsonl" "$LIVE_PID"; old "$SESS/claude-aphantom.json"
seed_reg codex acodex "$HOME/.codex/sessions/rollout-acodex.jsonl" ""; old "$SESS/codex-acodex.json"
seed_reg claude afresh "$PROJ_DIR/afresh.jsonl" ""
mk_transcript aold 1000; seed_reg claude aold "$PROJ_DIR/aold.jsonl" ""; old "$SESS/claude-aold.json"
out=$(run_as areal record --label a1 2>/dev/null)
assert_contains "A1a: record measures the real session" "$out" "tokens=40000"
[ -f "$SESS/claude-aphantom.json" ] && bad "A1b: record kept a phantom (missing artifact past grace, live pid)" \
  || ok "A1b: record drops a phantom with a live pid (pid is not liveness)"
[ -f "$SESS/codex-acodex.json" ] && bad "A1c: record kept a pid-less phantom" \
  || ok "A1c: record drops a pid-less phantom"
[ -f "$SESS/claude-afresh.json" ] && ok "A2a: record keeps a fresh record whose artifact is not flushed yet" \
  || bad "A2a: record dropped a record inside the grace period"
[ -f "$SESS/claude-aold.json" ] && ok "A2b: record keeps an old record whose artifact exists" \
  || bad "A2b: record dropped a record with a written artifact"
seed_reg claude aphantom2 "$PROJ_DIR/aphantom2.jsonl" ""; old "$SESS/claude-aphantom2.json"
mkdir -p "$HOME/.claude/projects/a-moved"; mk_transcript amoved 1000
mv "$PROJ_DIR/amoved.jsonl" "$HOME/.claude/projects/a-moved/amoved.jsonl"
seed_reg claude amoved "$PROJ_DIR/amoved.jsonl" ""; old "$SESS/claude-amoved.json"
mk_transcript anew 2000
run_as anew register --quiet >/dev/null
[ -f "$SESS/claude-aphantom2.json" ] && bad "A1d: register kept a phantom" \
  || ok "A1d: register drops a phantom too"
[ -f "$SESS/claude-afresh.json" ] && ok "A2c: register keeps the fresh record" \
  || bad "A2c: register dropped a record inside the grace period"
[ -f "$SESS/claude-amoved.json" ] && ok "A2d: a relocated transcript (M16) is not a phantom" \
  || bad "A2d: register dropped a record whose transcript moved"
rm -rf "$HOME/.claude/projects/a-moved"
rm -f "$SESS"/claude-{areal,afresh,aold,amoved,anew}.json "$PROJ_DIR"/{areal,aold,anew}.jsonl

echo "B1: record with the runtime's env id updates its own record beside a sibling (node 10)"
LG="$CB_STATE/context-ledger.jsonl"
b_rec() {  # $1=runtime $2=sid $3=artifact; a back-dated registry record
  jq -n --arg rt "$1" --arg sid "$2" --arg af "$3" \
    '{runtime:$rt, session_id:$sid, artifact:$af}' > "$SESS/$1-$2.json"
  touch -t 202601010000 "$SESS/$1-$2.json"
}
b_mt() { stat -f%m "$1" 2>/dev/null || stat -c%Y "$1" 2>/dev/null; }
touch -t 202601010000 "$TMP/b-old"; OLD_MT=$(b_mt "$TMP/b-old")
b_touched() {  # $1=label $2=own record $3=sibling record
  [ "$(b_mt "$2")" != "$OLD_MT" ] && ok "$1: its own record is refreshed" || bad "$1: own record not refreshed"
  assert_eq "$1: the sibling record is untouched" "$(b_mt "$3")" "$OLD_MT"
}
mkdir -p "$TMP/home/b1"
for s in own sib; do
  printf '{"last_token_usage":{"total_tokens":31%s}}\n' "$([ $s = own ] && echo 11 || echo 22)" > "$TMP/home/b1/cx-$s.jsonl"
  b_rec codex "b1-cx-$s" "$TMP/home/b1/cx-$s.jsonl"
  printf '{"promptTokens":41%s}\n' "$([ $s = own ] && echo 11 || echo 22)" > "$TMP/home/b1/cp-$s.jsonl"
  b_rec copilot-cli "b1-cp-$s" "$TMP/home/b1/cp-$s.jsonl"
  b_rec antigravity "b1-ag-$s" "$(mk_ag "b1-ag-$s" "$TMP/home/b1/ag")"
done
noid CODEX_THREAD_ID=b1-cx-own "$CB" record --label b1 --quiet >/dev/null 2>&1
assert_eq "B1a codex: the ledger row is its own session" "$(tail -1 "$LG" | jq -r '.session + " " + (.tokens|tostring)')" "cx-own.jsonl 3111"
b_touched "B1b codex" "$SESS/codex-b1-cx-own.json" "$SESS/codex-b1-cx-sib.json"
noid COPILOT_AGENT_SESSION_ID=b1-cp-own "$CB" record --label b1 --quiet >/dev/null 2>&1
assert_eq "B1c copilot-cli: the ledger row is its own session" "$(tail -1 "$LG" | jq -r '.session + " " + (.tokens|tostring)')" "cp-own.jsonl 4111"
b_touched "B1d copilot-cli" "$SESS/copilot-cli-b1-cp-own.json" "$SESS/copilot-cli-b1-cp-sib.json"
noid ANTIGRAVITY_CONVERSATION_ID=b1-ag-own ANTIGRAVITY_APP_DATA_DIR="$TMP/home/b1/none" \
  "$CB" record --label b1 --quiet >/dev/null 2>&1
assert_eq "B1e antigravity: record exits 0 through its registry record" "$?" "0"
b_touched "B1f antigravity" "$SESS/antigravity-b1-ag-own.json" "$SESS/antigravity-b1-ag-sib.json"

echo "B2: no id var and two live records — every command refuses and names --session-id (node 10)"
for s in one two; do
  jq -cn --arg c "$TMP" '{cwd:$c, message:{usage:{input_tokens:5000,cache_read_input_tokens:0,cache_creation_input_tokens:0}},isSidechain:false}' \
    > "$PROJ_DIR/b2-$s.jsonl"
  b_rec claude "b2-$s" "$PROJ_DIR/b2-$s.jsonl"
done
rows=$(wc -l < "$LG")
for verb in record check; do
  err=$(noid CLAUDECODE=1 "$CB" $verb --label b2 2>&1 >/dev/null); rc=$?
  assert_eq "B2a $verb: refused (exit 4), no guess" "$rc" "4"
  assert_contains "B2b $verb: with a reason code" "$err" "reason=ambiguous_artifact"
  assert_contains "B2c $verb: naming --session-id" "$err" "--session-id"
done
assert_eq "B2d: no ledger row written" "$(wc -l < "$LG")" "$rows"
assert_eq "B2e: neither record touched" "$(b_mt "$SESS/claude-b2-one.json") $(b_mt "$SESS/claude-b2-two.json")" "$OLD_MT $OLD_MT"
noid CLAUDECODE=1 "$CB" record --session-id b2-two --label b2 --quiet >/dev/null 2>&1; rc=$?
assert_eq "B2f: record --session-id <own id> is the way out (exits 0)" "$rc" "0"
assert_eq "B2g: and writes the named session's ledger row" "$(tail -1 "$LG" | jq -r .session)" "b2-two.jsonl"
b_touched "B2h" "$SESS/claude-b2-two.json" "$SESS/claude-b2-one.json"

echo "IB1: a successful bind prints 'inbox: pending=<n>' on stdout when n > 0 (concurrent-sessions S4)"
mkdir -p "$TMP/work/inboxa/inbox/done" "$TMP/work/inboxb/inbox/done"
printf 'kind: steer\nfrom: t\ncreated: 2026-11-18T00:00:00Z\n\nsteer\n' \
  > "$TMP/work/inboxa/inbox/20261118T000000Z-aaaaaaaa-0001.md"
printf 'kind: note\nfrom: t\ncreated: 2026-11-18T00:00:00Z\n\nold\n' \
  > "$TMP/work/inboxa/inbox/done/20261117T000000Z-aaaaaaaa-0002.md"
cp "$TMP/work/inboxa/inbox/done/"*.md "$TMP/work/inboxb/inbox/done/"
out=$(run_as ib1a register --project inboxa 2>/dev/null)
assert_contains "IB1a: one pending entry -> 'inbox: pending=1' on stdout" "$out" "inbox: pending=1"
out=$(run_as ib1b register --project inboxb 2>/dev/null)
assert_absent "IB1b: no pending entry (closed ones only) -> no inbox line" "$out" "inbox:"

echo "PT: per-item WARN/STOP thresholds (work/<item>/context-budget.env; PR #79 review)"
unset CONTEXT_DUMB_ZONE_TOKENS CONTEXT_DUMB_ZONE_WARN_TOKENS
mkdir -p "$TMP/work/itemA" "$TMP/work/itemB" "$TMP/work/itemC" "$TMP/work/itemD" "$TMP/work/itemE"
printf 'CONTEXT_DUMB_ZONE_TOKENS=90000\n' > "$TMP/work/itemA/context-budget.env"
printf 'CONTEXT_DUMB_ZONE_TOKENS=90000\n' > "$TMP/work/itemC/context-budget.env"
printf 'CONTEXT_DUMB_ZONE_TOKENS=90000\nCONTEXT_DUMB_ZONE_WARN_TOKENS=60000\n' > "$TMP/work/itemD/context-budget.env"
printf 'CONTEXT_DUMB_ZONE_WARN_TOKENS=50000\n' > "$TMP/work/itemE/context-budget.env"
seed_sess() {  # $1=sid $2=project ("" = none) [$3=parent sid] — a hand-made registry record
  jq -n --arg sid "$1" --arg proj "$2" --arg psid "${3:-}" --arg af "$PROJ_DIR/$1.jsonl" \
    '{runtime:"claude", session_id:$sid, artifact:$af, project:$proj}
     + (if $psid == "" then {} else {parent_session_id:$psid, depth:1} end)' \
    > "$SESS/claude-$1.json"
}
pt_sess() { mk_transcript "$1" "$2"; seed_sess "$1" "$3" "${4:-}"; }
pt_sess pt-aaa 95000 itemA
out=$(run_as pt-aaa check 2>/dev/null); rc=$?
assert_contains "PT1a: bound to itemA at 95000 -> item STOP pair" "$out" "threshold=90000 warn=72000 pct=105 status=STOP"
assert_eq "PT1b: exit 2" "$rc" "2"
pt_sess pt-a80 80000 itemA
out=$(run_as pt-a80 check 2>/dev/null); rc=$?
assert_contains "PT2a: item sets STOP only -> WARN is 80% of it, not the workspace 120000" "$out" "threshold=90000 warn=72000 pct=88 status=WARN"
assert_eq "PT2b: exit 1" "$rc" "1"
pt_sess pt-ddd 50000 itemD
assert_contains "PT3: item sets both" "$(run_as pt-ddd check 2>/dev/null)" "threshold=90000 warn=60000"
pt_sess pt-eee 50000 itemE
assert_contains "PT4: item sets WARN only -> workspace STOP kept" "$(run_as pt-eee check 2>/dev/null)" "threshold=150000 warn=50000"
out=$(CONTEXT_DUMB_ZONE_TOKENS=50000 run_as pt-aaa check 2>/dev/null)
assert_contains "PT5: explicit STOP beats the item file; WARN follows it" "$out" "threshold=50000 warn=40000"
out=$(CONTEXT_DUMB_ZONE_WARN_TOKENS=10000 run_as pt-aaa check 2>/dev/null)
assert_contains "PT6: explicit WARN beats the item file; item STOP kept" "$out" "threshold=90000 warn=10000"
pt_sess pt-bbb 95000 itemB
o1=$(run_as pt-aaa check 2>/dev/null); o2=$(run_as pt-bbb check 2>/dev/null); o3=$(run_as pt-aaa check 2>/dev/null)
assert_contains "PT7a: aaa (itemA) STOP" "$o1" "threshold=90000 warn=72000 pct=105 status=STOP"
assert_contains "PT7b: bbb (itemB, no env file) on the workspace pair" "$o2" "threshold=150000 warn=120000 pct=63 status=OK"
assert_eq "PT7c: aaa unchanged after bbb ran" "$o3" "$o1"
run_as pt-aaa record --label pt8 --quiet >/dev/null 2>&1
assert_eq "PT8: record writes the item threshold into the ledger row" \
  "$(tail -1 "$TMP/.context-budget/context-ledger.jsonl" | jq -r '[.session, .threshold] | join(" ")')" "pt-aaa.jsonl 90000"
mk_transcript pt-reg 95000
out=$(run_as pt-reg register --project itemA 2>/dev/null)
assert_contains "PT9a: real register --project itemA grades on the item" "$out" "threshold=90000 warn=72000 pct=105 status=STOP"
: > "$PROJ_DIR/pt-def.jsonl"
out=$(run_as pt-def register --project itemC --transcript "$PROJ_DIR/pt-def.jsonl" 2>/dev/null)
assert_contains "PT9b: the method=deferred line carries the item pair" "$out" "method=deferred tokens=0 threshold=90000 warn=72000"
mk_transcript pt-unreg 95000
out=$(run_as pt-unreg check --project itemA 2>/dev/null)
assert_contains "PT10: unregistered session, check --project itemA" "$out" "threshold=90000 warn=72000"
out=$(env -u CLAUDE_CODE_SESSION_ID "$CB" check --runtime claude --transcript "$PROJ_DIR/pt-aaa.jsonl" --quiet 2>/dev/null)
assert_contains "PT11: hook path (--transcript, no id var) grades on the record's item" "$out" "threshold=90000 warn=72000"
out=$(run_as pt-bbb check --session-id pt-aaa 2>/dev/null)
assert_contains "PT12: check --session-id aaa from bbb -> the pinned session's item" "$out" "threshold=90000 warn=72000"
pt_sess pt-kid 50000 "" pt-aaa
out=$(run_as pt-kid check 2>/dev/null)
assert_contains "PT13: child record with no project -> its parent's item" "$out" "threshold=90000 warn=72000"
# PT14: the item file is read in a subshell. ARTIFACT= is the leak probe: sourced
# into the measurer itself it would point the measurement at nothing and die.
printf 'CONTEXT_DUMB_ZONE_TOKENS=90000\nCONTEXT_LOCK_STALE_SECS=1\nROLLOVER_RELAUNCH=auto\nARTIFACT=/nonexistent\n' \
  > "$TMP/work/itemA/context-budget.env"
out=$(run_as pt-aaa check 2>/dev/null); rc=$?
assert_contains "PT14a: other knobs in the item file change nothing (subshell)" "$out" "threshold=90000 warn=72000 pct=105 status=STOP cache=0% artifact=$PROJ_DIR/pt-aaa.jsonl"
assert_eq "PT14b: exit 2" "$rc" "2"
printf 'CONTEXT_DUMB_ZONE_TOKENS=90000\n' > "$TMP/work/itemA/context-budget.env"
pt_sess pt-none 95000 ""
assert_contains "PT15a: no project bound -> workspace pair" "$(run_as pt-none check 2>/dev/null)" "threshold=150000 warn=120000"
assert_contains "PT15b: bound to itemB (no env file) -> workspace pair" "$(run_as pt-bbb check 2>/dev/null)" "threshold=150000 warn=120000"
# H1: end to end through the vendor hook lib (the stub-measurer suite cannot go red).
mkdir -p "$TMP/scripts/hooks"
cp "$SRC_ROOT/scripts/hooks/context-budget-hook-lib.sh" "$TMP/scripts/hooks/"
out=$(env -u CLAUDE_CODE_SESSION_ID WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 bash -c \
  '. "$1/scripts/hooks/context-budget-hook-lib.sh"; budget_hook_check claude pt-aaa "$2"' _ "$TMP" "$PROJ_DIR/pt-aaa.jsonl")
assert_eq "H1: budget_hook_check escalates on the item's STOP" "$out" "STOP 95000 90000"

echo; echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
