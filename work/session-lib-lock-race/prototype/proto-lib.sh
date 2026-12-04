# Prototype of the proposed lock protocol (scratch only). Sources the real lib, overrides 3 functions.
. /Users/kashif/Developer/experiments/ai-workspace-template/scripts/lib/session-lib.sh

_session_excl_create() { # <path> <line>; 0 only if this call created the file (bash open(O_CREAT|O_EXCL), no external tool)
  local had=0 rc=0
  case $- in *C*) had=1 ;; esac
  set -C
  { printf '%s\n' "$2" > "$1"; } 2>/dev/null || rc=1
  [ "$had" -eq 1 ] || set +C
  return $rc
}

_session_ps_start() { ps -o stat= -o lstart= -p "$1" 2>/dev/null | sed 's/^ *//;s/ *$//'; }

_session_lock_token() { # sets _session_lock_me="v1 <host> <pid> <rand> <lstart>" and _session_lock_pid for the calling (sub)shell.
  # Must NOT be called inside $(...): the pid wanted is the caller's, not a command substitution's.
  local st
  _session_lock_pid="${BASHPID:-$(exec sh -c 'echo "$PPID"')}"
  st=$(_session_ps_start "$_session_lock_pid"); st="${st#* }"; st="${st#"${st%%[! ]*}"}"
  [ -n "$_session_lock_pid" ] && [ -n "$st" ] || return 1
  _session_lock_me="v1 ${HOSTNAME:-localhost} $_session_lock_pid $RANDOM$RANDOM $st"
}

_session_owner_dead() { # <token line> <my pid>; 0 only when the owner is provably gone
  local ver host pid rnd start cur state
  read -r ver host pid rnd start <<EOT
$1
EOT
  [ "$ver" = v1 ] && [ -n "$pid" ] && [ -n "$start" ] || return 1      # no parsable owner: never "dead"
  [ "$host" = "${HOSTNAME:-localhost}" ] || return 1                     # another host/container: cannot judge
  cur=$(_session_ps_start "$pid")
  if [ -n "$cur" ]; then
    state="${cur%% *}"; cur="${cur#* }"; cur="${cur#"${cur%%[! ]*}"}"
    case "$state" in Z*) return 0 ;; esac                                # zombie: killed, not yet reaped
    [ "$cur" != "$start" ]; return                                       # same pid, other start = recycled
  fi
  [ -n "$(_session_ps_start "$2")" ]                                     # ps can see me, so "no such pid" is real
}

_session_record_lock() { # <record>; sets _session_lock_me (caller's local); 0 held / 4 refused
  local record="$1" lock="$1.lock" wait="${SESSION_RECORD_LOCK_WAIT_SECS:-15}"
  local left dir cur chk claim mypid verdict _session_lock_pid
  _session_lock_token || { _session_record_refuse lock_unavailable "$record" "cannot identify this process (ps)"; return 4; }
  mypid="$_session_lock_pid"
  left=$((wait * 20))
  while :; do
    if _session_excl_create "$lock" "$_session_lock_me"; then
      cur=; read -r cur < "$lock" 2>/dev/null
      [ "$cur" = "$_session_lock_me" ] && return 0      # the file's content, not an exit status, says who holds it
    fi
    verdict="absent"
    if [ ! -e "$lock" ]; then
      dir="$(dirname "$record")"
      { [ -d "$dir" ] && [ -w "$dir" ]; } || _session_record_refuse record_unwritable "$record" "cannot create $lock" || return 4
      [ "$left" -gt 0 ] || _session_record_refuse lock_timeout "$record" "$lock contention exceeded ${wait}s (lock absent at final check)" || return 4
      left=$((left - 1)); continue
    fi
    cur=; [ -f "$lock" ] && read -r cur < "$lock" 2>/dev/null
    verdict="owner alive or unknown"
    if [ -n "$cur" ] && _session_owner_dead "$cur" "$mypid"; then
      verdict="owner dead, reclaim in progress elsewhere"
      claim="$lock.reap.${cur//[^A-Za-z0-9]/_}"
      if _session_excl_create "$claim" "$_session_lock_me"; then
        chk=; read -r chk < "$lock" 2>/dev/null
        [ "$chk" = "$cur" ] && rm -f "$lock" "$record.tmp.${cur//[^A-Za-z0-9]/_}"
        rm -f "$claim"
        left=$((left - 1)); continue
      fi
    fi
    [ "$left" -gt 0 ] || _session_record_refuse lock_timeout "$record" "$lock held for ${wait}s (owner='${cur:-none recorded}' $verdict)" || return 4
    left=$((left - 1)); sleep 0.05
  done
}

