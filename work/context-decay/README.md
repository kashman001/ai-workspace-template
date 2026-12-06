# context-decay — measure each session's context from disk, warn early, roll over by handoff

**Status:** Active — s21 shipped L120 (`.gitattributes` + structure check) and opened L121 (WSL testing card); no agent-doable items left, only user-gated ones (see `next-session.md`)

**Explainer page:** `docs/context-budget-explainer.html` — the mechanism, the two doors, artifacts, and per-vendor cards. The only copy (the claude.ai artifact and the work-item snapshot were retired in s15).

The workspace's **context-budget system**: measure every agent session's live
context usage exactly from disk, warn before the "dumb zone" (WARN 160K / STOP 200K, TADR-0016), and roll
work over via deliberate handoffs instead of automatic compaction. This work
directory carries the project's research, specs, and session state; the
shipped system itself lives in `scripts/context-budget.sh`,
`docs/context-budget.md`, and `skills/session-rollover/SKILL.md`.

- **Governing skill:** `skills/session-rollover/SKILL.md` (rollover workflow);
  reference doc `docs/context-budget.md`.
- **Start here:** `next-session.md` (launcher), then the top block of
  `handoff.md` (ledger). Convention: `docs/work-directory-conventions.md`.
- **Status:** active — V9d probe done; PRs #75/#76 merged (s15); open items in the launcher.

Other files: `context-decay-spec.md` (implemented spec — do not reload),
`decisions.md` (Tier-2 decision notes), `research/` (session-pinning research
with citations). The measurement ledger now lives at
`.context-budget/context-ledger.jsonl` (moved out of this dir, backlog M19),
and the analysis passes were promoted to `docs/archive/`:
`ledger-analysis.md` (last local pass; its "rollover is cheap" finding is
superseded), `ledger-analysis-heavy-deployment-2026-08-11.md` (imported
cross-deployment evidence), `rollover-cost-analysis-2026-08-11.md` (where the
rollover's ~10–20K goes + optimization recommendations), and the design doc
as `context-budget-design.html`.
