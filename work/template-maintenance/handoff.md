<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 30 (2026-12-06): Home Repo review delivered as PR #81

**Summary.** Reviewed Matt Pocock's Home Repo video and article for this template. Delivered as PR #81 (`work/template-maintenance-home-repo`): registry rules (Read-first field, missing-clone, worktree, scale), Done-when lines on `onboard-repo`, `checkpoint` and `doc-review`, backlog cards M56 (open) and L128 (resolved, archived). Written locally as M53/L106; renumbered because upstream had taken those IDs.

**Decisions.** Vendored skills (`to-spec`, `to-tickets`, `triage`, `wayfinder`, `writing-for-agents`) got no edits: `sync-vendored-skills.sh` would overwrite them. Local `main` was reset to `origin/main` (old tip on `backup/main-pre-reset-ceaadf6`).

**Verification.** `run-checks.sh --fast` 40/1; the one failure is `check-dependencies.sh` (gitleaks, `core.hooksPath` missing on this Mac), not the diff. CI on #81 not yet seen.

**Open questions.** Numbering: this session registered as 30, but `origin/main` already had a session 30 (2026-11-27). This block reuses 30 to satisfy the launcher; the duplicate heading needs a proper fix.

**Learnings:** a local `main` left unpushed for days diverges; build the PR branch off `origin/main` and re-apply backlog edits by script, not cherry-pick.

**Inbox.** none closed.

**Suggested skills.** `checkpoint` if nothing is queued; `to-spec` or `grill-with-docs` for M56.

# Session Handoff — 30 (2026-11-27): Matt Pocock skills refreshed; rollover/checkpoint unchanged

