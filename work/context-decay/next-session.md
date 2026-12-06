> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s15): land the two delivery PRs, then settle the leftovers.**
`origin/main` is protected (PR + status checks; direct push is refused —
`docs/operational-knowledge.md`, last entry). Local main went up as branch
`deliver/main-s14`, **PR #76** (25 commits: Codex pid/turn-end fixes, Copilot approvals incl.
printf/exit, work-item records). **PR #75** is the explainer page. 5 work-item commits ride on both;
either merge order is clean.

1. Check CI: `gh pr checks 76`, `gh pr checks 75`. A failure → fix on the PR branch
   (for #76 commit on local main, then `git push origin main:deliver/main-s14`). Reproduce Linux
   failures per `docs/operational-knowledge.md` → "BSD-only idioms".
2. Merging is the user's call: report both PRs' check status and ask once
   ("merge #76 then #75?"). After merges: `git pull --ff-only origin main` in the main checkout.
3. Then ask the user, one question at a time:
   a. `fix/session-lock-noclobber` (005f835, local only) conflicts with origin/main and looks
      superseded by PRs #73/#74 — discard?
   b. Delete ~12 stale local branches + 3 worktrees under `.claude/worktrees/` (doc-review-skill,
      stage4, tir-s2)? None holds anything off origin (s14 inventory, ledger block 14).
   c. Retire the claude.ai explainer artifact + `context-decay-explainer.html`, or keep in sync?
4. Optional, only if the user wants it: live run 4 of the V9d probe to see the printf/exit rules
   remove the last prompt (runbook "Run 2" commands; `--reset-cap --reopen` first).

**No human in the loop:** do step 1 (and CI fixes), record the status in the ledger, stop with the
merge question open. Never merge, push to main, or delete branches unattended.

**Watch mode** (background): rollover-cost verdict in `savings-validation-2026-09-10.md`;
pursue or close is pending. Don't start it unasked.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #14) — includes the undelivered inventory.

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth on this machine — settled dead ends (`docs/operational-knowledge.md`).
- Turn-1/standing-context trims — declined by user 2026-08-07.
- Copilot permission design — settled (decisions.md s13 + s14): rules per script + printf/exit;
  hook allows lone script calls. Don't re-probe.
- PR #75 review comments — all 12 replied (s14); drafts in `pr75-replies.md`.

## Open items

1. `session-loop.sh` silently ignores `--runtime` when a command is already staged. Not fixed.
2. `launch-next-session.sh` clobbers exported `CONTEXT_DUMB_ZONE_*` on the unsupervised path. Not changed.
3. Hand-started Copilot sessions (hook only) still prompt on chained commands.
4. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
5. Gemini live-response verification — needs a user `GEMINI_API_KEY`.
6. Not inventoried: ~28 other `origin/*` branches.

## State snapshot

Branch `main` (local) = `origin/deliver/main-s14` plus the s14 rollover commit (push it to the
PR branch: `git push origin main:deliver/main-s14`). Clean tree after that commit. v9d-chain-probe
at cap, `staged` = #10. `ROLLOVER_RELAUNCH=manual`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE: change your work to match it, and the next launcher you write.
3. Mission step 1: `gh pr checks 76; gh pr checks 75`.
