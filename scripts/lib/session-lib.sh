#!/usr/bin/env bash
# File: scripts/lib/session-lib.sh
# Purpose: The one way to write a work item's session record
#          (work/<item>/session-state.json, schema 1), plus the two readers
#          that answer "who owns this item, and is it alive" (TADR-0010;
#          `session_record_owner`, `session_owner_live` at the end). Sourced,
#          not executed; bash 3.2. Every writer (launcher, measurer, supervisor) goes through
#          `session_record_update`: read the record, apply a jq filter, write a
#          temp file in the same directory, rename it over the original, all
#          under a lock file beside the record that names its owner (`flock`
#          is absent on macOS; uutils `mkdir` is not atomic, so the lock is
#          bash's own O_EXCL create). Each caller passes a precondition: a
#          false precondition is a silent no-op, so a lost race is harmless;
#          an empty or invalid filter result is a refusal.
#          Written for Stage 4 phase 1 of work/template-improvement-review.
#
# The record and who writes each block (evaluation/stage3-design-v2.md, record
# table), verbatim:
#
#   | Block     | Written by                                                          |
#   | `seq`     | launcher (registration may open it once on an item that has no record yet) |
#   | `launch`  | launcher                                                            |
#   | `session` | measurer                                                            |
#   | `staged`  | launcher (supervisor clears it when consumed)                       |
#   | `chain`   | supervisor                                                          |
#
# Every other cross-block write is out of contract: a caller writes its own
# block (`.session = {...}`, `.chain.used += 1`) and leaves the rest alone.
# `release` merges into `ended`, never replaces it.
#
# Usage:   session_record_update <record> <precondition> <filter> [jq-args...]
#          Trailing arguments go to every jq call, so values enter through
#          `--arg name value` / `--argjson name json`, never by quoting them
#          into the filter. An absent record reads as `{"schema": 1}`; the
#          precondition decides whether that is acceptable (`.seq == null`
#          opens seq once; `.seq != null` requires an existing record).
# Returns: 0 written / 1 precondition false or null (no-op, nothing printed,
#          record untouched) / 3 usage / 4 refused, with
#          `session-lib: refused reason=<code> record=<path>` on stderr and the
#          record untouched: record_unreadable (exists but cannot be read, is
#          not JSON, or is not an object), schema_mismatch (`.schema` != 1),
#          precondition_invalid (jq could not evaluate it), filter_empty (no
#          output), filter_invalid (jq error, more than one value, not an
#          object, or schema changed), record_unwritable (directory refuses
#          the temp file or the rename), lock_timeout, lock_unavailable (`ps`
#          cannot identify this process), lock_lost (the lock stopped naming
#          this writer before the rename; nothing written), jq_missing.
# Lock:    `<record>.lock`, a file created with noclobber (open O_EXCL) holding
#          one owner line `v2 <host> <pid namespace> <pid> <random> <ps start
#          time>` (namespace: `readlink /proc/self/ns/pid` on Linux, `?` if
#          unreadable, which is never judged; `-` elsewhere);
#          the content, not an exit status, says who holds it, and only the
#          owner removes it. Polled every 0.05 s for SESSION_RECORD_LOCK_WAIT_SECS
#          (default 15). Never reclaimed by age: only when its owner is
#          provably dead (same host and PID namespace; `ps` shows no such pid,
#          a zombie, or a recycled pid), through an exclusive claim
#          `<record>.lock.reap.<owner>`. An owner line of another version (v1)
#          is never judged. An empty lock (creator killed before its owner
#          line) seen empty (size 0) for 2 s straight is reclaimed through the
#          claim `<record>.lock.reap.empty`: renamed aside, and renamed back if
#          its owner line arrived meanwhile. A leftover claim or a legacy lock
#          directory is never deleted: it times out naming the file, for a
#          human to remove. Needs `ps -o lstart= -p`
#          (scripts/check-dependencies.sh); without it the write is refused.
#          Not CONTEXT_LOCK_STALE_SECS: that is the session-liveness lock. No
#          env file is sourced; the library is location-independent.
#          Design: work/session-lib-lock-race/fix-proposal.md.

SESSION_RECORD_SCHEMA=1

_session_record_refuse() { # <reason> <record> [detail]
  echo "session-lib: refused reason=$1 record=$2${3:+ — $3}" >&2; return 4
}