**Summary.** User asked to refresh the Matt Pocock skills and check whether `session-rollover`/`checkpoint` (which inline three rules from upstream `handoff`) needed updating. `aba3dbf` re-synced the set `4ae2317` → `70c7fbb`: content changes only in `domain-modeling` GLOSSARY-FORMAT and `to-tickets` (Parent names the parent's title); backlog log row added. Upstream `handoff` and `claude-handoff` are unchanged since the old pin, and the inlined contract still matches, so neither workspace skill changed. Pushed `main` on request (`b864e37..aba3dbf`). Also gave the user a prompt to copy this Mac's ccstatusline setup to another Mac (no repo change).

**Decisions.** Work done in a temporary worktree on `main`, because the main checkout was on another item's branch (`work/workspace-board`, later `fix/copilot-allow-exit-printf`). No change to `checkpoint`/`session-rollover` (commit trailer).

**Verification.** `run-checks.sh` 47/0 after the sync. Push: `b864e37..aba3dbf main -> main`.

**Open questions.** None. Note for the user: this Mac's status line runs `npx -y ccstatusline@latest` every 10 s, while `docs/recommended-tooling.md` §1 recommends a global install and 60 s.

**Inbox.** none closed.

**Suggested skills.** `checkpoint` if nothing is queued; `diagnosing-bugs` when `test-jev.sh` next goes red (L105).

# Session Handoff — 29 (2026-11-26): L97 handed to workspace-board

**Summary.** Started the L97 grill with the user (one question at a time). Answers: build a small "needs me" view for the morning check after overnight loops; list hitl frontier nodes, interactive pauses nobody resumed, and BLOCKED/NEEDS_CONTEXT returns; leave out open dispatches (the user wanted a separate work item for them) and pending inbox entries. Before scaffolding that item, found `work/workspace-board/` already owns L97 (its README "absorbs L97"), with a live loop (`session-loop.sh workspace-board --reopen`) whose session 2 has uncommitted decisions today, including a broader "needs me" column. On the user's OK: no build here and no new work item. The user's answers went to workspace-board's inbox as steer `20261126T153129Z-c8ccc5eb-9c96`, and the L97 card got an Update line pointing there.

**Decisions.** L97 is owned by workspace-board, not template-maintenance (one owner per piece of work). The open-dispatch work item is dropped; workspace-board settles it with the user.

**Verification.** `inbox.sh add` printed the id; backlog edit is one `<p>` in the L97 card.

**Open questions.** None here. The overlap came from the L97 card never naming workspace-board; it does now.

**Inbox.** none closed.

**Suggested skills.** `checkpoint` if nothing is queued; `diagnosing-bugs` when `test-jev.sh` next goes red (L105).


# Session Handoff — 28 (2026-11-26): M52 fixed — checkpoint leaves through the stop door

**Summary.** The supervisor reopened the chain (the s28 block above this one in time ended `quit_plain`). The launcher was stale: concurrent-sessions closed today, so three cards were open (M52, L97, L105). The user picked M52. `96aaa0b` adds checkpoint step 4, "Leave through the stop door" (`context-budget.sh close --check`, then `close`, for a session bound to a work item), adds a matching Verification line, and lists five steps in `.claude/commands/checkpoint.md`. M52 moved to the archive; scorecard 2/159/5/0/6. The user then asked for L105: not reproducible (3 solo runs, 8 parallel, full `run-checks.sh` 47/0; `python3` starts in 0.03 s). `start_stub` in `test-jev.sh` now keeps the stub's stderr and says *exited* or *still running*; both branches forced on a throwaway copy. Card stays open with an Update line. The session ended through the new step twice (closed after M52, re-registered for L105).

**Decisions.** Keep `disable-model-invocation: true` on `skills/checkpoint`. There is no `.claude/skills/`, so Claude Code never loads `skills/` as skills, and the flag did not cause the child to load the global copy (commit trailer).

**Verification.** `run-checks.sh --fast` 36/0; full `run-checks.sh` 47/0; `test-jev.sh` 182/0 after the change. `close` → `ok seq=28 door=stop`.

**Open questions.** None. On the user's OK, the global `~/.claude/skills/checkpoint/SKILL.md` (which the name `checkpoint` resolves to in Claude Code) got a guarded step 4: `close` only when the project has `scripts/context-budget.sh` and the session is bound; a project's own `skills/checkpoint` takes precedence. The duplicate "28" numbering is left as is (user agreed). Numbering: the record said seq 27 for the session that wrote the earlier "28" block, so this block also says 28, matching the record.

**Inbox.** none closed.

**Suggested skills.** `diagnosing-bugs` when `test-jev.sh` next goes red; `grill-with-docs` for L97.

# Session Handoff — 28 (2026-11-08): stale launcher fixed; origin PRs #67/#68 integrated; pushed

**Summary.** Short session, no mission. The s27 launcher listed L85/L86 as open; both were resolved 2026-10-18, so the only open card is L97 (deferred on concurrent-sessions R1). `06fe147` fixed the launcher. On the user's push request origin had diverged (PRs #67, #68: session-loop closed-plan unbind, watchdog re-read); rebased the 4 unpushed commits onto it, then `affaf57` added the missing backlog row for both PRs and brought the plan-binding wording in the `session-loop.sh` header and `docs/context-budget.md` in line with #67. Pushed `9cbca15..affaf57`.

**Decisions.** Rebase, not merge, for the unpushed local commits (no file overlap with origin). Wording-only follow-up to #67 (commit trailer).

**Verification.** `test-session-loop.sh` 164/0 after the rebase; `bash -n scripts/session-loop.sh`. `check-drift.sh` exit 0, one pre-existing WARN (TADR-0009 cites the removed `rollover-clear-seed.sh`, ADR history; left for a person).

**Open questions.** None. User's next stop is `work/concurrent-sessions/` (gave them `scripts/session-loop.sh concurrent-sessions --runtime claude`; its first session asks the user what concurrency is for).

**Suggested skills.** `checkpoint` if nothing is queued; `grill-with-docs` if L97 is picked up.

# Session Handoff — 27 (2026-11-07): vendored skills refreshed from all four upstreams; 3 pstack skills added

**Summary.** `83adec7` refreshed every vendored upstream (Matt Pocock `4ae2317`, Addy Osmani `353ae84`, pstack `c742dd6`, TypeSafe `302eea6` v0.6.2 by hand). `a95b1fe` vendored three user-invoked pstack skills: `create-formal-verification-skill` (patched: no `statechart`, output at `skills/formal-verify-<area>/`), `maintain-formal-verification-skill`, `sharpen`. Not pushed: main is 2 ahead of origin.

**Decisions.** Keep `skills/code-review/workspace.patch`: mattpocock/skills#1242 closed *not planned*, so the sync's "may have landed" note is a false alarm. Five other new upstream skills left: `skill-packs-analysis.md` → "Refresh evaluation (2026-11-07)".

**Verification.** `run-checks.sh` 46/46 after each commit; two re-syncs idempotent; a broken patch makes the sync fail by name. Always-loaded cost +291 B (slash-command descriptions); model-invoked budget unchanged at 7078/7500.

**Open questions.** None new. Still open from s26: L85, L86.

**Suggested skills.** `checkpoint` if nothing is queued.

Learnings:
- The sync's `rsync --delete` wipes any non-patch file in a vendored skill dir (a `.bak` vanished mid-test); back up outside the dir.
- Patches fail at `-F0` on pure line shifts; regenerate by applying with fuzz in a scratch copy and re-diffing.
- Clones now at `~/Developer/references/{mattpocock-skills,addyosmani-agent-skills,cursor-plugins (sparse pstack/)}`.

# Session Handoff — 26 (2026-10-12): plan.sh `plans` verb; origin refresh; pushed

**Summary.** The queued mission is done. Backlog 2/142/5/0/6 (open: L85, L86). A concurrent session fixed L87 (`0ae0eb1`).

**What got done (on main, pushed at `84401dd`):**
- Merged origin: PR #65 (`482ec7b`, stray files in `nodes/` no longer break `plan.sh`). It had no backlog card, so this session filed **L88** as resolved.
- **L89**: `scripts/plan.sh plans` prints `status` for every work item's plans, one line each; `--json` too. It resolves no project (`--project` narrows to one item). A plan that fails to load gets an error row, then exit 1. Tests T22a–i went red (9) before the verb existed. Documented in `docs/plans.md` and the usage header.

**Verified:** test-plan 279/0; `run-checks.sh` 44/0/0. The push went `f0304c1..84401dd`. TEMPLATE_VERSION was already 2026-10-12, so no bump.

**Decision:** a new verb instead of `status --all`, because `status` reads one plan and has no item column (commit trailer).
