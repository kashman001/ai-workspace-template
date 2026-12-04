# session-lib lock race: problem, proposed fix, and tests

Scope: `session_record_update` in `scripts/lib/session-lib.sh`. This is a proposal, not a patch.
A scratch prototype of the protocol exists and was exercised on macOS bash 3.2 only
(`/private/tmp/claude-501/s/030180239932/scratchpad/proto-lib.sh`); results are in section 5.
Nothing here has been run on Linux yet.

---

## 1. Problem diagram

### 1a. How uutils `mkdir` grants the lock twice

uutils `mkdir` 0.2.2 to 0.10.0 (Ubuntu 26.04 ships 0.10.0) does three separate steps for a plain
`mkdir DIR`, and reports success if the directory exists at the end, whoever made it.

```
 Writer A (subshell, $$=P)        filesystem: REC.lock        Writer B (subshell, $$=P)
 ─────────────────────────        ────────────────────        ─────────────────────────
                                   (absent: C just unlocked)
 mkdir REC.lock
   1. exists()?  ── no ─────────▶  absent
                                                               mkdir REC.lock
                                   absent  ◀──────── no ────     1. exists()?
                                   CREATED ◀────────────────     2. mkdir(2) = OK
                                                                  exit 0   → B "holds" lock
   2. mkdir(2) = EEXIST ────────▶  exists
   3. is_dir()? yes ⇒ exit 0
 A "holds" lock too
                     ══ both writers are now inside the critical section ══
```

BSD and GNU `mkdir` are a bare `mkdir(2)`, so step 2's EEXIST is a failure there. That is why macOS never reproduced it.

### 1b. What the shared temp file turns that into

Both subshells inherit the parent's `$$`, so both use `REC.tmp.P`.

```
 LOUD outcome (S8a + S8c fail)                  SILENT outcome (only S8c fails)
 ─────────────────────────────                  ───────────────────────────────
 A: read seq = n                                A: read seq = n
 B: read seq = n                                B: read seq = n
 A: jq > REC.tmp.P        (n+1)                 A: jq > REC.tmp.P       (n+1)
 B: jq > REC.tmp.P        (n+1, same file)      A: mv REC.tmp.P REC     ok, seq = n+1
 A: mv REC.tmp.P REC      ok, seq = n+1         B: : > REC.tmp.P        (recreates it)
 B: mv REC.tmp.P REC      ENOENT                B: jq > REC.tmp.P       (n+1 again)
    → rc 4 record_unwritable                    B: mv REC.tmp.P REC     ok, seq = n+1
 Result: one refusal, seq short by 1            Result: every rc is 0, seq short by 1
```

A third shape: B truncates the temp (`: > tmp`) while A is validating it, giving `filter_empty` or `filter_invalid`.

### 1c. How the unconditional unlock cascades

`_session_record_unlock` is `rmdir REC.lock` with no check of who holds it.

```
 A and B both inside (from 1a)
 A: finishes, rmdir REC.lock          → lock gone while B is still inside
 C: mkdir REC.lock = OK               → C enters; now B and C overlap
 B: finishes, rmdir REC.lock          → removes C's lock
 D: mkdir REC.lock = OK               → D enters; now C and D overlap   … and so on
```

One double grant can therefore cost several increments in one run.

### 1d. The second, independent hole: reclaim by age

```
 Owner A: takes lock at t0, then is paused (SIGSTOP, swap, slow runner) past 10 s
 Waiter B: stat lock → age ≥ 10 s → rmdir lock → mkdir lock → writes
 Owner A: resumes, still believes it holds the lock, writes → B's update or A's is lost
```

This did not cause the CI failures (the whole test took 5 s) but it is the same class of bug.

---

## 2. Proposed solution

### 2a. The protocol in plain terms

1. **The lock is a regular file, `REC.lock`, created by bash itself.** With `set -C` (noclobber), bash's
   `>` redirection opens a missing file with `open(O_CREAT|O_EXCL)`. That is one kernel call inside the
   shell: no `mkdir`, no coreutils, same code path on bash 3.2 and 5.x.
2. **The lock file holds one line naming its owner:** `v1 <host> <pid> <random> <process start time>`.
   The pid is the writer's real process id, not `$$`, so sibling subshells get different owners.
3. **The file's content decides who holds the lock, not an exit status.** After creating it, the writer
   reads it back and proceeds only if the line is its own.
