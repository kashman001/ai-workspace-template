<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 15 (2026-12-05) (session #15: PRs #76, #75, #77 merged; local cleanup; explainer copies retired; checkpoint)

**Summary.** Both PRs green (run-checks, secret-scan, Sourcery); user had the session merge them: #76 then #75 (merge commits 7f6ce84, 76f8873); local main fast-forwarded. `fix/session-lock-noclobber` (005f835) checked against main: lock fix superseded by M54/M55 (owner-named lock, stronger), its L105 card collides with main's L105; only unique content was the 2026-11-10 PR #69 backlog change-log row — salvaged (8a43229), branch deleted. All 12 other local branches (0 commits off origin/main) deleted with `git branch -d`; 3 clean worktrees removed. Explainer: claude.ai artifact `2e5a65d1…` deleted (user-confirmed), `context-decay-explainer.html` removed; `docs/context-budget-explainer.html` is the only copy (README updated). The s15 commits went up as **PR #77** (`deliver/main-s15`); Sourcery's 3 findings fixed (35a1279: stale README status line, launcher `gh pr create` lacked `--head`, ledger held 3 blocks → block 13 archived) and replied; green; merged on the user's go (a94e39b). Checkpoint: `docs/operational-knowledge.md` gained the zsh `path` trap and the `--head` note on the protected-main entry; `work/README.md` board regenerated.

**Decisions.** Salvage the row, drop the branch (commit trailer 8a43229). Retire both explainer copies — user choice.

**Current state.** Local main = origin/main (a94e39b) + 1 local checkpoint commit (ops-knowledge, board, ledger, launcher) — undelivered; needs a PR (user's call). Remote branches untouched (user chose local-only cleanup); `deliver/main-s15` left on origin. Drift sweep: one WARN, `docs/template-adr/0009-clear-based-rollover-relaunch.md` names removed `scripts/hooks/rollover-clear-seed.sh` (ADR history — a person decides).

**Open questions.** None for s16's direction — after the checkpoint the user steered: next work is the hand-started Copilot chain-prompt gap + the two stale Copilot lines in `docs/context-budget.md`, delivered in one PR with fda7597 (launcher Mission). Optional V9d run 4 still open. Watch-mode rollover-cost verdict still pending.

**Suggested skills.** none special.

Learnings:
- zsh (the agent Bash tool's shell here) ties `path` to `PATH`: a loop variable named `path` makes every later command `not found`. Recorded in `docs/operational-knowledge.md`.

# Session Handoff — 14 (2026-12-05) (session #14: V9d run 3 Copilot PASS; printf/exit fix; PR #75 pushed + replied; local main delivered as PR #76)

**Summary.** V9d run 3 (Copilot CLI, user attended): #8 (hook only) → #9 (hook + `--allow-tool` rules) staged and capped cleanly; 5 prompts (run 2: 18), all compound commands. `copilot -p` probes found only `printf`/`exit` parts still flagged under the rules; the launcher now also allows both (463161e, test P5e; green on macOS + ubuntu 24.04/26.04 containers). PR #75: relaunch rows set to verified (9705330), branch pushed, all 12 Sourcery comments replied (drafts: `work/context-decay/pr75-replies.md`). User asked to push main: direct push refused (main protected: PR + status checks), so local main (25 commits incl. the merged printf/exit fix f5a4e85) went up as branch `deliver/main-s14`, **PR #76**.

**Decisions.** printf/exit rules over hook chain-parsing — `decisions.md` (s14). Protected-main delivery route — `docs/operational-knowledge.md` (last entry).

**Current state.** Local main = origin `deliver/main-s14` (PR #76, checks pending). PR #75 run-checks was pending at hand-off. Results: `work/v9d-chain-probe/results.md` "Run 3" + "After run 3". Support-matrix sentence updated in `docs/context-budget.md` ("copilot-cli — supervised").

**Undelivered inventory (verified s14).** F: `fix/session-lock-noclobber` (005f835) conflicts with origin/main, likely superseded by PRs #73/#74 — ask the user before discarding. G/H: ~12 stale local branches + 3 worktrees under `.claude/worktrees/` (doc-review-skill, stage4, tir-s2) hold nothing off origin — cleanup is the user's call. Not checked: ~28 other `origin/*` branches.

**Open questions.** Merge order #76 vs #75 (5 work commits overlap; either order is clean). Retire or keep the claude.ai explainer artifact + `context-decay-explainer.html` (launcher step 3, still unasked). Hand-started Copilot sessions still prompt on chains (hook only).

**Suggested skills.** none special; `superpowers:verification-before-completion` before claiming CI green.

Learnings:
- Copilot (1.0.121) splits a chained shell command and checks each part against `--allow-tool` rules; read-only parts (git status, grep, head, echo, `[`, `rc=$?`) need no rule; `printf` and `exit` do. The permission request lists the flagged parts (`.data.permissionRequest.commands`).

Inbox: none closed