_session_excl_create() { # <path> <line>; 0 only if THIS call created the file
  # bash's noclobber `>` is open(O_CREAT|O_EXCL): one kernel call, no external tool.
  local had=0 rc=0
  case $- in *C*) had=1 ;; esac            # keep the caller's own noclobber setting
  set -C
  { printf '%s\n' "$2" > "$1"; } 2>/dev/null || rc=1
  [ "$had" -eq 1 ] || set +C
  return $rc
}

_session_ps_start() { LC_ALL=C TZ=UTC0 ps -o stat= -o lstart= -p "$1" 2>/dev/null | LC_ALL=C sed 's/^ *//;s/ *$//'; }

_session_lock_token() { # sets _session_lock_me (owner line), _session_lock_pid, _session_lock_ns; 1 if ps cannot see us
  # Never call inside $(...): on bash 3.2 (no BASHPID) the $PPID trick would
  # return the command substitution's pid. $$ is wrong too: subshells share it.
  local st
  _session_lock_pid="${BASHPID:-$(exec sh -c 'echo "$PPID"')}"
  st=$(_session_ps_start "$_session_lock_pid"); st="${st#* }"; st="${st#"${st%%[! ]*}"}"
  [ -n "$_session_lock_pid" ] && [ -n "$st" ] || return 1
  case "${OSTYPE:-}" in     # Linux has PID namespaces: a failed lookup is unknown (?), never a match
    linux*) _session_lock_ns=$(readlink /proc/self/ns/pid 2>/dev/null); _session_lock_ns="${_session_lock_ns:-?}" ;;
    *) _session_lock_ns=- ;;
  esac
  _session_lock_me="v2 ${HOSTNAME:-localhost} $_session_lock_ns $_session_lock_pid $RANDOM$RANDOM $st"
}

_session_owner_dead() { # <owner line> <my pid> <my pid namespace>; 0 only when the owner is provably gone
  # Not kill -0: it reports another user's live process as dead (EPERM).
  local ver host ns pid rnd start cur state
  read -r ver host ns pid rnd start <<EOT
$1
EOT
  [ "$ver" = v2 ] && [ -n "$pid" ] && [ -n "$start" ] || return 1      # no parsable owner: never "dead"
  [ "$host" = "${HOSTNAME:-localhost}" ] || return 1                     # another host/container: cannot judge
  [ "$ns" = "$3" ] && [ "$ns" != "?" ] || return 1                       # another or unknown PID namespace: its pids may be invisible here
  cur=$(_session_ps_start "$pid")
  if [ -n "$cur" ]; then
    state="${cur%% *}"; cur="${cur#* }"; cur="${cur#"${cur%%[! ]*}"}"
    case "$state" in Z*) return 0 ;; esac                                # zombie: killed, not yet reaped
    [ "$cur" != "$start" ]; return                                       # same pid, other start: recycled
  fi
  [ -n "$(_session_ps_start "$2")" ]                                     # ps can see me, so "no such pid" is real
}