4. **Unlock removes the file only if it still holds the caller's line.**
5. **A lock is reclaimed only when its owner is provably dead:** same host, and `ps` reports no such pid,
   a zombie, or the same pid with a different start time (recycled). Age is never consulted. If `ps`
   cannot answer, the answer is "not dead".
6. **Reclaim goes through a claim file named after the dead owner,** `REC.lock.reap.<dead owner line>`,
   created with the same exclusive primitive. The claim holder re-reads the lock, removes it only if it
   still names that dead owner, removes the dead owner's temp, then removes the claim. It then competes
   for the lock like anyone else.
7. **The temp file is unique per writer** (`REC.tmp.<owner line, sanitised>`), created exclusively in the
   record's directory. Defense in depth only.
8. **Just before the rename, the writer re-checks that the lock still names it.** If not, it refuses
   (`lock_lost`) and writes nothing. This should never fire; it is a tripwire.
9. The `mv` error capture and the timeout details stay. The timeout message now prints the owner line
   and the liveness verdict instead of mtime and age.

### 2b. Key code shape (sketch)

```bash
_session_excl_create() { # <path> <line>; 0 only if THIS call created the file
  local had=0 rc=0
  case $- in *C*) had=1 ;; esac            # preserve the caller's noclobber setting
  set -C
  { printf '%s\n' "$2" > "$1"; } 2>/dev/null || rc=1
  [ "$had" -eq 1 ] || set +C
  return $rc
}

_session_lock_token() { # sets _session_lock_me / _session_lock_pid. Never call inside $(...)
  local st
  _session_lock_pid="${BASHPID:-$(exec sh -c 'echo "$PPID"')}"   # bash 3.2 has no BASHPID
  st=$(ps -o lstart= -p "$_session_lock_pid" | trim)
  _session_lock_me="v1 ${HOSTNAME:-localhost} $_session_lock_pid $RANDOM$RANDOM ${st:-unknown}"
}

_session_owner_dead() { # <owner line> <my pid>; 0 only when provably dead
  parse ver host pid rnd start                 || return 1   # empty or garbled: never "dead"
  [ "$host" = "$HOSTNAME" ] && [ "$start" != unknown ] || return 1
  cur=$(ps -o stat= -o lstart= -p "$pid")
  if [ -n "$cur" ]; then zombie → return 0; [ "$cur_start" != "$start" ]; return; fi
  [ -n "$(ps -o lstart= -p "$mypid")" ]        # ps can see me, so "no such pid" is trustworthy
}

_session_record_lock() {
  _session_lock_token
  while :; do
    if _session_excl_create "$lock" "$_session_lock_me"; then
      read -r cur < "$lock"; [ "$cur" = "$_session_lock_me" ] && return 0
    fi
    if [ ! -e "$lock" ]; then  # lost a race, or the directory refuses: same checks and budget as today
      ...; continue
    fi
    cur=; [ -f "$lock" ] && read -r cur < "$lock"
    if [ -n "$cur" ] && _session_owner_dead "$cur" "$_session_lock_pid"; then
      claim="$lock.reap.${cur//[^A-Za-z0-9]/_}"
      if _session_excl_create "$claim" "$_session_lock_me"; then
        read -r chk < "$lock"
        [ "$chk" = "$cur" ] && rm -f "$lock" "$record.tmp.${cur//[^A-Za-z0-9]/_}"
        rm -f "$claim"; left=$((left - 1)); continue
      fi
    fi
    [ "$left" -gt 0 ] || refuse lock_timeout "... (owner='$cur' <verdict>)" || return 4
    left=$((left - 1)); sleep 0.05
  done
}

_session_record_owns()   { local cur=; read -r cur < "$1.lock" 2>/dev/null
                           [ -n "$_session_lock_me" ] && [ "$cur" = "$_session_lock_me" ]; }
_session_record_unlock() { _session_record_owns "$1" && rm -f "$1.lock"; _session_lock_me=; }

# in session_record_update:
local _session_lock_me=                       # dynamic scope: lock sets it, unlock reads it
tmp="$record.tmp.${_session_lock_me//[^A-Za-z0-9]/_}"
_session_excl_create "$tmp" "" || refuse record_unwritable ...
... jq "$@" "$filter" >| "$tmp"               # >| so a caller's own `set -C` cannot break the write
_session_record_owns "$record" || { rm -f "$tmp"; refuse lock_lost ...; return 4; }
mv_error=$(mv -f "$tmp" "$record" 2>&1) ...   # unchanged diagnostics
```

