<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 8 (2026-11-26): live helper trial passed; item closed

Session `ce6662dd` (seq 8). Repaired ledger block 7 (`c08b196`): the s7
rollover edit had cut "pending by design." and left a stray "thing pushed.".

Live helper trial, in a `git init` copy at `~/Developer/experiments/cs-trial-ws`,
the user running `session-loop.sh trial --max-sessions 2 --min-lifetime 0`:
- Attempt 2: helper `register` refused with `reason=supervised` (exit 0, as
  ticket 01 intends); the steer landed in the main checkout's `inbox/`. Child #1
  spotted it in `git status` during its rollover and applied it itself, so the
  supervisor correctly logged `pending=0` and #2 found nothing. The chain ended
  `quit_plain`: #2 used `checkpoint`, which never calls `close`.
- Attempt 3: the gate moved to just before #1's launch; the steer was added
  there. The supervisor logged `inbox pending=1` before #2; #2 created
  `steered.md`, closed the entry into `inbox/done/`, named it on its `Inbox:`
  line, then ran `context-budget.sh close` (`door=stop`); verdict `quit_stop`.

Found and filed: backlog M52, `checkpoint` never runs `context-budget.sh
close` (docs say it does); the workspace skill's `disable-model-invocation`
also made a child load the older global copy. Not an inbox defect.
Sandbox deleted. README success criterion 6 added and met; item closed.
Nothing pushed.

Inbox: none pending, none closed.

# Session Handoff — 7 (2026-11-18 → 11-26): code review fixed; first trial attempt failed on setup

Session `f0864d05` (seq 7, supervised). Ran `/code-review` since `1a4ae51`
against `spec.md`, with Standards and Spec as parallel subagents; every
finding was checked in the code. All S1–S12 are implemented. Fixed test-first,
one commit each:
- `3d4042a`: on a supervised item with a live owner, `register` now gives the
  S7 refusal instead of `owner_live … (--takeover to override)` (S7d3–5).
- `70d5e64`: `inbox.sh done|decline` build the closed copy in `.tmp-<id>.md`,
  so a failed move leaves the entry untouched and a retry adds one line
  (I3r–t).
- `0004d7b` (docs): `docs/inbox.md` Limits now names the env-pair inheritance
  through the gate, and the `die` note in `operational-knowledge.md` now
  covers `inbox.sh`.

Suites: inbox 111/0, registry 306/0.

Skipped, with reasons:
- `register --quiet` still prints `inbox: pending=`: ticket 04 accepted it.
- The pending count is computed in three places: an accepted deviation.
- `grep -F "$d/inbox/"` matches anywhere in a path: harmless, since no real
  path nests `work/<item>/inbox/`.
- `brief` takes the item two ways: noted in ticket 03.
- `done`/`decline` don't check ownership: advisory, per ticket 02.
- SKILL step "handle every pending entry": "close every" would be wrong,
  because unreached entries stay pending by design.

Live helper trial, attempt 1: the user ran `session-loop.sh trial
--max-sessions 2` (2026-11-22).
- Bootstrap staged #1 correctly and logged `inbox pending=0`.
- Child #1 registered, found the inbox empty, committed `round-1.md`, and
  staged #2 (`staged.by` = child, seq 2).
- The supervisor then went `broken reason=staged_invalid leg=lifetime
  elapsed=58s min=60s`: the guard worked as designed, but the trial task was
  too short.
- The helper checks never ran: child #1 finished before a helper could act.
- By 11-26 the scratchpad sandbox had lost `.git/HEAD` and `config`. Every
  file last written 11-18 was gone (sweep at 11-23 00:00), so it is not
  reusable.

The user chose to roll over and retry fresh with a corrected recipe (see the
launcher). Nothing in the inbox code was found faulty. Nothing pushed.

Learnings:
- A sandbox in the session scratchpad does not survive days; the system's
  temp cleanup removes files it has not touched recently. Build trial
  sandboxes in a durable path.
- A trivial trial child trips `--min-lifetime` (default 60s); pass
  `--min-lifetime 0` for a trial chain.

Inbox: none pending, none closed.

# Session Handoff — 6 (2026-11-18): tickets 01–05 implemented

Session `dc9479a7` (seq 6). All five tickets done test-first by subagents
(01+02, then 03, then 04+05 in parallel), each new check seen failing first,
verified on disk and committed per ticket: 01 ownership gate `e1a6d0b`, 02
inbox script `66d2572`, 03 brief + helper worktree `efa4b84`, 04 loop inbox
step `ca6b141`, 05 supervisor ignores inbox + logs pending `95f61fe`. Ticket
`## Comments` record the deviations: `add` hard-links instead of `mv` (no
silent overwrite), the S7 gate also covers `opened`, untracked files keep a
helper worktree from moving, `register` and the supervisor count
`inbox/*.md` themselves. Suites: inbox 108/0, registry 303/0, session-loop
173/0. Full `run-checks.sh` 46 pass / 1 fail: `test-jev.sh` stub-server start
timeout, fails on clean HEAD too, filed as backlog L105 (`0dd4b5d`). Not yet
exercised: a real helper session beside a live loop. Nothing pushed.

Inbox: none closed (no inbox existed before this session).

Rolled over (supervised, near WARN at 117K) right after the checkpoint; the
user asked to continue. The launcher now sequences code review, then the live
helper trial, without asking first.

Suggested skills: `code-review`, `tdd` for fixes; `superpowers:systematic-debugging` if the trial misbehaves.
