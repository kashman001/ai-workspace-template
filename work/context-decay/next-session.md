> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s17) — interactive. Re-pose to the user verbatim:**
> "The push of `deliver/main-s16` was blocked by the permission checker. Shall I push it and open
> the one PR (s15 checkpoint + s16 launcher + Copilot wrapper + VS Code doc fix), or will you run
> `git push origin main:deliver/main-s16 && gh pr create --base main --head deliver/main-s16 --fill`?"

1. **Deliver** (on the user's go): push `main:deliver/main-s16`, `gh pr create --base main --head
   deliver/main-s16`; PR body per the `pr` skill; then handle review. Merging is the user's call.
   Before opening, re-run `scripts/run-checks.sh` (the full suite was not re-run after the
   `test-emit-mode.sh` fixture fix; that suite alone is green).
2. **Ask the user** whether a fresh VS Code agent chat now runs
   `scripts/plan.sh status --project context-decay; printf 'rc=%s\n' "$?"` unprompted (their User
   settings got the merged rules in s16). If yes, note it in docs/context-budget.md's support matrix.
3. **Investigate** why the user's VS Code Copilot session measured against `threshold=2000`
   (the V9d probe value) and auto-started a rollover: find where `CONTEXT_DUMB_ZONE_*` comes from
   for VS Code sessions (env leak from a V9d terminal? a per-item `context-budget.env`?). Diagnose
   first (`diagnosing-bugs`); fix test-first.

**No human in the loop:** record status in the ledger and stop. Never merge, push to main, or delete branches unattended.

**Watch mode** (background): rollover-cost verdict in `savings-validation-2026-09-10.md`;
pursue or close is pending. Don't start it unasked.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #16).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth on this machine — settled dead ends (`docs/operational-knowledge.md`).
- Turn-1/standing-context trims — declined by user 2026-08-07.
- Copilot permission rules — settled (decisions.md s13, s14, s16): launcher + `scripts/copilot.sh`
  wrapper for the CLI; hook stays lone-script only (a hook allow skips per-part checks);
  VS Code block in `.vscode/settings.json` is a reference copy (VS Code ignores it there).
- Explainer: `docs/context-budget-explainer.html` is the only copy.

## Open items

1. `session-loop.sh` silently ignores `--runtime` when a command is already staged. Not fixed.
2. `launch-next-session.sh` clobbers exported `CONTEXT_DUMB_ZONE_*` on the unsupervised path. Not changed.
3. VS Code session threshold=2000 (Mission step 3) — may relate to item 2.
4. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
5. Gemini live-response verification — needs a user `GEMINI_API_KEY`.
6. Not inventoried: ~28 `origin/*` branches.
7. `launch-next-session.sh` freshness gate false-positive: VS Code agent-host "baseline checkpoint" commits (no branch, e.g. 6e5db97) trip `launcher_stale refs=unknown`; s16 staged with `--skip-freshness`. Fix: ignore commits not reachable from any ref.

## State snapshot

Branch `main`, 5 ahead of origin/main (fda7597, 6bb6818, 1f15ce0, 7b63da8, s16 rollover commit),
nothing pushed. Supervisor live. `ROLLOVER_RELAUNCH=manual`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE.
3. `git fetch -q origin && git status -sb` — expect 5 ahead; then re-pose the Mission question.