Two traps found while prototyping, both worth a comment in the real code:
- `_session_lock_token` must not run inside `$(...)`. In bash 3.2 the `$PPID` trick then returns the
  command substitution's pid, which is already dead.
- `$$` and `kill -0` are both wrong here: `$$` is the parent's pid in a subshell, and `kill -0` reports a
  live process owned by another user as dead (EPERM).

### 2c. Why it is correct

- **One holder at a time.** `open(O_EXCL)` succeeds for exactly one process while the file exists. Even
  if a tool or shell lied about that, the read-back makes a writer proceed only when the file names it,
  and the pre-rename check repeats that at the last moment.
- **A live owner's lock is never removed.** Only two things remove a lock that names owner X: X's own
  unlock, and the holder of the claim for X after re-reading the lock and seeing X. Claims are only
  attempted once X is provably dead. A paused or slow owner is alive, so waiters just time out.
- **Two reclaimers cannot remove a newer lock.** The claim name is derived from the dead owner's line,
  so at most one process holds the claim for X. Once it has removed X's lock, no later lock can equal
  X's line (pid plus start time plus random), so a late reclaimer's re-read fails and it removes nothing.
- **Shared `$$` no longer matters.** Temp names come from the real pid.
- **It fails closed.** Every uncertain case (no `ps`, other host, empty lock, leftover claim) means
  "wait, then `lock_timeout` with the owner line printed", never "delete".

### 2d. Known limits, stated plainly

- **Two rare states need a human `rm`.** (1) A writer killed in the microseconds between creating the
  lock file and writing its line leaves an empty lock. (2) A reclaimer killed in the milliseconds it
  holds a claim leaves `REC.lock.reap.*`. Both surface as `lock_timeout` naming the file. Auto-removing
  either would reintroduce a delete-on-guess rule.
- **A killed writer is a zombie until its parent reaps it.** `ps` state `Z` is treated as dead.
- **Without a usable `ps`** (some minimal containers) locking still works; dead-owner recovery does not.
  The prototype refuses in that case; the sketch above degrades to `start=unknown` instead. Pick one.
- **Cost:** about three extra short forks per update (`sh` for the pid on bash 3.2, `ps`, `sed`).
- **Old and new versions running at once are safe but noisy.** An old writer meeting a lock *file* refuses
  `record_unwritable`; a new writer meeting a lock *directory* waits and times out. Neither deletes the
  other's lock. Keeping the same path `REC.lock` is what makes them exclude each other.
- `SESSION_RECORD_LOCK_STALE_SECS` has no meaning any more and should be retired from the header.

### 2e. Rejected alternatives

| Alternative | Why not |
|---|---|
| Keep `mkdir`, pin GNU `mkdir` on PATH | Fixes one runner image, not the design. Downloaders on Ubuntu 25.10+ still get uutils. Leaves age-based reclaim and the unowned unlock untouched. |
| Keep `mkdir`, add an owner file inside the directory and verify | Works only with a "create my marker, then check I am alone, else back off" dance. More states (directory without marker, marker without owner) than a single file, for no gain. |
| Hard `flock(1)` | Absent on stock macOS, so it would need this protocol as the fallback anyway: two lock paths to test, and the two would not exclude each other. Its real advantage (kernel releases on death) does not justify that. |
| `ln` hard link of a prepared owner file, verified with `-ef` | The strongest alternative: content and creation are atomic, so no empty-lock state. Rejected because it trusts an external tool again (uutils `ln` has its own pre-checks), fails on filesystems without hard links, and leaves a per-writer file to clean. Worth revisiting if the empty-lock limit ever bites. |
| `ln -s <owner> REC.lock` | Atomic with content too, but needs `ln` and `readlink`, and symlink locks confuse backup and sync tools. Same external-tool objection. |
| noclobber file **without** owner identity | Gives exclusion but no safe unlock and no crash recovery: back to deleting by age. The chosen design is noclobber *plus* identity. |
| python / perl helper using `fcntl` or `O_EXCL` | New runtime dependency for a bash 3.2 library, a process start per update, and neither is guaranteed on a downloader's machine (macOS no longer promises python). |
| Retry the update on failure | Hides the loud outcome and cannot see the silent one. Explicitly out of bounds for S8. |

---

## 3. Solution diagram

