<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 16 (2026-12-05) (session #16: hand-started Copilot gap closed — CLI wrapper, VS Code rules documented; 4 commits undelivered)

**Summary.** Brainstormed the hand-started Copilot chain-prompt gap with the user. A Fable subagent probe showed Copilot CLI 1.0.121 has no repo-level allow setting, and a preToolUse hook `allow` approves a WHOLE chain (no per-part check) — so widening the hook was rejected. Shipped (1f15ce0): `scripts/copilot.sh` hand-start wrapper; rules moved to `scripts/lib/copilot-rules.sh` (shared with `launch-next-session.sh`; the wrapper gets no rule); `.vscode/settings.json` `chat.tools.terminal.autoApprove` block (one anchored regex per script + printf/exit); `scripts/tests/test-copilot-wrapper.sh` (W1-W4, V1-V3, keeps the block in sync with scripts/), launcher P5f, `test-emit-mode.sh` fixture copies the lib; `docs/context-budget.md` stale Copilot lines fixed + support matrix; backlog L41 (archived, resolved). Live: a `script; printf "$?"` chain ran under the wrapper via `copilot -p`, denied under plain `copilot -p`. User's VS Code live check: workspace rules IGNORED (both parts prompted) — 7b63da8 relabels the block as a reference copy (user chose documenting over removing). At the user's request the block was merged into their VS Code User settings (backup `settings.json.bak-s16`); not yet re-tested live. run-checks: 49/50 then the one failure (emit-mode fixture) fixed and that suite re-run green; full suite not re-run after.

**Decisions.** decisions.md s16 entry (wrapper + VS Code rules; hook widening rejected; document not remove).

**Current state.** Local main 4 ahead of origin (fda7597, 6bb6818, 1f15ce0, 7b63da8) + this rollover commit. Push of `main:deliver/main-s16` was DENIED by the permission classifier — nothing pushed; the user was asked to approve or run it. Supervisor live → staged.

**Open questions.** (1) Push + PR approval (user). (2) The user's VS Code test session measured against threshold=2000 (V9d's probe value) and started an unprompted rollover; it refused correctly (`supervised_stage_only`) but wrote a `rollover start` ledger row — find where VS Code gets `CONTEXT_DUMB_ZONE_*`=2000 (env leak from V9d?).

**Suggested skills.** none special.

Inbox: none closed

Learnings:
- Copilot preToolUse hook `allow` bypasses per-part chain checks entirely (probe s16).
- VS Code ignores `chat.tools.terminal.autoApprove` in workspace settings; "always allow" saves plain prefix rules to User settings.

# Session Handoff — 15 (2026-12-05) (session #15: PRs #76, #75, #77 merged; local cleanup; explainer copies retired; checkpoint)

**Summary.** Both PRs green (run-checks, secret-scan, Sourcery); user had the session merge them: #76 then #75 (merge commits 7f6ce84, 76f8873); local main fast-forwarded. `fix/session-lock-noclobber` (005f835) checked against main: lock fix superseded by M54/M55 (owner-named lock, stronger), its L105 card collides with main's L105; only unique content was the 2026-11-10 PR #69 backlog change-log row — salvaged (8a43229), branch deleted. All 12 other local branches (0 commits off origin/main) deleted with `git branch -d`; 3 clean worktrees removed. Explainer: claude.ai artifact `2e5a65d1…` deleted (user-confirmed), `context-decay-explainer.html` removed; `docs/context-budget-explainer.html` is the only copy (README updated). The s15 commits went up as **PR #77** (`deliver/main-s15`); Sourcery's 3 findings fixed (35a1279: stale README status line, launcher `gh pr create` lacked `--head`, ledger held 3 blocks → block 13 archived) and replied; green; merged on the user's go (a94e39b). Checkpoint: `docs/operational-knowledge.md` gained the zsh `path` trap and the `--head` note on the protected-main entry; `work/README.md` board regenerated.

**Decisions.** Salvage the row, drop the branch (commit trailer 8a43229). Retire both explainer copies — user choice.

**Current state.** Local main = origin/main (a94e39b) + 1 local checkpoint commit (ops-knowledge, board, ledger, launcher) — undelivered; needs a PR (user's call). Remote branches untouched (user chose local-only cleanup); `deliver/main-s15` left on origin. Drift sweep: one WARN, `docs/template-adr/0009-clear-based-rollover-relaunch.md` names removed `scripts/hooks/rollover-clear-seed.sh` (ADR history — a person decides).

**Open questions.** None for s16's direction — after the checkpoint the user steered: next work is the hand-started Copilot chain-prompt gap + the two stale Copilot lines in `docs/context-budget.md`, delivered in one PR with fda7597 (launcher Mission). Optional V9d run 4 still open. Watch-mode rollover-cost verdict still pending.

**Suggested skills.** none special.

Learnings:
- zsh (the agent Bash tool's shell here) ties `path` to `PATH`: a loop variable named `path` makes every later command `not found`. Recorded in `docs/operational-knowledge.md`.
