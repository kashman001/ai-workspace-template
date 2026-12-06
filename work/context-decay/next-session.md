> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s16) — user steer (end of s15): close the hand-started Copilot gap (open item 3),
fix the stale Copilot doc lines, and ship it all in ONE PR together with the s15 checkpoint commit.**

1. **Hand-started Copilot sessions still prompt on chained commands.** Today only launcher-started
   Copilot runs get `--allow-tool shell(scripts/<name>:*)` + `printf`/`exit` rules; a hand-started
   session has just `.github/hooks/workspace-scripts.json` → `scripts/hooks/copilot-allow-workspace-scripts.sh`,
   which answers `allow` only for a lone `scripts/<name>` call and stays silent on chains, pipes,
   redirects. Start from `decisions.md` (s13 + s14 entries): s14 chose launcher rules over hook
   chain-parsing *for launched runs* — that rejection is now reopened for the hand-started case.
   Brainstorm first (`superpowers:brainstorming`), one question at a time with the user. Candidates
   to weigh: (a) the hook splits a chain and allows it when every part is a workspace script or a
   read-only/`printf`/`exit` command — Copilot itself already splits chains per part
   (s14 learning: flagged parts in `.data.permissionRequest.commands`); (b) a repo- or user-level
   Copilot allow config, if Copilot CLI has one (check current docs; don't assume); (c) a documented
   hand-start wrapper that adds the launcher's rules. Then `tdd`: fixture tests in
   `scripts/tests/` first, seen red. Live check needs the user to start Copilot by hand
   (interactive step — ask).
2. **Doc fixes in `docs/context-budget.md`** (re-check each after step 1 — the work may change them):
   - Copilot CLI row of the runtime table (~line 766) says "No live CLI session has run in this
     workspace yet — the ledger has no copilot-cli records". V9d runs (s13/s14) contradict it —
     verify against `.context-budget/context-ledger.jsonl` and `work/v9d-chain-probe/results.md`.
   - Support-matrix paragraph (~line 888) says copilot `sessionStart` is "fixture-tested only, with
     no live run yet" — check whether the V9d runs exercised it (registry/ledger evidence) and fix.
   - Update the support-matrix sentence on hand-started Copilot to match what step 1 ships.
3. **Deliver:** one PR from a branch (`git push origin main:<branch>`,
   `gh pr create --base main --head <branch>`) carrying fda7597 (s15 checkpoint) + this work.
   Backlog: file/resolve a card per `CONTEXT.md` → "Template Backlog". Merging is the user's call.

**No human in the loop:** record status in the ledger and stop. Never merge, push to main, or delete branches unattended.

**Watch mode** (background): rollover-cost verdict in `savings-validation-2026-09-10.md`;
pursue or close is pending. Don't start it unasked.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #15 — includes the drift-sweep WARN for a person).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth on this machine — settled dead ends (`docs/operational-knowledge.md`).
- Turn-1/standing-context trims — declined by user 2026-08-07.
- Copilot *launcher* permission rules — settled (decisions.md s13 + s14); only the hand-started
  case is reopened (Mission step 1).
- Explainer: `docs/context-budget-explainer.html` is the only copy; the artifact is deleted.
- Local branch/worktree cleanup — done s15; remote branches deliberately left.

## Open items

1. `session-loop.sh` silently ignores `--runtime` when a command is already staged. Not fixed.
2. `launch-next-session.sh` clobbers exported `CONTEXT_DUMB_ZONE_*` on the unsupervised path. Not changed.
3. Hand-started Copilot sessions (hook only) still prompt on chained commands — **s16 focus**.
4. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
5. Gemini live-response verification — needs a user `GEMINI_API_KEY`.
6. Not inventoried: ~28 `origin/*` branches (user chose local-only cleanup in s15).

## State snapshot

Branch `main`, clean tree, 1 commit ahead of origin/main (s15 checkpoint). PRs #75/#76/#77 merged. Only local branch: main;
no extra worktrees. v9d-chain-probe at cap, `staged` = #10. `ROLLOVER_RELAUNCH=manual`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE: change your work to match it, and the next launcher you write.
3. `git fetch -q origin && git status -sb` — expect 1+ ahead (fda7597 …), then Mission step 1.
