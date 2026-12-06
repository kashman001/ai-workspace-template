# Per-item WARN/STOP thresholds — design

Status: design only, nothing implemented. For the implementer of the PR #79 review fix
(Sourcery: the documented per-item threshold override is not read by any script).

## Goal

`work/<item>/context-budget.env` may set `CONTEXT_DUMB_ZONE_TOKENS` (STOP) and/or
`CONTEXT_DUMB_ZONE_WARN_TOKENS` (WARN). Every place that grades a session then uses the
values of the item that session is bound to. No item bound, or no item file: today's
behaviour, unchanged.

## What exists today (verified on disk)

| Reader | Where WARN/STOP come from today |
|---|---|
| `scripts/context-budget.sh` lines 59–72 | explicit env > root `context-budget.env` > 200000 / 80% |
| `scripts/fleet.sh` lines 44–54 | its own copy of the same block |
| `scripts/hooks/context-budget-hook-lib.sh` (`budget_hook_check`) | none of its own: runs `context-budget.sh check --runtime R [--transcript T] --quiet` and parses `threshold=` from the line |
| `scripts/statusline-context-budget.sh` line 58 | none of its own: reads `.threshold` from the session's last ledger row |
| `scripts/launch-next-session.sh` 154–172, `scripts/session-loop.sh` 62–89 | source root then item file, but only to stop a sourced value overwriting an **exported** one. Neither script grades anything, and neither exports a file value to the child (the files use plain assignments; no `set -a`) |
| `scripts/hooks/context-budget-precompact-hook.sh` | the per-item precedent, for `CONTEXT_BLOCK_AUTOCOMPACT` only |

There is no shared per-item reader: each script that honours the item file
(`launch-next-session.sh`, `session-loop.sh`, the precompact hook) sources it inline.
`git grep -n DUMB_ZONE` finds no other reader in `scripts/` or `skills/`.

## Design

### One resolver: the measurer

All grading already funnels through `context-budget.sh` (hooks and statusline consume its
output). So the item lookup goes in **one new function in `context-budget.sh`**, and
`fleet.sh` stops computing thresholds and takes them from the measurer's output line, the
same way it already takes session identity ("ask it rather than carry a copy").

No new file under `scripts/lib/`, and not in `scripts/lib/session-lib.sh`: after this
change only one script needs the logic, and several test harnesses copy scripts one by
one (`test-fleet-children.sh` copies only `context-budget.sh` and `fleet.sh`).

### Where the project comes from

New function `apply_item_thresholds`, called once `RUNTIME` and `SESSION_ID` are known.
It picks the item in this order and stops at the first hit:

1. `--project <item>` when given (the existing `resolve_own_project` idiom: flag, then record).
2. `.project` of the session's own registry record,
   `$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json`. `register` stamps it only for the item
   the session owns.
