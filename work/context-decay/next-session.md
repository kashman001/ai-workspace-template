> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s11): finish PR #75 review + the V9d probe.**

1. **V9d probe (user-run).** `work/v9d-chain-probe/runbook.md`. The user runs
   `scripts/session-loop.sh v9d-chain-probe --runtime codex --max-sessions 2` (then the
   copilot-cli run) in a normal terminal with `CONTEXT_DUMB_ZONE_WARN_TOKENS=1000
   CONTEXT_DUMB_ZONE_TOKENS=2000` exported, and pastes `tail -20 work/v9d-chain-probe/.session-loop.log`
   + codex/copilot-cli ledger rows. PASS = `verdict=staged` then `verdict=cap`, no `broken`. Note any
   approval prompts the user had to answer (then it is not fully hands-off). Record results in
   `work/v9d-chain-probe/results.md`; if PASS, update the support matrix in `docs/context-budget.md`
   (~line 870, "codex and copilot-cli — unverified"). Delete or keep the probe item per user.
2. **PR #75 Sourcery comments** (branch `docs/context-budget-explainer`; `gh api
   repos/kashman001/ai-workspace-template/pulls/75/comments`). Fix in `docs/context-budget-explainer.html`:
   (1,6) token counts not always exact: Gemini estimate fallback, Copilot VS Code flush lag (Stop-event
   is authoritative); (2) Gemini/Antigravity have no end-of-turn hook, rollover is attended; (3) Gemini's
   fixed `workspace` id can read the previous session's count; (4) WARN asks only when not
   `ROLLOVER_RELAUNCH=auto`; (5) ~200K auto-compact is Claude Code-specific; (7) 150K is a target, not a
   hard cap — soften "never reaches the dumb zone"; (9) register writes `session-state.json`, so "hooks only
   read" is wrong; (10) the two doors are "planned endings", `/exit` is a third; (11) the compaction guard
   needs the session to own a work item. (8) phone label size — reply, no change (render-check viewed,
   DIAGRAMS.md expects it). (12) "Unattended chains supported" — set per the V9d result. Reply to each
   comment, re-run kit greps + `docs/kit/render-check.sh` if figures change + `scripts/run-checks.sh`, push.
   The PR also carries 5 work-item commits from local main — tell the user.
3. Then ask the user once: retire or keep in sync the claude.ai artifact + `context-decay-explainer.html`.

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
2. TOP block of `handoff.md` (session #9) — only if picking up related work.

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

Sessions #7–#9 only built the explainer page (no repo code changed). Older notes below.

Session #6 worked on `main`, committed and pushed everything (tip `4fc894a`
before the rollover bookkeeping commit). Whole history rewritten by
filter-repo — pre-2026-08-11 SHAs in older docs are stale; backup bundle at
`~/Developer/experiments/ai-workspace-template-pre-filter-backup.bundle`
(user deletes when satisfied). No worktree, no running processes.
`.rollover-options` carries `ROLLOVER_OPT_APPROVAL=auto`. Unrelated untracked
dir `work/kimi-k3-agent-integration/` belongs to another effort — leave it.

## First actions

1. `scripts/context-budget.sh register` (skip if the SessionStart hook ran).
2. Ask the user for the V9d run output (Mission 1) if not already pasted.
3. `gh pr view 75` — then work Mission 2 on branch `docs/context-budget-explainer`.
