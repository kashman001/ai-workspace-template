> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s16): no delivery pending except 2 small local commits; pick from open items with the user.**

1. The s15 commits went up as **PR #77** (`deliver/main-s15`). If still open: `gh pr checks 77`,
   report, merging is the user's call; after merge `git pull --ff-only origin main`.
   For any later local commits: `origin/main` is protected, so deliver via
   `git push origin main:<branch>` then `gh pr create --base main --head <branch>` (the `--head`
   is required — the checkout stays on `main`). Pushing/opening a PR is the user's call: ask once.
2. Then ask the user which open item (below) to take, if any. One question at a time.
3. Optional, only if the user wants it: live run 4 of the V9d probe to see the printf/exit rules
   remove the last prompt (`work/v9d-chain-probe/` runbook "Run 2" commands; `--reset-cap --reopen` first).

**No human in the loop:** record status in the ledger and stop. Never merge, push to main, or delete branches unattended.

**Watch mode** (background): rollover-cost verdict in `savings-validation-2026-09-10.md`;
pursue or close is pending. Don't start it unasked.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #15).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth on this machine — settled dead ends (`docs/operational-knowledge.md`).
- Turn-1/standing-context trims — declined by user 2026-08-07.
- Copilot permission design — settled (decisions.md s13 + s14). Don't re-probe.
- Explainer: `docs/context-budget-explainer.html` is the only copy; the artifact is deleted.
- Local branch/worktree cleanup — done s15; remote branches deliberately left.

## Open items

1. `session-loop.sh` silently ignores `--runtime` when a command is already staged. Not fixed.
2. `launch-next-session.sh` clobbers exported `CONTEXT_DUMB_ZONE_*` on the unsupervised path. Not changed.
3. Hand-started Copilot sessions (hook only) still prompt on chained commands.
4. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
5. Gemini live-response verification — needs a user `GEMINI_API_KEY`.
6. Not inventoried: ~28 `origin/*` branches (user chose local-only cleanup in s15).

## State snapshot

Branch `main`, clean tree; s15 commits on PR #77 (`deliver/main-s15`). Only local branch: main;
no extra worktrees. v9d-chain-probe at cap, `staged` = #10. `ROLLOVER_RELAUNCH=manual`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE: change your work to match it, and the next launcher you write.
3. `git fetch -q origin && git status -sb` — confirm the ahead count, then Mission step 1.