_session_record_owns() { local cur=; read -r cur < "$1.lock" 2>/dev/null; [ -n "$_session_lock_me" ] && [ "$cur" = "$_session_lock_me" ]; }
_session_record_unlock() { _session_record_owns "$1" && rm -f "$1.lock"; _session_lock_me=; }

session_record_update() { # <record> <precondition> <filter> [jq-args...]
  [ $# -ge 3 ] || { echo "usage" >&2; return 3; }
  local record="$1" pre="$2" filter="$3" cur tmp rc mv_error _session_lock_me=
  shift 3
  command -v jq >/dev/null 2>&1 || { _session_record_refuse jq_missing "$record" "jq is required to write the record"; return 4; }
  _session_record_lock "$record" || return 4
  if [ -e "$record" ]; then
    cur=$(cat "$record" 2>/dev/null) || { _session_record_unlock "$record"; _session_record_refuse record_unreadable "$record" "cannot read"; return 4; }
    printf '%s' "$cur" | jq -e 'type=="object"' >/dev/null 2>&1 || { _session_record_unlock "$record"; _session_record_refuse record_unreadable "$record" "not a JSON object"; return 4; }
    printf '%s' "$cur" | jq -e --argjson s "$SESSION_RECORD_SCHEMA" '.schema == $s' >/dev/null 2>&1 || { _session_record_unlock "$record"; _session_record_refuse schema_mismatch "$record" "schema"; return 4; }
  else cur="{\"schema\":$SESSION_RECORD_SCHEMA}"; fi
  rc=0; printf '%s' "$cur" | jq -e "$@" "$pre" >/dev/null || rc=$?
  case "$rc" in 0) ;; 1) _session_record_unlock "$record"; return 1 ;; *) _session_record_unlock "$record"; _session_record_refuse precondition_invalid "$record" "jq exit $rc"; return 4 ;; esac
  tmp="$record.tmp.${_session_lock_me//[^A-Za-z0-9]/_}"
  if ! _session_excl_create "$tmp" ""; then
    _session_record_unlock "$record"; _session_record_refuse record_unwritable "$record" "cannot create $tmp"; return 4
  fi
  rc=0; printf '%s' "$cur" | jq "$@" "$filter" >| "$tmp" || rc=$?
  if [ "$rc" -ne 0 ]; then rm -f "$tmp"; _session_record_unlock "$record"; _session_record_refuse filter_invalid "$record" "jq exit $rc"; return 4; fi
  if [ ! -s "$tmp" ]; then rm -f "$tmp"; _session_record_unlock "$record"; _session_record_refuse filter_empty "$record" "filter produced no output"; return 4; fi
  if ! jq -s -e --argjson s "$SESSION_RECORD_SCHEMA" 'length == 1 and (.[0] | type) == "object" and .[0].schema == $s' "$tmp" >/dev/null 2>&1; then
    rm -f "$tmp"; _session_record_unlock "$record"; _session_record_refuse filter_invalid "$record" "result is not one object"; return 4; fi
  if ! _session_record_owns "$record"; then
    rm -f "$tmp"; _session_lock_me=; _session_record_refuse lock_lost "$record" "lock no longer names this writer; nothing written"; return 4; fi
  if mv_error=$(mv -f "$tmp" "$record" 2>&1); then :; else
    rc=$?; rm -f "$tmp"; _session_record_unlock "$record"
    _session_record_refuse record_unwritable "$record" "cannot rename over the record (mv exit $rc${mv_error:+: $mv_error})"; return 4; fi
  _session_record_unlock "$record"
}