### 3a. The same race under the new protocol

```
 Writer A (pid 101)               REC.lock (regular file)        Writer B (pid 102)
 ──────────────────               ───────────────────────        ──────────────────
                                   absent
 set -C; printf A > REC.lock                                      set -C; printf B > REC.lock
   open(O_CREAT|O_EXCL) = OK ───▶  "v1 host 101 r1 start"  ◀────    open(O_CREAT|O_EXCL) = EEXIST
 read back = mine → HELD                                          create failed
 read seq = n                                                     read lock: owner 101, alive → sleep
 jq >| REC.tmp.<101…>                                             (poll)
 lock still mine? yes
 mv REC.tmp.<101…> REC   seq = n+1
 lock mine? yes → rm REC.lock ──▶  absent
                                   "v1 host 102 r2 start"  ◀────  open(O_EXCL) = OK, read back = mine
                                                                  read seq = n+1 … mv … seq = n+2
```

There is no "exists, so succeed" step anywhere, and the two temp files have different names.

### 3b. Owner alive but paused, lock very old

```
 Owner A: holds lock, SIGSTOP for an hour
 Waiter B: create fails → owner line → ps: pid alive, same start → NOT dead
           → poll until WAIT_SECS → rc 4 lock_timeout (owner='v1 host 101 …' owner alive or unknown)
           → lock untouched, record untouched
 Owner A: SIGCONT → lock still names A → mv → unlock
```

### 3c. Owner dead: crash recovery

```
 Owner A (pid 101): takes lock, creates REC.tmp.<101…>, is killed -9
     left behind:  REC.lock = "v1 host 101 r1 start"      REC.tmp.<101…>

 Writer B: create fails → owner 101 → ps: no such pid (and ps can see B) → DEAD
           create REC.lock.reap.<101…>  (O_EXCL)  = OK      ← B is the only reclaimer of 101
           re-read REC.lock: still 101's line → rm REC.lock REC.tmp.<101…>
           rm REC.lock.reap.<101…>
           loop: create REC.lock = OK → write → unlock            (prototype: recovered in < 1 s)
```

### 3d. Two reclaimers competing for one dead lock

```
 B and C both judge owner 101 dead.
 B: create reap.<101…> = OK            C: create reap.<101…> = EEXIST → sleep, poll
 B: re-read lock = 101 → rm lock
 B: rm reap.<101…>
 B: create REC.lock = OK (owner B)
                                        C: (late) create reap.<101…> = OK
                                        C: re-read lock = B's line ≠ 101 → removes NOTHING
                                        C: rm reap.<101…>; sees owner B alive → waits its turn
```

Under today's code the equivalent of C's last step is an unconditional `rmdir` of B's live lock.

---

## 4. Tests

S8 stays as it is: exact count, per-writer return codes, no retry.

### New tests (each must be red on the current code)

| # | Test | How it forces the case | Red on current code because |
|---|---|---|---|
| N1 | **Non-atomic `mkdir` shadow** (uutils behaviour on macOS) | In each S8-shaped writer: `mkdir() { [ -e "$1" ] && return 1; command mkdir "$1" 2>/dev/null \|\| [ -d "$1" ]; }`, then 3 writers x 20 increments, exact count | Double grants. **Measured red: 18 of 20 runs failed on macOS.** |
| N2 | **Shared-`$$` subshells get distinct temps** | Two subshell writers with an `mv` shadow that logs its source path; assert the two paths differ and both contain no bare `$$`-only name | Both log `REC.tmp.$$`. Red by construction (not run). |
| N3 | **Paused live owner, old lock** | Holder blocks inside the critical section via an `mv` shadow; `touch -t 202001010000 REC.lock`; SIGSTOP holder; waiter with `WAIT_SECS=2` must get rc 4 `lock_timeout`; after SIGCONT the holder returns 0 and seq reflects only the holder | Waiter steals by age and returns 0; holder then fails its rename. **Measured red** (waiter rc 0, owner rc 4). |
| N4 | **Crash recovery** | Same holder, `kill -9` it and `wait` it; next writer with default settings must return 0 within 3 s; no lock, temp, or claim left | No recovery until the lock is 10 s old. **Measured red** (rc 4 `lock_timeout` with `WAIT_SECS=4`, lock and temp left behind). |
| N5 | **Competing reclaim of one dead lock** | Plant a lock for a dead owner; 5 writers x 10 increments behind a start barrier; exact count 50, all rc 0, nothing left over | Measured red, but for a shallow reason: the current code refuses a file at the lock path. See N6 for the real hazard. |
| N6 | **Late reclaimer must not remove a newer live lock** | One writer is delayed between judging the old lock and removing it (shadow `date` for the current code, `ps` for the new), while a second reclaims, takes the lock, and holds it via an `mv` shadow; assert the holder's lock survives and its write lands | The delayed writer's `rmdir` removes the new live lock. Red by reading (not run). |
| N7 | **Unlock releases only its own lock** | During the critical section the lock is swapped for a foreign live owner; assert the foreign lock still exists afterwards and the writer refused `lock_lost` with the record unchanged | `rmdir` removes whatever is there. Red by reading (not run). |
| N8 | **Ownerless lock is never deleted** | Empty `REC.lock`; writer with `WAIT_SECS=1` gets `lock_timeout` naming the file; file still present | Currently refuses `record_unwritable` (S10o). Changes meaning rather than strictly red. |
| N9 | **Leftover claim fails closed** | Dead-owner lock plus a pre-existing `REC.lock.reap.<owner>`; writer times out; neither file removed | New behaviour; no current equivalent. |

