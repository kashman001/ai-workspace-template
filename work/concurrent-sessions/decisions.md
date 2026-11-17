# Decisions — concurrent-sessions

Tier-2 decision notes (skills/decision-log/SKILL.md). Append-only, newest last.

## 2026-11-15 — One session loop per work item; helpers own nothing
**Chose:** At most one session loop per work item. Other sessions in the same item are helpers (subagents, or separate worktree sessions) that own nothing — no launcher, ledger, record or plan-node writes — and report back to the loop's owner. Parallel streams that each need their own loop become separate work items, which already run side by side safely.
**Because:** Everything per-item assumes one writer: `next-session.md` is replaced each rollover, `handoff.md` has one session-number sequence, `session-state.json` has one session/supervisor slot (`session-loop.sh` refuses a second loop with `supervisor_live`), `plan.sh start` claims a node without a lock, and one checkout means a shared index and branch. The only gain from a second loop — throughput on independent streams — is had more cheaply by splitting the item or using isolated subagents (`isolated: yes` plan nodes). Matches the "one owner, helpers report back" alternative accepted 2026-10-18 (input-external-tools-review.md, R1).
**Rejected:** Multiple concurrent loops within one work item — would need per-loop session numbers, launchers and ledgers, locked node claims, a supervisor slot per loop and a worktree per loop, for a benefit splitting already gives.
**Blast radius:** Scope of this item narrows to defining the helper role (how a non-loop session records what it did, and what stops it writing owner files) and whether a loop must have a plan. Informs L97 / the planned `workspace-board` item (one live loop per row).
**Promote?:** maybe — promote to a TADR once this item closes with the helper role defined and the rule unchanged.

## 2026-11-15 — Helper sessions are for watch/steer and review, via one inbox
**Chose:** The use case anchoring this research is (a) watching/steering a running loop and (c) reviewing its output. Both are one helper role: a helper session may read anything but writes only to a single per-item inbox file; the loop's next session reads the inbox at start. Helpers never write `next-session.md`, `handoff.md`, `session-state.json` or plan state.
**Because:** The user runs loops unattended overnight and wants to review and redirect them without stopping them. Today the only steering channel is editing `next-session.md`, which each rollover replaces, so a steer can be silently lost. Review is read-only and its findings fit the same inbox — one mechanism, not two.
**Rejected:** (b) parallel work as a helper use case — already covered by subagents or splitting the item (note above); defining separate steer and review mechanisms — two conventions for one need.
**Blast radius:** research.md scope; later spec for the inbox convention, the loop's start-of-session read, and a guard against helper writes to owner files.
**Promote?:** maybe — together with the one-loop note, once the inbox is built.

## 2026-11-15 — A session loop's plan stays optional
**Chose:** Keep today's behaviour: `session-loop.sh` binds a plan when one resolves (`--plan`, else `chain.plan`, else the item's single open plan) and runs plan-less otherwise. No refusal, no `--no-plan` flag.
**Because:** The plan already belongs to the work item, so a loop on an item with an open plan picks it up without being told; the user's "a plan has to be attached to the loop" is already met in practice. A hard requirement would block plan-less research items from looping.
**Rejected:** Always refuse a loop without a plan — blocks research/quick-fix items; refuse unless `--no-plan` — adds a flag and a refusal for a gap the binding rule already closes.
**Blast radius:** None — no change to `scripts/session-loop.sh`. The per-session "did it advance a plan node" check is not pursued.
**Promote?:** no

## 2026-11-17 — The inbox is a folder, one file per entry
**Chose:** `work/<item>/inbox/`: each helper entry is a new file (written to a temp name, then `mv`); the owner moves a handled entry to `inbox/done/` once it has acted on it.
**Because:** Helpers only ever create new files, so no write can race another — no lock, no entry parser, no id collisions or fake "consumed" lines, no stray lock file to git-ignore. Raised by the Gemini reviewer (external-reviews/synthesis.md); the other findings in that synthesis go into the spec unchanged.
**Rejected:** one append-only `inbox.md` written under the session-lib lock (research.md §A) — needs a lock, a parser, unique ids and escaping for the same result.
**Blast radius:** research.md §A and §F step 1 (inbox.sh) change shape; the board counts files in `inbox/` instead of parsing one file; the stall guard excludes `inbox/`.
**Promote?:** maybe — with the helper-role notes, once built.

## 2026-11-17 — Helpers get their own worktree (S11); deny hook stays out

Decision: add S11 — `inbox.sh helper <item>` puts a helper in its own git worktree, so its
accidental edits never reach the loop's checkout. Why: every session runs as the same OS
user, so no portable mechanism can block a helper's writes; isolation is the portable way
to stop the accidental case, which is the realistic one. Rejected: the Claude `PreToolUse`
deny hook in the first slice (misses shell writes and other runtimes; may misfire under
Copilot CLI, unverified); a supervisor between-sessions change check (misses edits while an
owner session runs) — both left as non-goals. Decided with the user in session 5.

## 2026-11-17 — S7 has no override flag

Decision: while a supervisor is live, `register` refuses every change of owner with no
override; a human takes over by stopping the supervisor first. Why: stopping the loop is
one keypress, and an override flag is something a helper agent could copy and run.
Rejected: `--takeover --force-supervised`. Decided with the user in session 5.

## 2026-11-17 — Helper worktrees live in `.worktrees/`, not `.claude/worktrees/`

Decision: S11 puts helper worktrees at `.worktrees/helper-<item>/` and adds `.worktrees/`
to `.gitignore`. Why: helpers run on Codex, Gemini and Copilot too; a Claude-named folder
suggests the feature is Claude-only. Rejected: reusing the already-ignored
`.claude/worktrees/` (saves one gitignore line). Decided with the user in session 5.
