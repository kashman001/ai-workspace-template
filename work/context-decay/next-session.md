> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (decided by user end of s9): port `work/context-decay/context-decay-explainer.html`
onto the shared kit as `docs/context-budget-explainer.html`.** Read `docs/kit/AUTHORING.md` (+
`docs/kit/DIAGRAMS.md` for the three SVG figures) first; keep content and the v5 hero fix; run
`docs/kit/render-check.sh`; check it in Chrome; link it from `docs/README.md` and
`docs/context-budget.md`; update the template backlog if a card applies. Then decide with the user
whether the claude.ai artifact and the work-item copy are retired or kept in sync. After that,
back to the dormant watch below.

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
8. DONE-decided s9: user said YES — port the explainer into docs/ on the kit (now the Mission).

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
0. FIRST: do the **START HERE** port under Mission (docs/ explainer on the kit) before items 2–3.
2. `git pull --ff-only origin main` (another deployment also pushes here; if
   it diverges, that machine hasn't reset onto the rewritten history yet —
   do NOT merge old-history commits back in; tell the user).
3. `grep -c 'rollover complete' .context-budget/context-ledger.jsonl` —
   ≥45: run the savings comparison (mission); otherwise ask the user what's
   next or stay dormant.
