<!--
File: work/README.md
Purpose: Status index over all work items — one line + status each, so
"what's the team working on?" is one glance, not a directory dig.
Maintenance: the table between the board markers is generated — run
`scripts/board.sh --write-readme` (checkpoint / session-rollover do); edit an
item's own README `**Status:**` line, never a row here.
-->

# Work Items — Status Index

**Reading a work directory in 60 seconds:** `README.md` = what the effort is
and its current status · `next-session.md` = what happens next (launcher) ·
`handoff.md` = what already happened, newest block on top (ledger). Full
convention: [`docs/work-directory-conventions.md`](../docs/work-directory-conventions.md).

Only committed work items are listed; local-only (gitignored) items are
excluded by rule, not by oversight.

<!-- board:begin items -->

| Work item | What it is | Status |
|---|---|---|
| [`automatic-session-rollover`](automatic-session-rollover/README.md) | close the manual relaunch gap in the rollover pipeline | Dormant — shipped and merged; decision map fully drained |
| [`backlog-sweep`](backlog-sweep/README.md) | close the open template backlog cards that an agent can close | Closed — plan 01-open-cards closed; L99 pruned, L100 kept |
| [`clear-session-loop`](clear-session-loop/README.md) | research whether `/clear` can drive the session loop, then spec it | Finished (2026-10-15, s6) — S13 shipped (L90), S4 retired, `/clear` probe FAIL ×2 → docs say "press `/clear`, then type `go`" (L92); follow-up L91 open |
| [`concurrent-sessions`](concurrent-sessions/README.md) | research whether several sessions can be active in one work item at once | Finished (2026-11-26, s8) — inbox + helper role shipped (S1–S12), live trial passed; found M52 (`checkpoint` skips `close`) |
| [`context-decay`](context-decay/README.md) | measure each session's context from disk, warn early, roll over by handoff | Closed — s23 (2026-12-06): thresholds raised to WARN 160K / STOP 200K (TADR-0016), per-item thresholds made real; PRs #78 and #79 merged. Leftovers: "Left open" below |
| [`context-memory-eval`](context-memory-eval/README.md) | Evaluate this workspace against context- and memory-engineering concepts | Closed — recs 1–4, 6 shipped via `context-memory-hardening`; 5 deferred (`decisions.md`) |
| [`context-memory-hardening`](context-memory-hardening/README.md) | Ship the accepted context/memory-engineering recommendations | Finished — tickets 01–05 done (L49, L50, M43, L51 resolved; D5 decided as ADR-0013); follow-up L52 on the backlog |
| [`deep-seek-harness-eval`](deep-seek-harness-eval/README.md) | What this template can learn from DeepSeek Harness | Finished (2026-10-08, s3) — all seven recommendations accepted, filed as backlog cards M46, M47, L66–L70 |
| [`devex-review`](devex-review/README.md) | persona-based developer-experience review of this template workspace | Complete — all review findings carded and fixed (final package: M23 + L35) |
| [`docs-prompt-audit`](docs-prompt-audit/README.md) | — | — |
| [`external-tools-review`](external-tools-review/README.md) | evaluate four outside tools for what this template could adopt | Scaffolded — research tracks T1–T4 next (s1) |
| [`feedback-intake`](feedback-intake/README.md) | Route production/user signal into discovery (the N7→N1 edge) | Scaffolded — design work not started |
| [`git-bash-support`](git-bash-support/README.md) | run the workspace scripts on Windows without WSL | Scaffolded — not started |
| [`harness-audit-scripts`](harness-audit-scripts/README.md) | finish the `/claude-api harness-audit` report | Superseded by work/harness-unhobbling (findings merged into its `findings.md`; audit copies in its `audit/`). Retired. |
| [`harness-engineering`](harness-engineering/README.md) | Make the template's checks run themselves and keep up with drift | Finished 2026-10-08 — all 5 tickets done; follow-ups L64, L65 |
| [`harness-unhobbling`](harness-unhobbling/README.md) | — | — |
| [`html-kit`](html-kit/README.md) | A shared HTML kit so agents write content-only pages | Reopened 2026-10-21 for L103 (guide generator onto the kit); plans 01–04 closed, kit adopted in `docs/kit/` (TADR-0015) |
| [`ide-supervised-sessions`](ide-supervised-sessions/README.md) | run supervised session chains in an IDE chat agent (Copilot Chat in VS Code first) | Closed 2026-12-08 (s5). Supervised VS Code chains ship for local windows (PR #86, #87); remote windows unsupported. Dev Container hooks bug filed upstream as microsoft/vscode#352656. Untested: L3–L9, Linux desktop, WSL, SSH. |
| [`jev-integration`](jev-integration/README.md) | Evaluate and (if it fits) integrate TypeSafe's Jev model into this template | Finished (2026-09-27, s16) — shipped gated on a key, plan closed 18/18, spec approved, tickets 01–07 resolved |
| [`kimi-k3-agent-integration`](kimi-k3-agent-integration/README.md) | use Kimi K3 as an agent runtime in this workspace | Stalled since 2026-08-10 — waiting on the user's runtime choice (4 options in its launcher) |
| [`machine-switch-sync`](machine-switch-sync/README.md) | warn when a checkout is stale or unpushed at a laptop↔desktop switch | Complete — shipped (PR #113); Codex relay of the sync: line verified live (s3). |
| [`per-item-relaunch-override`](per-item-relaunch-override/README.md) | per-work-item override of ROLLOVER_RELAUNCH | Done — one-shot task, shipped |
| [`plans`](plans/README.md) | Explore "plans" as a first-class way to run structured, multi-session work | Finished (2026-09-30, s19) — tickets 01–15 done: `plan.sh`, the `session-loop.sh` plan hook, skill hooks, the `plans` skill + `/plan`, front door; first real plan `jev-integration/plans/01-gated-integration` closed 18/18; dogfood fixes (ledger lint, open-plan default, ergonomics, wording) landed |
| [`quality-gates`](quality-gates/README.md) | Man the quality-enablement lane (test infra, gate policy, AI failure-triage) | Scaffolded — design work not started |
| [`remote-ide-access`](remote-ide-access/README.md) | reach this host's VS Code from the iPad (Safari) over Tailscale HTTPS | Active — v1 merged (PR #80); hand checklist lines 11, 12, 15, 16 open for a later session |
| [`runtime-session-identity`](runtime-session-identity/README.md) | every runtime pins its own session, even without an id env var | Finished (2026-10-18, s14) — plans 01 and 02 closed; Antigravity IDE/app and Codex desktop probes deferred to backlog L86 |
| [`sdlc-ai-mapping`](sdlc-ai-mapping/README.md) | Map the full SDLC and where AI (and this template) fits | Closed (2026-08-13) — map signed off, gap dispositions executed; its open gaps live as backlog cards M27–M29/L38/L39 |
| [`session-lib-lock-race`](session-lib-lock-race/README.md) | intermittent lost write in `session_record_update` under concurrent writers | Done — #73 and #74 merged (#74: `4c06751`, 2026-12-04); M54/M55 resolved. No open work. |
| [`session-management-followups`](session-management-followups/README.md) | close the engineering threads left open after the Stage 4 cutover | Closed (session 4, 2026-09-22) — all three tickets done: M40, M41, M42 |
| [`template-improvement-review`](template-improvement-review/README.md) | fresh-eyes review of the workspace template + pooled improvement program | Closed (session 23, 2026-09-22): review list drained, Stage 4 cut over to main (`37d4100`), L47/M39 fixed; open engineering threads handed to `session-management-followups` |
| [`template-maintenance`](template-maintenance/README.md) | ongoing backlog, skill-sync and feature work on the template itself | Standing — nothing queued; L105 waits for a red run |
| [`trust-pyramid-review`](trust-pyramid-review/README.md) | check Lauren Tan's "All Code Is Slop (Except Mine)" talk against the workspace | Closed (2026-12-22, s4) — all six verdicts accepted and filed as backlog M58, M59, L152–L154 and a `work/quality-gates/` input; the `WORKSPACE_SESSION_*` rename (L155) shipped in PR #133 |
| [`usage-scenarios`](usage-scenarios/README.md) | scenario catalog for evaluating the workspace template | Maintenance mode — mission complete; catalog kept accurate |
| [`v9d-chain-probe`](v9d-chain-probe/README.md) | Throwaway work item for probe V9d: a live, supervised two-session chain on Codex and on Copilot CLI (`scripts/session-loop.sh --runtime <rt>`). Results go in `results.md`. Runbook: `runbook.md`. | — |
| [`vendored-prompt-audit`](vendored-prompt-audit/README.md) | prompt-audit of the vendored skills | Superseded by work/harness-unhobbling (findings merged into its `findings.md`; audit copies in its `audit/`). Retired. |
| [`workspace-board`](workspace-board/README.md) | one view of every work item, its session and what needs you | Active — stage 1 board shipped (board.sh); stage 2 waits on the node-15 decisions |
<!-- board:end items -->
