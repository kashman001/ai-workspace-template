> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s12): close out V9d codex, then ship PR #75 and the fix branch.**

1. **V9d codex #4 verdict.** `tail -12 work/v9d-chain-probe/.session-loop.log`. PASS = session #4 ended
   by itself (no Ctrl+C from the user; ask them) and `verdict=cap` follows. Fix under test: `b9e9198`
   (`budget_hook_exit` steps from a `codex app-server` child up to the TUI). Record in
   `work/v9d-chain-probe/results.md`. If it still hangs, check `ps` for the TUI's children and the
   hook stderr. On PASS: update `docs/context-budget.md` support matrix (~line 876, "codex and
   copilot-cli — unverified") for codex.
2. **Open V9d issues (results.md).** (a) inside the codex sandbox `context-budget.sh supervised` exits 2
   ("supervisor … not alive") while `launch-next-session.sh --check` sees it. Find which liveness
   probe the sandbox blocks and align them. (b) exported `CONTEXT_DUMB_ZONE_*` didn't reach codex
   sessions (threshold stayed 150000). Then Copilot CLI run 2 (`work/v9d-chain-probe/runbook.md`).
3. **Fix branch `fix/runtime-pid-outermost`** (`7c5a790`, `b9e9198` + this rollover commit), off main:
   run-checks, then merge to main locally. Pushing main is the user's call.
4. **PR #75** (branch `docs/context-budget-explainer`, commit `db999a1` unpushed): set comment-12 rows
   (Codex / Copilot CLI) per the V9d verdicts, push, and reply to all 12 Sourcery comments
   (`gh api repos/kashman001/ai-workspace-template/pulls/75/comments`; (8) phone labels: reply only,
   no change). Tell the user the PR also carries 5 work-item commits from main.
5. Then ask once: retire or keep the claude.ai artifact + `context-decay-explainer.html` in sync.

**Watch mode: rollover-cost savings validation.** R1–R5 from
`docs/archive/rollover-cost-analysis-2026-08-11.md` shipped (new `scripts/rollover-prep.sh`
+ slimmed `skills/session-rollover/SKILL.md`). Predicted mechanical floor
~10K → ~6–7K. Post-change data points so far: session #5's delta ~4.2K,
session #6's delta (last two ledger entries). When `grep -c 'rollover
complete' .context-budget/context-ledger.jsonl` reaches **≥45** (40
pre-change + 5 post-change), compare post-change `rollover start`→`complete`
deltas against pre-change medians (~11K local / ~20K heavy) and record the
verdict in the analysis doc. No other active mission.

## Read these, in order

1. This file.
2. `work/v9d-chain-probe/results.md`.
3. TOP block of `handoff.md` (session #11).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`,
  `docs/archive/context-budget-design.html`, `trim-estimates.md` — reference only.
- **Gemini auth on this machine** — settled dead ends
  (`docs/operational-knowledge.md`); do not retry.
- `docs/archive/ledger-analysis.md` — superseded on rollover cost by
  `docs/archive/rollover-cost-analysis-2026-08-11.md`; re-read only at the next full pass.
- Turn-1/standing-context trims — declined by user 2026-08-07; do not
  re-propose.
- Security/PII audit — done session #6, workspace clean; yahoo commit email
  accepted by user; do not re-scan or re-raise.

## Open items

1. Savings validation (the mission above) — gate PASSED (68 completes on
   2026-09-10; the launcher had pointed at the pre-M19 ledger path, so the
   gate went unnoticed). Verdict in `savings-validation-2026-09-10.md`: the
   predicted ~6–7K floor did NOT materialize (post median 12.3K vs pre 10.8K,
   n=27/35). Next: decide whether to pursue the rollover cost further or close.
2. USER ACTION: other machine needs `git reset --hard origin/main` + git
   config email change (history was rewritten session #6 — old SHAs stale;
   see handoff.md). If its push fails or SHAs mismatch, this is why.
3. Gemini live-response verification — needs a user `GEMINI_API_KEY`.
4. Copilot CLI adapter live verification — needs Copilot CLI installed.
5. Next full ledger analysis — after ~40 new entries / first
   `method=estimate` rows.
6. User-global context cleanup — deferred by user 2026-08-07; only if raised.
7. Explainer page (https://claude.ai/artifact/6iz8kc1PYDvVNZ3fyNeYGK, private) — finished s9.
   Local copy `context-decay-explainer.html` mirrors live v1796477842-a45b; keep them in sync. Its Codex/Copilot CLI "unattended
   chains supported" wording was kept by the user (decisions.md) — don't re-raise.
8. Port to docs/ DONE s10 — PR #75.

## State snapshot

Branch `fix/runtime-pid-outermost` checked out (off local main, which is ahead of origin). PR branch
`docs/context-budget-explainer` is ahead of origin by 1 (`db999a1`). `work/v9d-chain-probe/` files
are uncommitted: a live supervisor may still be writing them, so leave them until the run ends.
`ROLLOVER_RELAUNCH=manual`. Older notes: `handoff-archive.md`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE: change your work to match it, and the next launcher you write.
3. Mission item 1: read the probe log and ask the user whether #4 closed by itself.