### Existing tests that must change

- **S10c/S10d** (lock aged with `touch -t` is reclaimed): this asserts the behaviour being removed. Replace with N3 and N4.
- **S10g2** asserts `stale_after=10s` in the timeout text: update to the new owner/verdict wording.
- **S10i, S10r** shadow `mkdir`/`dirname`: the paths they pin no longer exist. Re-express against the new create primitive (a create that loses once; a lock that appears between the two checks).
- **S10o/S10p** (a file at the lock path is `record_unwritable`): becomes N8.
- **S10a, S10f** plant a lock *directory*: decide whether they should plant a lock file with a live owner instead. A directory still waits and times out under the new code.
- **S11** symlinks a fixed tool list into a bare PATH: add `ps`, `sed`, `sh`.
- `no_leftovers` should also reject `REC.lock.reap.*`.

### Platform coverage

Run the suite on macOS bash 3.2 and on Linux CI (ubuntu-26.04, uutils). Also run S8 in a loop there (success criterion: 200 consecutive passes on macOS).

---

## 5. What was actually run (macOS, bash 3.2.57, scratch files only)

| Check | Command (in the scratchpad directory) | Result |
|---|---|---|
| noclobber create is exclusive | `bash excl-race.sh 8 300` (8 processes race, 300 rounds) | exactly one winner in 300 of 300 rounds |
| Prototype, S8 shape | `bash s8.sh proto-lib.sh 20 3`, 20 runs | 20 of 20 OK |
| Prototype, heavier | `bash s8.sh proto-lib.sh 30 6`, 5 runs | 5 of 5 OK |
| Prototype with the `mkdir` shadow present | `bash t-shadow.sh proto-lib.sh shadow 20 3`, 20 runs | 20 of 20 OK (it no longer calls `mkdir`) |
| Prototype, 5 writers racing to reclaim a dead owner's lock | `bash t-shadow.sh proto-lib.sh dead 10 5`, 10 runs | 10 of 10 OK |
| Prototype, crash recovery and paused owner | `bash t-crash.sh proto-lib.sh` | recovered in under 1 s, nothing left; paused owner kept its lock, waiter timed out |
| Current code with the `mkdir` shadow | `bash t-shadow.sh <repo>/scripts/lib/session-lib.sh shadow 20 3`, 20 runs | 18 of 20 failed (`record_unwritable`, `filter_empty`, `filter_invalid`) |
| Current code, crash recovery and paused owner | `bash t-crash.sh <repo>/scripts/lib/session-lib.sh` | no recovery in 4 s; aged lock stolen from a live owner |

### Not yet verified

- Anything on Linux: bash 5.3 noclobber behaviour (by reading its source it uses `O_EXCL` as 3.2 does), procps `ps -o stat= -o lstart=` output, and the prototype under uutils. The ubuntu:26.04 container used for the confirmation is the place to run `s8.sh proto-lib.sh` and `t-crash.sh proto-lib.sh`.
- N2, N6, N7, N9 are designed, not run.
- The prototype was not run against the real `test-session-lib.sh`; the S10 changes above are from reading.
- Behaviour on network filesystems and across containers sharing a work directory (the host field makes these fail closed, untested).