3. If that record has `.parent_session_id`: the parent's record's `.project`, via the
   existing `parent_record_path` (a registered child never owns an item; it is graded on
   its parent's scale).
4. Nothing: return, leaving the global `THRESHOLD`/`WARN` from lines 70–71.

Never a guess from mtimes or the cwd. A missing `work/<item>/context-budget.env` is also "return".

Call sites in `context-budget.sh`:

| Subcommand | Where | Session graded |
|---|---|---|
| `check` | dispatch line 1181, between `resolve_session` and `emit_check` | self; with `--session-id`, the pinned session (its record, so a supervisor grades its child on the child's item); with `--transcript` (the hook path), the id derived from the artifact |
| `record` | `cmd_record`, right after `resolve_session` | self or pinned |
| `watch` | `cmd_watch`, after `resolve_session`, before the `note` | resolved once at start |
| `register` | `cmd_register`, after the registry record is written (line ~1017) and before the `method=deferred` line (1022) and `emit_check` | uses the binding just made: `PROJECT` is `$BOUND` there, so a refused `--project X` (owner live) grades on global, matching what later `record` calls will see |

A session started by the `SessionStart` hook registers project-less and is on the global
pair until it runs `register --project <item>` (every launcher's first action) or is bound
through `TF_SESSION_PROJECT`. The docs must say this.

Other readers:

- **Vendor hooks** (`scripts/hooks/*`, `context-budget-hook-lib.sh`): no code change. The
  WARN/STOP message text prints the `threshold=` it parsed, so it shows the item's value.
- **Statusline**: no code change; its percentage divides by the ledger row's `threshold`.
- **`fleet.sh children`**: delete the threshold block (lines 44–54). In
  `resolve_own_session`, also parse `threshold=` and `warn=` from the measurer's line, and
  forward `--project` when given. In the `--parent-session` branch add
  `"$MEASURER" check --session-id "$PARENT_SESSION" --quiet` and parse the same two fields
  (the parent's record is already required to exist with a readable artifact, so the call
  resolves; exit codes 0/1/2 are the parent's own budget and are ignored, 3 is a `die`).
  Every child of that parent is graded on the parent's item.
- **`launch-next-session.sh`, `session-loop.sh`**: no change.

### Precedence

Per variable: **explicit env > item file > workspace file > built-in default**
(200000; WARN default 80% of the effective STOP).

One pairing rule for the files: **an item file that sets STOP also owns WARN.** If it
sets STOP and no WARN, WARN is 80% of the effective STOP; the workspace file's WARN is
not inherited. An item file that sets only WARN keeps the workspace STOP.

Why not plain per-variable inheritance: the documented use is "put 150000 in the item
file". With the workspace WARN at 160000 that would give WARN 160000 > STOP 150000, and
WARN would never fire. And it is what the workspace file already does: a file with STOP
and no WARN gets 80%.

Not changed: explicit env stays strictly per-variable, as today. An exported STOP with no
exported WARN and no item file still pairs with the workspace file's WARN (the
`session-loop` V2h and `launch-next-session` M1t tests rely on explicit env; do not touch them).

Sketch (bash 3.2; the top-of-file block stays as is and keeps `EXPLICIT_TOTAL`/`EXPLICIT_WARN`):

```sh
apply_item_thresholds() {
  local proj="$PROJECT" rec="$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json" psid prec f iT iW
  [ -n "$proj" ] || proj=$(jq -r '.project // empty' "$rec" 2>/dev/null)
  if [ -z "$proj" ]; then
    psid=$(jq -r '.parent_session_id // empty' "$rec" 2>/dev/null)
    [ -n "$psid" ] && prec=$(parent_record_path "$psid") \
      && proj=$(jq -r '.project // empty' "$prec" 2>/dev/null)
  fi
  f="$WORKSPACE_ROOT/work/$proj/context-budget.env"
  [ -n "$proj" ] && [ -f "$f" ] || return 0
  # Subshell: the item file's other knobs (ROLLOVER_*, CONTEXT_LOCK_STALE_SECS, which is
  # global-only) must not leak into this process.
  read -r iT iW <<EOF
$(unset CONTEXT_DUMB_ZONE_TOKENS CONTEXT_DUMB_ZONE_WARN_TOKENS
  . "$f" >/dev/null 2>&1
  printf '%s %s' "${CONTEXT_DUMB_ZONE_TOKENS:--}" "${CONTEXT_DUMB_ZONE_WARN_TOKENS:--}")
EOF
  [ "$iT" = - ] && iT=""; [ "$iW" = - ] && iW=""
  if [ -n "$iT" ]; then
    [ -n "$EXPLICIT_TOTAL" ] || THRESHOLD="$iT"
    [ -n "$EXPLICIT_WARN" ]  || WARN="${iW:-$(( THRESHOLD * 80 / 100 ))}"
  elif [ -n "$iW" ]; then
    [ -n "$EXPLICIT_WARN" ]  || WARN="$iW"
  fi
}
```

`parent_record_path` is defined at line 677, before any call site runs. Do not move
`PROJECT` (do not assign to it here): `cmd_release`/`cmd_close` and `successor_advisory`
have their own rules for it.

### Ledger and output

`emit_check` prints `threshold=$THRESHOLD warn=$WARN` and `cmd_record` writes
`threshold: $THRESHOLD` into the ledger row; both read the globals at call time. With
`apply_item_thresholds` run before them, the check line, the `method=deferred` register
line, the ledger row, the hook message, the statusline percentage and the `fleet.sh
children` lines all carry the item's value. The ledger has no `warn` or `project` field;
do not add one.

Two sessions bound to different items cannot affect each other: each reads its own
registry record (keyed by runtime and session id) and its own item file, in a subshell,
and writes nothing.

## Test plan (write these first; each "red" row must fail on current `main`)

Harness facts: the suites write a workspace file of `150000` / `120000`. Use item values
far from both (`90000`). Seed registry records by hand
(`$SESS/claude-<sid>.json` with `runtime`, `session_id`, `artifact`, `project`) unless the
row says "real register". Assert on the whole `threshold=N warn=N` pair.

`scripts/tests/test-context-budget-registry.sh` (add a `work/itemA/` with
`CONTEXT_DUMB_ZONE_TOKENS=90000`, and a `work/itemB/` with no env file):

| ID | Case | Expect | Today |
|---|---|---|---|
| T1 | `check`, session bound to itemA, 95000 tokens | `threshold=90000 warn=72000 status=STOP`, exit 2 | red: `threshold=150000`, OK |
| T2 | item sets STOP only (the T1 file), 80000 tokens | `warn=72000 status=WARN`, exit 1 (not the workspace 120000) | red |
| T3 | item sets both `90000` / `60000` | `threshold=90000 warn=60000` | red |
| T4 | item sets WARN only `50000` | `threshold=150000 warn=50000` | red: `warn=120000` |
| T5 | explicit `CONTEXT_DUMB_ZONE_TOKENS=50000`, bound to itemA | `threshold=50000 warn=40000` | red: `warn=120000` |
| T6 | explicit `CONTEXT_DUMB_ZONE_WARN_TOKENS=10000`, bound to itemA | `threshold=90000 warn=10000` | red: `threshold=150000` |
| T7 | two sessions, same token count 95000: `aaa` bound to itemA, `bbb` bound to itemB; run both, then `aaa` again | `aaa` `threshold=90000` STOP both times; `bbb` `threshold=150000` OK | red (`aaa`) |
| T8 | `record` for the itemA session | last ledger row `.threshold == 90000` | red |
| T9 | real `register --project itemA` (transcript present, then a second sid with no transcript) | status line and the `method=deferred` line both `threshold=90000 warn=72000` | red |
| T10 | unregistered session, `check --project itemA` | `threshold=90000` | red |
| T11 | hook invocation: `check --runtime claude --transcript <path> --quiet` with `CLAUDE_CODE_SESSION_ID` unset, record bound to itemA | `threshold=90000` | red |
| T12 | `check --session-id aaa` run from session `bbb`'s environment | `threshold=90000` (the pinned session's item) | red |
| T13 | child record with `parent_session_id` = `aaa` and no `project` | `threshold=90000` | red |
| T14 | item file also sets `CONTEXT_LOCK_STALE_SECS=1` and `ROLLOVER_RELAUNCH=auto`; run `check` | passes T1 and nothing else changes (subshell isolation; pick one observable, e.g. owner-liveness case unchanged) | guard |
| T15 | no project bound; and bound to itemB (no env file) | `threshold=150000 warn=120000` | guard (already green; must stay green) |

`scripts/tests/test-fleet-children.sh` (the harness may need `scripts/lib/session-lib.sh`
copied in if the parent is bound with a real `register`; seeding the record avoids it):

| ID | Case | Expect | Today |
|---|---|---|---|
| F1 | own session bound to itemA, child at 95000 | `agent=… threshold=90000 warn=72000 status=STOP`, exit 2 | red: silent, exit 0 |
| F2 | `--parent-session <sid bound to itemA>`, child at 80000 | `status=WARN`, exit 1 | red |
| F3 | explicit `CONTEXT_DUMB_ZONE_TOKENS=50000`, parent bound to itemA, child at 60000 | `threshold=50000 status=STOP` | guard on precedence (green today, must stay green after the block is deleted) |
| F4 | unbound parent | existing C1–C4 unchanged at 150000 / 120000 | guard |

`scripts/tests/test-vendor-budget-hooks.sh` uses a stub measurer, so it cannot go red for
this change; T1b/T1d there already prove the lib passes `threshold` through. Add one
end-to-end row where a red is possible, in the registry suite: copy
`scripts/hooks/context-budget-hook-lib.sh` into the harness, source it with
`WORKSPACE_ROOT=$TMP CHECK_EVERY=0`, call `budget_hook_check claude <sid> <transcript>` for
the itemA session at 95000 → `STOP 95000 90000` (H1, red today: prints nothing).

`scripts/tests/test-statusline-context-budget.sh`: no new case (no code change; T8 covers its input).

Run locally only these three suites plus `test-session-loop.sh` and
`test-launch-next-session.sh` (they assert explicit-env behaviour next to the code being
read). Linux gate: `scripts/linux-suites.sh C.UTF-8 scripts/tests/test-context-budget-registry.sh scripts/tests/test-fleet-children.sh scripts/tests/test-vendor-budget-hooks.sh`.

## Docs to touch

- `docs/template-adr/0016-context-thresholds-160k-200k.md`: the Decision sentence
  ("a work item keeps 120K/150K in its own `context-budget.env`") and the last
  alternative ("the per-item override already covers the exceptions without new
  machinery") become true but were false when written. Add one dated line under
  Consequences: the override was made real in this change, read by `context-budget.sh`
  for the item a session is bound to. Do not rewrite the decision.
- `docs/context-budget.md` → "Thresholds": after the "Keep the old 120000/150000 in a
  per-item `context-budget.env`" sentence, state the precedence, the STOP-owns-WARN rule
  with the two-line example (`CONTEXT_DUMB_ZONE_TOKENS=150000` alone gives WARN 120000),
  and "takes effect once the session is bound (`register --project <item>`)". Reword
  "One shared pair for all sessions and roles" to "one pair per work item, shared by
  default"; the per-role YAGNI ruling stands.
- `docs/context-budget.md` line ~301 ("Relaunch knobs"): **delete** "Only the relaunch
  knobs are read per-item; WARN/STOP thresholds stay workspace-global." It contradicts
  this change. Point at "Thresholds" instead.
- `context-budget.env` header: the "Keep 120000/150000 in a per-item context-budget.env"
  comment gains "(`work/<item>/context-budget.env`; set STOP alone and WARN follows at 80%)".
- Comments in code: the precedence comment above `context-budget.sh` line 59, and the
  `fleet.sh` usage header if it mentions thresholds.
- `skills/create-work-item/` does not scaffold a `context-budget.env` (the 13 existing
  item files are hand-written, all `ROLLOVER_*` only). No template to change.
- `work/context-decay/decisions.md`: one Tier-2 note (per-item thresholds made real;
  rejected: correcting the docs to say "global only"; rejected: plain per-variable WARN
  inheritance). Backlog: add and resolve a card for the Sourcery finding (grep the next
  free `L` id; never load the file whole).

## Cross-platform

bash 3.2 and BSD/GNU safe: command substitution, a here-document `read`, `$(( ))`, `jq`.
No associative arrays, namerefs, `${v,,}`, `mapfile`, or `readarray`. No `stat`, `date`
or `sed -i` added. Nothing here is path-format sensitive, so WSL needs nothing extra.

## Out of scope

- **Auto-detecting the model (Haiku and so on) or the runtime to pick thresholds.** The
  item file is a manual, committed choice (TADR-0016 rejected per-model thresholds in the scripts).
- Validating that the values are numeric (the workspace file is not validated either).
- Changing explicit-env pairing (exported STOP with a file WARN above it).
- A `warn` or `project` field in the ledger; per-role thresholds.
- Making `CONTEXT_LOCK_STALE_SECS` per-item (it is deliberately global-only).

## Open items for the parent

1. `.gitattributes` forces LF on `*.sh` but not on `context-budget.env` files. A CRLF
   checkout gives `150000\r`, which breaks `[ -ge ]`. That risk already exists for the
   workspace file; per-item files widen it. Suggested: add `context-budget.env text eol=lf`
   (matches at any depth). Not part of this design unless the user wants it.
2. Step 1 of the project order puts `--project` ahead of the session's own record. It
   follows the existing idiom, but it means `record --project B` from a session bound to
   A is graded on B. If that is unwanted, swap steps 1 and 2 and adjust T10 (still valid:
   that session has no record).

---

## Progress [gen 1]

- Finished: read `CONTEXT.md` rules, the work item launcher and decisions, every
  `DUMB_ZONE` reader, the hook lib, statusline, fleet, launcher, supervisor, the three
  suites' harnesses, and the doc passages to change. Design written above.
- Next: implementation by the follow-on agent, tests first.
- Open: the two items above. Nothing else was edited; nothing committed.