_session_record_lock() { # <record>; sets the caller's _session_lock_me; 0 held / 4 refused (reason printed)
  local record="$1" lock="$1.lock" wait="${SESSION_RECORD_LOCK_WAIT_SECS:-15}"
  local left dir cur chk claim owner_state empty=0 _session_lock_pid _session_lock_ns
  _session_lock_token || { _session_record_refuse lock_unavailable "$record" "cannot identify this process (ps -o lstart= -p)"; return 4; }
  left=$((wait * 20))
  while :; do
    if _session_excl_create "$lock" "$_session_lock_me"; then
      cur=; read -r cur 2>/dev/null < "$lock"
      [ "$cur" = "$_session_lock_me" ] && return 0
    fi
    if [ ! -e "$lock" ]; then
      # The create failed yet nothing is there: the holder released it in
      # between (a lost race: retry on the same budget), unless the record's
      # directory itself refuses.
      dir="$(dirname "$record")"
      { [ -d "$dir" ] && [ -w "$dir" ]; } || _session_record_refuse record_unwritable "$record" "cannot create $lock" || return 4
      [ "$left" -gt 0 ] || _session_record_refuse lock_timeout "$record" "$lock contention exceeded ${wait}s (lock absent at final check)" || return 4
      left=$((left - 1)); continue
    fi
    cur=; [ -f "$lock" ] && read -r cur 2>/dev/null < "$lock"
    [ -n "$cur" ] && [ "$cur" = "$_session_lock_me" ] && return 0     # an empty-lock reclaim put my line back
    owner_state="owner alive or unknown"
    [ -d "$lock" ] && owner_state="legacy lock directory from a pre-upgrade writer; remove it once none runs"
    if [ -f "$lock" ] && [ ! -s "$lock" ]; then empty=$((empty + 1)); else empty=0; fi   # size, not a read: unreadable is not empty
    if [ "$empty" -ge 40 ]; then
      # Empty for 2 s straight: its creator most likely died between the
      # exclusive open and the owner line. Rename it aside (atomic) rather than
      # check-then-rm: a creator writing from here on writes to the aside file
      # and, re-reading $lock, backs off. If the line landed before the rename,
      # the creator may already hold it: rename it back.
      owner_state="empty lock, reclaim claim held elsewhere"
      claim="$lock.reap.empty"
      if _session_excl_create "$claim" "$_session_lock_me"; then
        if [ -f "$lock" ] && [ ! -s "$lock" ]; then
          if mv -f "$lock" "$claim.aside" 2>/dev/null; then
            if [ -s "$claim.aside" ] && ! mv -f "$claim.aside" "$lock" 2>/dev/null; then
              rm -f "$claim"
              _session_record_refuse record_unwritable "$record" "cannot restore lock $lock from $claim.aside" || return 4
            fi
            rm -f "$claim.aside"
          elif [ -e "$lock" ]; then
            rm -f "$claim"
            _session_record_refuse record_unwritable "$record" "cannot remove empty lock $lock" || return 4
          fi
        fi
        rm -f "$claim"; empty=0
        left=$((left - 1))
        [ "$left" -gt 0 ] || _session_record_refuse lock_timeout "$record" "$lock contention exceeded ${wait}s (empty-lock reclaim exhausted wait)" || return 4
        continue
      fi
    fi
    if [ -n "$cur" ] && _session_owner_dead "$cur" "$_session_lock_pid" "$_session_lock_ns"; then
      # Only the holder of the claim named after this dead owner may remove its
      # lock, and only if the lock still names that owner: a late reclaimer
      # re-reads a newer owner's line and removes nothing.
      owner_state="owner dead, reclaim claim held elsewhere"
      claim="$lock.reap.${cur//[^A-Za-z0-9]/_}"
      if _session_excl_create "$claim" "$_session_lock_me"; then
        chk=; read -r chk 2>/dev/null < "$lock"
        if [ "$chk" = "$cur" ]; then
          if ! rm -f "$lock"; then
            rm -f "$claim"
            _session_record_refuse record_unwritable "$record" "cannot remove stale lock $lock" || return 4
          fi
          rm -f "$record.tmp.${cur//[^A-Za-z0-9]/_}"
        fi
        rm -f "$claim"
        left=$((left - 1))
        [ "$left" -gt 0 ] || _session_record_refuse lock_timeout "$record" "$lock contention exceeded ${wait}s (dead-owner reclaim exhausted wait)" || return 4
        continue
      fi
    fi
    [ "$left" -gt 0 ] || _session_record_refuse lock_timeout "$record" "$lock held for ${wait}s (owner='${cur:-none recorded}' $owner_state)" || return 4
    left=$((left - 1)); sleep 0.05
  done
}

_session_record_owns() { local cur=; read -r cur 2>/dev/null < "$1.lock"; [ -n "$_session_lock_me" ] && [ "$cur" = "$_session_lock_me" ]; }
_session_record_unlock() { _session_record_owns "$1" && rm -f "$1.lock"; _session_lock_me=; }

