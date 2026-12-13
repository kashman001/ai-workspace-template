<!-- Archive of older handoff.md blocks, newest on top. Convention: docs/work-directory-conventions.md. -->

# Session Handoff — 5 (2026-12-13)

**Summary:** Closed waves 3, 4 and the work half of 5. Merged #96; ran `14-reconcile-w3`; dispatched and verified wave 4 (PRs #97–#101) and wave 5 (21 → #103, 22 → `upstream-reports.md`, 23 → #104); `20-reconcile-w4` done with backlog PR #102 (L134, F91, untrack `.pyc`). All PRs #92–#104 merged. Next: `24-reconcile-w5`.

**Decisions:** L96 note handed to node 26 instead of a one-line PR; `.pyc` untracked in #102 instead of a card (#96 committed them). Both in the commits' `Decision:` lines.

**Current state:** branch `work/harness-unhobbling` committed; no worktrees left. Node 24 carries a G9 follow-up fix PR; node 26's Goal holds every stale-doc follow-up from waves 3–5. Untracked `work/harness-audit-scripts/`, `work/vendored-prompt-audit/` are the user's old audit leftovers (not this item's). The work branch is behind `main` (it holds only plan state); fix PRs branch off `origin/main`.

**Open questions:** none blocking. Node 25 (file upstream reports) is the user's step.

**Suggested skills:** `plans` (reconcile 24), `writing-for-agents`, `code-review` (wave 7).

Learnings:
- A19c (`test-session-loop-vscode.sh:407`) counts drivers host-wide, so parallel agents' check runs fail it — backlog L134.
- The permission classifier refused auto-merging a PR that untracks files (#102) though plan PRs merged fine; the user then approved it.
- The user wants WARN rollovers to happen without asking when they've said they're away; set `ROLLOVER_RELAUNCH=auto` in this item's `context-budget.env`.

Inbox: none closed

# Session Handoff — 4 (2026-12-12)

**Summary:** Ran `08-reconcile-w2` (structural replan): added waves 3–7 (nodes 09–29). Created `work/budget-probe` (Q2). Retired the audit leftovers with the user's OK: root `audit/` removed, three items marked Superseded (b62ef3a was already off `main`). Dispatched wave 3 (09–13) as five worktree subagents.

**Decisions:** `decisions.md`: fix PRs branch off `origin/main` (user's choice), wave split + GV three-way split + drift check extends `check-drift.sh`.

**Current state:** commit a93d8f4 on `work/harness-unhobbling` holds the replan. Nodes 09–13 `doing`. Subagent prompt shape: read the node + findings rows on the work branch, copy them out, `git switch -c fix/hu-<slug> origin/main`, edit only the group's files, run checks, commit with `Decision:` trailer, push, `gh pr create`, never merge; don't touch plan files; report Log lines + PR URL + commands + stale out-of-group docs.

**Open questions:** none blocking. The user merges each wave's PRs before its reconcile.

Learnings:
- zsh doesn't word-split `$VAR`: pass `--project=<item>` as one word to `plan.sh` in shell helpers.
- `git add` with a pathspec that no longer exists aborts the whole add; the commit then holds only what was already staged. Check `git show --stat` after committing.

Later: all five wave-3 nodes done after on-disk checks (PR diffs, trailers, base). The user authorized merging; #92–#95 merged after green checks, #96 queued behind its checks. G4 renamed the exported limit `TF_SESSION_KILL_AFTER` (G5's doc says otherwise → node 26). Follow-ups were written into nodes 15, 16, 17, 18, 19, 26. Rolled over at WARN (~175K).
- Every agent's run-checks hit the same two host failures: no gitleaks/hooksPath, and A19c (also fails on a clean main). So the pre-commit secret scan didn't run locally; CI's secret-scan job passed on each PR.

Inbox: none closed

# Session Handoff — 2 (2026-12-12)

**Summary:** Ran wave 1 and 2 of `plans/01-audit-and-trim`. Four parallel report-only passes (nodes 02–05) plus the user's five Claude audits were merged into `findings.md`: 124 rows and 11 fix groups. The user answered Q1–Q8 (all as recommended) and approved the rest of the table. Nodes 01–07 are done; `08-reconcile-w2` is next.

**Decisions:** `decisions.md`: vendor-neutral verdicts, and a final docs-accuracy wave. User answers: `findings.md` → "User answers".

**Current state:** branch `work/harness-unhobbling` holds this item's files, committed. Nothing in the template changed yet. The user's audit sessions left `work/{docs-prompt-audit,harness-audit-scripts,vendored-prompt-audit}`, the root `audit/` copies and local commit b62ef3a on `main`. The user said retire them; that hasn't been done.

**Open questions:** none blocking.

**Suggested skills:** `plans` (reconcile + structural replan), `writing-for-agents` (before editing `skills/`), `decision-log`, `code-review` (review wave).

Learnings:
- This session hit F03 itself: the SessionStart register didn't bind the item, so `register --project` was needed at rollover.
- Subagents can't write report files with Write (harness policy). Have them return text, or give them a node file they're allowed to edit.

Inbox: none closed

# Session Handoff — 2026-12-12 (session 1: scaffold + source review)

Reviewed the video through its auto-captions (yt-dlp) and the Anthropic post (fetched by a subagent). Wrote `source-notes.md`, ran a quick booster count (low), and proposed a plan in `next-session.md`, which is waiting on the user's approval. No template files changed.

Later in the session: the user chose one item with a plan over several work items plus a reconcile item. Created `plans/01-audit-and-trim`: wave 1 = hitl audit runs + 4 parallel report-only passes + reconcile; wave 2 = hitl approval + a structural-replan reconcile that adds the fix waves. `plan.sh check` silent. Dispatched 02–05 as parallel subagents. All four returned DONE, were spot-checked on disk and marked done. Notable: the 774-row context ledger behind TADR-0016 is gone (only 2 rows left), a hidden 4h session kill, and rollover wrapper/hook text that has drifted from the skill. The user's audits arrived (saved to the root `audit/` folder; copied into `audit/` here). 01 marked done by the human. 06-reconcile-w1 done: a helper drafted the merge, the orchestrator spot-checked it on disk and wrote `findings.md` (124 rows, 11 groups, 8 questions). Now at 07 (user approval).
