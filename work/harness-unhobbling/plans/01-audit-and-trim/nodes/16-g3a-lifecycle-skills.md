---
id: 16-g3a-lifecycle-skills
title: G3a — checkpoint, session-rollover, create-work-item, work-directory-conventions.md (F23–F30)
status: done
kind: work
wave: 4
blocked_by: [14-reconcile-w3]
sessions: [5]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G3a (F23–F30), applying its verdict and the "User answers" section. Files: `skills/{checkpoint,session-rollover,create-work-item}` and `docs/work-directory-conventions.md`. Read `skills/writing-for-agents/SKILL.md` first. session-rollover step 6 matches G4's final behaviour (see node `10-g4-scripts` Log) and `CONTEXT.md`'s one-line pointer (G1, Q3). One ledger-heading spelling and one ledger-insert rule across all three skills and the conventions doc.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.
Also from G1's Log: `skills/session-rollover/SKILL.md:280` still says "First actions" — align with G4's F31 fix.
From G4's Log (final behaviour, PR #96): session-rollover :288 quotes the old "First actions" prompt; :166 step 5 puts the mandatory register/inbox bullets under "First actions" — move under START HERE (test-inbox.sh I16a pins that bullet); step 6 uses node 10's FINAL wording.

## Acceptance

- [ ] Each G3a row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [ ] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes (name any skipped check as skipped)
- [ ] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s5 · started, tier standard
- s5-b · F23–F30 fixed — PR #99 (5 files, +85 −76). Ledger heading: `# Session Handoff — <N> (<YYYY-MM-DD>): <summary>` everywhere (older forms still accepted). Insert rule written once in work-directory-conventions.md "Writing a ledger block": new block right after the purpose comment's `-->`, anchored on that line; skills point there. F30: one Done-when per step, Verification blocks removed (create-work-item already single-check). Step 5 bullet → **>>> START HERE <<<** with register+inbox under it; step 6 quotes START HERE and the hands-off kill-limit sentence.
- s5-b · out-of-group: scripts/tests/test-inbox.sh I16a/I16c patterns follow the renamed bullet (108/3 before, 111/0 after)
- s5-b · run-checks 54/2 (check-dependencies host; A19c under concurrency) — vscode suite 116/0 when re-run truly alone
- s5-b · stale (→ node 26): docs/inbox.md:132 "First actions"; docs/context-budget.md:429 old prompt; operational-knowledge.md:338 anchors on `^# Session Handoff` (conflicts with `-->` rule); scripts/check-ledger.py:9 + tests/test-check-ledger.py:8 cite a nonexistent section. G2: .claude/commands/checkpoint.md:8-14, session-rollover.md:9-14 (check against node 15's PR)
- s5 · verified: PR #99 base main at 3678d04, 5 files (4 G3a + test-inbox.sh, justified), Decision: line present, diff read (test-inbox patterns, START HERE bullet, step-6 limit sentence).
- s5 · done
