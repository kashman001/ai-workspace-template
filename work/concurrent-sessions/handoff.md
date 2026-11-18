<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 7 (2026-11-18): code review fixed; live trial waits on the user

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

Live helper trial: the user chose to run it now. A sandbox was built
(git-archive copy, `git init`, `ROLLOVER_RELAUNCH=auto`, throwaway `trial`
item, helper worktree made), but `session-loop.sh trial` was not started in
the hour that followed. The loop's children are interactive `claude` TUIs, so
it must run in the user's terminal. Not yet exercised. Nothing pushed.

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

# Session Handoff — 5 (2026-11-18): spec reviewed, approved, ticketed

Session `6063b45d` (seq 5). The user reviewed `spec.md` one question at a time.
Folded in: **S11** helpers work in their own worktree at `.worktrees/helper-<item>/`
(portable stand-in for the Claude-only deny hook, which stays a non-goal along
with a between-sessions change check); **S12** usage docs (`docs/inbox.md`, the
owning sections of `docs/context-budget.md`, index pointers, `inbox.sh --help`);
**S7** made explicit: no override flag, take over by stopping the supervisor.
Three new notes in `decisions.md`. Spec set `Status: approved` (`28a0a1a`),
`spec.html` re-rendered. `/to-tickets` produced `issues/01`–`05` (`109e0db`),
user-approved breakdown: 01 ownership gate (S7) and 02 inbox script (S1–S3, S10)
unblocked; 03 brief + helper worktree (S6, S11) after 01+02; 04 loop handles
inbox (S4, S5) and 05 supervisor (S8, S9) after 02. Every ticket carries its
S12 docs slice. README success criteria 1–5 all met; implementation is next.
Nothing pushed.

Suggested skills: `tdd` per ticket; `superpowers:dispatching-parallel-agents`
for 01 + 02.

# Session Handoff — 4 (2026-11-17): outside review, inbox folder, spec drafted

Session `cdfc2966` (seq 4). No ledger block for seq 3 is on disk. At the user's
request, three outside agents reviewed `research.md` read-only from one brief:
Codex CLI (default model), Copilot CLI `gpt-6.1-terra`, Copilot CLI
`gemini-3.8-flash` (Gemini 4 models refused as unavailable; Gemini CLI login is
dead). All: "sound with changes". Reports and the orchestrator's code checks are
in `external-reviews/` (`synthesis.md`). Confirmed in code: `--takeover` (`:866`)
and `adopted` (`:880`) also let a helper take a supervised item; the hook's
auto-register discards output (`context-budget-hook.sh:139-141`); entry ids could
collide. The user chose the inbox **folder** (decision note 2026-11-17);
`research.md` §A marked superseded, "External review" section added, stale
Unverified line fixed, HTML re-rendered. The user confirmed the ruled-out case is
two loops at the same time on one item (sequential loops are fine). Drafted
`spec.md` (+ `spec.html`), Status: draft, S1–S10; the pre-tool deny hook moved to
non-goals on reviewer advice. Success criteria 1-4 met; 5 needs the spec review.
