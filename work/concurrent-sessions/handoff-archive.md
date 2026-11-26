<!--
PURPOSE: Archive of older handoff.md blocks for work/concurrent-sessions/.
Newest block on top. Convention: docs/work-directory-conventions.md.
-->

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

# Session Handoff — 2 (2026-11-15): research drafted, awaiting user review

Session `696beffa` (seq 2). Settled the use case with the user (three
`decisions.md` notes: one loop per item; helpers watch/steer and review,
writing only to a per-item inbox; plans stay optional) and scaffolded
`work/workspace-board/`. Dispatched `inbox-research` (gen 1, closed
DONE_WITH_CONCERNS; report `research-progress.md`), which drafted
`research.md`. The orchestrator spot-checked the claims (section "Orchestrator
spot-check") and reproduced the main bug in a sandbox: a helper that runs
`register --project` while the loop is between sessions fills the empty owner
slot, and the supervisor then refuses `staged_invalid leg=spent`. Rendered
`research.html` with pandoc. Success criteria 1, 2 and 4 met for the research;
5 (user review) is open.

The session paused for review and asked to commit and roll over. It ended
without a rollover (a VS Code update interrupted the user; the process sat
idle in Terminal and its live owner record blocked `session-loop.sh` with
`owner_live`). A recovery session committed the files, wrote this block and
replaced the launcher. Correction: session 696beffa was still live, not
dead — it verified the recovery commit's ledger block and launcher, and
staged session 3 itself. Next: the launcher.

# Session Handoff — 1 (2026-10-15): scaffolded from clear-session-loop

Scaffolded during clear-session-loop session 4, at the user's request after
reviewing that item's research. `work/clear-session-loop/research.md` §6 found
that several active sessions per work item is a change independent of `/clear`
(record schema, ledger/launcher shape, plan-node claims, per-lane
supervision), and that subagents under one owner already cover most parallel
work. Nothing researched here yet. Next: the launcher's START HERE.
