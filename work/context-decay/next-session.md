> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s13): V9d run 2 — verify a supervised Copilot CLI chain live, with the user at a terminal.**
Codex passed in s12 (results.md, "Run 1b verdict"). Now do the same for Copilot CLI, then finish PR #75.

1. **Pre-flight (you):** `command -v copilot && copilot --version`. Check that the workspace is in
   `~/.copilot/config.json` `trustedFolders`. Check that the copilot hook config is committed
   (`docs/context-budget.md` → "Hook trust"). Missing → tell the user the fix and stop there.
2. **Hand the user the commands** from `work/v9d-chain-probe/runbook.md` → "Run 2" (the
   `CONTEXT_DUMB_ZONE_*` exports, then `--reset-cap --reopen`, then the real run with
   `--min-lifetime 0`). They run it in their own terminal; you cannot (it needs a tty).
3. **While it runs:** watch `tail -f work/v9d-chain-probe/.session-loop.log` and `ps` for the
   copilot pids. Check each session: does it register with `runtime=copilot-cli` and
   threshold=2000 (the s12 env fix, first live check)? Does the turn-end hook end the TUI by itself?
   Is the terminal clean afterwards (the s12 reset fix, first live check)? Ask the user to confirm
   whether each window closed on its own or whether they pressed a key.
4. **Record** in `work/v9d-chain-probe/results.md` ("Run 2"). On PASS, set copilot-cli in the
   support matrix in `docs/context-budget.md` (search "copilot-cli — unverified"). On FAIL, diagnose
   the way s11/s12 did for codex (the pid the turn-end kill targets: `budget_hook_exit` in
   `scripts/hooks/context-budget-hook-lib.sh`; `resolve_runtime_pid`). Fix on a branch off main, test first.
5. **PR #75** (branch `docs/context-budget-explainer`, `db999a1` unpushed): set comment-12 rows (Codex: verified;
   Copilot CLI: per run 2), push the PR branch, and reply to all 12 Sourcery comments
   (`gh api repos/kashman001/ai-workspace-template/pulls/75/comments`; (8) phone labels: reply only).
   Tell the user the PR also carries 5 work-item commits from main.
6. Then ask once: retire the claude.ai artifact + `context-decay-explainer.html`, or keep them in sync?

**No human in the loop:** steps 2–3 need the user. If nobody answers, do the pre-flight and PR #75
prep (rows + reply drafts in `work/context-decay/pr75-replies.md`), commit, and stop with the run-2 question open.

**Watch mode** (background): the rollover-cost verdict is in `savings-validation-2026-09-10.md`
(predicted floor did not materialize). Pending decision: pursue further or close. Don't start it unasked.

## Read these, in order

1. This file.
2. `work/v9d-chain-probe/runbook.md` and `results.md`.
3. TOP block of `handoff.md` (session #12).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth on this machine — settled dead ends (`docs/operational-knowledge.md`).
- Turn-1/standing-context trims — declined by user 2026-08-07.
- Security/PII audit — done session #6; do not re-scan or re-raise.
- The codex "supervised vs --check disagree" question — resolved s12 (sandbox EPERM, results.md).
- Explainer Codex/Copilot CLI "unattended chains supported" wording — the user kept it (decisions.md).

## Open items

1. `launch-next-session.sh` clobbers exported `CONTEXT_DUMB_ZONE_*` on the unsupervised path, the
   same pattern s12 fixed in `session-loop.sh`. Not changed; raise it with the user only if it matters.
2. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change
   (history rewritten session #6).
3. Gemini live-response verification — needs a user `GEMINI_API_KEY`.
4. Push of main is the user's call (local main is 12 ahead of origin).

## State snapshot

Branch `main` checked out (local, includes the merged `fix/runtime-pid-outermost`), clean tree.
No probe supervisor running. `ROLLOVER_RELAUNCH=manual`. Older notes: `handoff-archive.md`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE: change your work to match it, and the next launcher you write.
3. Mission step 1 (Copilot pre-flight), then hand the user the run-2 commands.