session_record_update() { # <record> <precondition> <filter> [jq-args...]
  [ $# -ge 3 ] || { echo "usage: session_record_update <record> <precondition> <filter> [jq-args...]" >&2; return 3; }
  local record="$1" pre="$2" filter="$3" cur tmp rc mv_error _session_lock_me=
  shift 3   # _session_lock_me: set by the lock, read by unlock (dynamic scope)
  command -v jq >/dev/null 2>&1 || { _session_record_refuse jq_missing "$record" "jq is required to write the record"; return 4; }
  _session_record_lock "$record" || return 4

  # Read once, under the lock. Absent reads as an empty schema-1 record.
  if [ -e "$record" ]; then
    cur=$(cat "$record" 2>/dev/null) \
      || { _session_record_unlock "$record"; _session_record_refuse record_unreadable "$record" "cannot read"; return 4; }
    printf '%s' "$cur" | jq -e 'type=="object"' >/dev/null 2>&1 \
      || { _session_record_unlock "$record"; _session_record_refuse record_unreadable "$record" "not a JSON object"; return 4; }
    printf '%s' "$cur" | jq -e --argjson s "$SESSION_RECORD_SCHEMA" '.schema == $s' >/dev/null 2>&1 \
      || { _session_record_unlock "$record"; _session_record_refuse schema_mismatch "$record" "schema is not $SESSION_RECORD_SCHEMA"; return 4; }
  else
    cur="{\"schema\":$SESSION_RECORD_SCHEMA}"
  fi

  rc=0; printf '%s' "$cur" | jq -e "$@" "$pre" >/dev/null || rc=$?
  case "$rc" in
    0) ;;
    1) _session_record_unlock "$record"; return 1 ;;
    *) _session_record_unlock "$record"; _session_record_refuse precondition_invalid "$record" "jq exit $rc"; return 4 ;;
  esac

  tmp="$record.tmp.${_session_lock_me//[^A-Za-z0-9]/_}"   # per owner: subshells share $$
  if ! _session_excl_create "$tmp" ""; then
    _session_record_unlock "$record"; _session_record_refuse record_unwritable "$record" "cannot create $tmp"; return 4
  fi
  rc=0; printf '%s' "$cur" | jq "$@" "$filter" >| "$tmp" || rc=$?
  if [ "$rc" -ne 0 ]; then
    rm -f "$tmp"; _session_record_unlock "$record"; _session_record_refuse filter_invalid "$record" "jq exit $rc"; return 4
  fi
  if [ ! -s "$tmp" ]; then
    rm -f "$tmp"; _session_record_unlock "$record"; _session_record_refuse filter_empty "$record" "filter produced no output"; return 4
  fi
  if ! jq -s -e --argjson s "$SESSION_RECORD_SCHEMA" 'length == 1 and (.[0] | type) == "object" and .[0].schema == $s' "$tmp" >/dev/null 2>&1; then
    rm -f "$tmp"; _session_record_unlock "$record"; _session_record_refuse filter_invalid "$record" "result is not exactly one schema-$SESSION_RECORD_SCHEMA object"; return 4
  fi
  if ! _session_record_owns "$record"; then   # tripwire: should never fire
    rm -f "$tmp"; _session_lock_me=
    _session_record_refuse lock_lost "$record" "lock no longer names this writer; nothing written"; return 4
  fi
  if mv_error=$(mv -f "$tmp" "$record" 2>&1); then
    :
  else
    rc=$?
    rm -f "$tmp"; _session_record_unlock "$record"
    _session_record_refuse record_unwritable "$record" "cannot rename over the record (mv exit $rc${mv_error:+: $mv_error})"; return 4
  fi
  _session_record_unlock "$record"
}

# ---- Readers (ticket 01, work/session-management-followups). The owner is
# the record's `session` block while `ended` is null; it is alive while its
# process id is running and was started when `pid_start` says (pids are
# recycled, so the start time is part of the identity). A block with no pid
# (a runtime without a process of its own) falls back to its transcript's age
# against the stale window, as the retired lock did. Mirrors owner_live() in
# scripts/context-budget.sh, which cannot be sourced (it dispatches on execution).

session_record_owner() { # <record>; prints the open `session` block / 1 no owner (silent)
  [ $# -eq 1 ] || { echo "usage: session_record_owner <record>" >&2; return 3; }
  local out
  [ -f "$1" ] || return 1
  out=$(jq -c 'if type == "object" and (.session | type) == "object" and .session.ended == null
               then .session else empty end' "$1" 2>/dev/null) || return 1
  [ -n "$out" ] || return 1
  printf '%s\n' "$out"
}

session_owner_live() { # <session-block-json> [stale-secs, default 10800]; 0 live / 1 dead or unknowable
  [ $# -ge 1 ] || { echo "usage: session_owner_live <session-json> [stale-secs]" >&2; return 3; }
  local pid pstart cur af mt stale="${2:-10800}"
  printf '%s' "$1" | jq -e '.ended == null' >/dev/null 2>&1 || return 1
  pid=$(printf '%s' "$1" | jq -r '.pid // empty' 2>/dev/null)
  pstart=$(printf '%s' "$1" | jq -r '.pid_start // empty' 2>/dev/null)
  if [ -n "$pid" ]; then
    kill -0 "$pid" 2>/dev/null || return 1
    cur=$(ps -o lstart= -p "$pid" 2>/dev/null | sed 's/^ *//;s/ *$//')
    [ -n "$cur" ] && [ "$cur" = "$pstart" ]
    return
  fi
  af=$(printf '%s' "$1" | jq -r '.artifact // empty' 2>/dev/null)
  [ -n "$af" ] && [ -f "$af" ] || return 1
  mt=$(stat -f%m "$af" 2>/dev/null || stat -c%Y "$af" 2>/dev/null) || return 1
  [ $(( $(date +%s) - mt )) -lt "$stale" ]
}
