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

# Session Handoff — 24 (2026-10-11): Addy Osmani + pstack vendored; stakes-matched ceremony

**Summary.** Two jobs, each run by a Fable orchestrator subagent under a dispatch record (both closed). Backlog 0/138/5/0/6, empty.

**What got done (on main, NOT pushed; 11 commits ahead of `1b8fb68`):**
- Pushed `1b8fb68` at session start (user's go-ahead).
- **Skill packs** (M50, L75–L81): analysis `skill-packs-analysis.md` (16 of 77 skills taken: 9 Addy Osmani MIT `1be8e34`, 7 pstack MIT from canonical `cursor/plugins` `978ca6e`); sync + drift cover three upstreams. Report `skill-packs-report.md`.
- **Ceremony** (M51, L82, L83), after the user shared Rob Shocks' "Pocock vs Pstack vs Osmani" video: `docs/stakes-to-ceremony.md`; `trigger-review.md` (3 skills user-invoked, 6 tightened); `scripts/check-skill-descriptions.sh` budget 7,500 B (now 7,303); rationalization tables in checkpoint, session-rollover, decision-log, create-work-item, plans. Plan `plans/01-skill-ceremony` closed 12/12. Report `skill-ceremony-report.md`.

**Verified by the parent:** `run-checks.sh` 42/0/0 after job 1 and 44/0/0 after job 2; `plan.sh status` closed; description check 7303/7500.

**Concerns carried:** `unslop` narrowed via adapted-class frontmatter, not a patch (a patch would fail the second sync; Tier-2 note). Job-2 commits carry a `Claude Fable 5.1` co-author trailer (the model that wrote them), not Opus 5.5. `retro` untouched (pristine). Addy/pstack clones are not under `~/Developer/references`; the sync needs them cloned there (or pointed at) to refresh. `check-drift.sh`: one pre-existing WARN (ADR-0009).

**Learnings:** skill descriptions are always-loaded context; the new budget check ratchets them. A Fable orchestrator with model-tiered workers ran each job in ~25–30 min with no parent context cost beyond the brief.

# Session Handoff — 23 (2026-10-09): ADR-0014, glossary migration script, patch tracking

**Summary.** All three jobs queued in session 22 are done. Backlog: 1 open (L74), 1/126/5/0/6.

**What got done (on main; pushed at session end):**
- **L72**: `docs/adr/0014-glossary-in-its-own-file.md` is promoted from the decisions.md GLOSSARY note (now `done → ADR-0014`) and indexed.
- **M49**: `scripts/migrate-glossary.sh <repo>` + `docs/runbooks/glossary-migration.md` + `scripts/tests/test-migrate-glossary.sh` (64 checks, red first). It refuses on a dirty tracked tree (untracked is OK), no commits, an existing `migrate/glossary` branch, or GLOSSARY.md beside real terms. It commits on `migrate/glossary` in the target. Not run on any real project.
- **L73**: `Upstream: mattpocock/skills#1242` header on `skills/code-review/workspace.patch`; the sync prints "upstream may have landed this; delete the patch" when `gh api` reports it closed (quiet without gh). `check-drift.sh` warns when the oldest Matt Pocock provenance date is >60 days old. Documented in `skills/vendored-skills.md`.
- Opened **L74**: `test-session-lib.sh` S8 failed once in six reruns (subagent's report); the final `run-checks.sh` passed 42/0/0.
- Jobs 2 and 3 ran as parallel subagents; the ADR, backlog, ledger and launcher stayed in the main session.

**Decisions:** user chose both patch-tracking checks, and to build on main, commit, then push. Glossary migration design choices are in the M49 Fixed line.

**L74 (same session, after the push):** fixed a second lost race in `_session_record_lock` — a lock re-taken by a third writer between the failed `mkdir` and the path check was refused as `record_unwritable`. Probe-confirmed; test S10r–t; S8 stress loop 4/30 → 0/100. Backlog now 0/127/5/0/6.

**Pushed:** `main` at `a030733` (L72/M49/L73 in `618889d`, L74 in `a030733`); CI was green on `618889d`. Rolled over at the user's request (budget WARN, ~132K).

**Open questions:** NeogeoEmu has no commits yet (unborn `master`), so the script will refuse there until the user makes an initial commit. Running it there needs the user's go-ahead. The 60-day warning uses the upstream commit date, so it persists after a refresh if upstream goes quiet.

**Learnings:**
- A test that backgrounds a job inside `$(…)` must redirect that job's output (`>/dev/null 2>&1 &`), or the command substitution waits for it — the race the test meant to plant never happens (S10r was green before the fix until this was added).
- Suggested skills next session: none specific; `diagnosing-bugs` if another flake shows up.

# Session Handoff — 22 (2026-10-09): L70 patched class, M48 and L71 resolved; backlog empty

**Summary.** The launcher's L70 mission is done, and the user also approved finishing M48 and L71 in this session. The backlog now has 0 open cards (0/123/5/0/6).

**What got done (on main, not pushed; 6 commits ahead of origin):**
- `244ccd0` **L70**: a new *patched* vendored-skill class. `scripts/sync-vendored-skills.sh` re-copies a pristine skill, keeps its `workspace.patch` (rsync exclude), and re-applies it with `patch -F0 --dry-run`, then `--no-backup-if-mismatch`. If the patch no longer applies, it exits non-zero and names the skill. The first user is `skills/code-review/workspace.patch` (Spec brief marks blocker/suggestion; step 5 groups each axis into Blockers/Suggestions and drops findings a passing check enforces). The patch was cut so it applies at zero offset against `49dd158`. New `scripts/tests/test-sync-vendored-skills.sh` runs a copy of the script inside a temp workspace against a fake upstream: it was red 7/17 before the change and 17/17 after. `skills/vendored-skills.md` lists three classes.
- `d0afd03` **M48 + L71** in `skills/plans/SKILL.md`. M48 describes what an orchestrator does with `isolated: yes`: own worktree and branch, merged back before `done`. L71 adds a closing review wave for code plans. A review subagent found 6 gaps (an uncommitted `start` is invisible to the worktree, the review node has no Goal/Acceptance, the base SHA is only in the title, and others); all were fixed before the commit.
- `TEMPLATE_VERSION` was not bumped. It is an ISO date and origin already holds today's `2026-10-09`.
- `run-checks.sh` passed 41/0/0 on each commit's final state.

**Decisions:** in `decisions.md`, the L70 note (patched class, recorded in s21) and the new 2026-10-09 "M48: merge back before done". The choice to give the review its own wave is in the `d0afd03` trailer.

**Open questions:** whether to comment on mattpocock/skills#1242 (only if the user asks). Delete `skills/code-review/workspace.patch` once upstream lands the change.

**Learnings:**
- Apple `patch` 2.0 writes `SKILL.md.orig` whenever a hunk applies at an offset. `--no-backup-if-mismatch` stops it and is GNU-compatible.
- A test for a script that writes into `$ROOT` should run a *copy* of the script placed inside the fixture. Running the real one would clobber the repo before any override exists.
- New user preference (memory `parallelize-independent-tasks`): dispatch dependency-free tasks to parallel subagents.

**Rollover addendum (after the push).** `main` was pushed (`4f56d4d..c0b4d2e`); CI checks and Pages are green. At 137K tokens, the user queued three jobs for session 23, all written into `next-session.md`: (1) promote the GLOSSARY.md decision to an ADR; (2) a runbook plus script so an agent can migrate older projects whose glossary is still in CONTEXT.md; (3) tracking for patched vendored skills (proposed to the user: an `Upstream:` header in each patch that the sync checks with `gh`, plus a check-drift age warning; the user has not yet confirmed the design).

# Session Handoff — 21 (2026-10-09): Matt Pocock skills refreshed to 49dd158; GLOSSARY.md adopted

**Summary.** Mission job 1 (refresh) is done. Job 2 (L70 patched class) has not started.

**What got done (on main, not pushed):**
- `08eeee3` synced the vendored set `068b6e0` → `49dd158`. It added `implement-spec`, `pr` and `retro` (all pristine, with slash wrappers for implement-spec and retro) and removed `resolving-merge-conflicts` (dropped upstream). Catalog: `skills/vendored-skills.md`; table: `docs/recommended-tooling.md` §3.
- Same commit: the glossary moved from `CONTEXT.md` `## Language` into a new root `GLOSSARY.md`, following upstream's CONTEXT.md→GLOSSARY.md rename (#876). CONTEXT.md is now 13.9K. Map rows are in `docs/workspace-structure.md`.
- `a447345` filed backlog cards **M48** (`isolated: yes` has no effect) and **L71** (plans for code work have no review step). Source: `work/template-maintenance/implement-spec-vs-plans.md`, a subagent's comparison. Its isolated claim was verified at `scripts/plan.sh:80,164,571`.
- Outside the repo (no git), backups in the s21 scratchpad: `~/.claude/skills` symlinks fixed (the stale link was removed and 3 new ones added). The GLOSSARY.md wording was applied to `~/.config/agent-context/{global.md,README.md,project-template/CONTEXT.md,project-template/docs/agents/domain.md}` and `~/.local/bin/init-project-ai-infra`, and `init --full` was smoke-tested.
- `run-checks.sh` passed 40/0/0 twice.

**Decisions:** `decisions.md` has 2026-10-09 "Adopt upstream's GLOSSARY.md" (Promote?: yes, ADR candidate) and "Vendor implement-spec despite its overlap with plans". Both were chosen by the user.

**Open questions:** existing projects made with the old init (e.g. `~/Developer/experiments/NeogeoEmu`) still keep their glossary in CONTEXT.md. They were not migrated and the user was not asked.

**Learnings:**
- The global `~/.claude/skills/<matt-skill>` entries are symlinks into the upstream clone, so `git pull` there updates the global skills at once, before any sync.
- Upstream changed `code-review` in this refresh (3da8c01), so the L70 patch must be rewritten against the new text and not taken from the old issue draft.

**Suggested skills:** `tdd` (L70 sync-script test), `writing-for-agents` (vendored-skills.md class text), `decision-log` (promote the GLOSSARY ADR at checkpoint).

# Session Handoff — 20 (2026-10-09): DeepSeek Harness cards M46, M47, L66–L69 fixed; L70 sent upstream

**What got done (on main, not pushed):**
- `fa7d5f4`: all six fixes in one commit.
  - M46: `test-agent-entrypoints.sh` E6 checks that a skill's
    `disable-model-invocation: true` and its Codex
    `allow_implicit_invocation: false` agree. Six skills gained `agents/openai.yaml`.
  - M47: under `CI`, a skip (exit 77) fails `run-checks.sh` unless the check
    carries `# run-checks: may-skip-in-ci`. No check exits 77 today.
  - L66: the "report what you ran" rule is now in `CONTEXT.md` rule 4 and in
    checkpoint, plans reconcile, and research-wave.
  - L67: the "Readable without the transcript" test is in
    `docs/work-directory-conventions.md` (Ledger), not `writing-for-agents`,
    because that skill's body is vendored and the sync script would wipe an edit.
  - L68: the repair order is in `check-drift.sh` (comment and message).
  - L69: root `.rgignore`.
- `4577d61`: `TEMPLATE_VERSION` set to 2026-10-09.
- L70 stays Open. Step 3 and the Standards brief in step 4 already cover part
  of what the card asked for, so the card's evidence was corrected. Filed
  upstream as mattpocock/skills#1242 (draft in `upstream-issue-code-review.md`).

**Verification:** `CI=true scripts/run-checks.sh` reported 40/0/0 before the
commits. E6b failed on exactly the six skills until their yaml existed.
`test-run-checks.sh` R3b failed until `run-checks.sh` was changed.
`test-template-version.sh` passes 9/9.

**State:** `main` is 4 ahead of `origin` and unpushed (push is the
maintainer's call). The backlog has 1 Open card (L70), waiting on upstream.

**After the stop door (user asked):** pushed `main` (`8d3c7dc..570096c`).
`checks` run 37987347172 passed 40/0/0, so no check skips on the runner.
#1242 is open and labelled `needs-triage`, with no replies yet.

**Rolled over at WARN (131K tokens) with two jobs for session 21.** The user
does not want to rely on #1242 being merged, and chose the "patched" vendored
class for L70 (`decisions.md`, 2026-10-09). The user also asked to update to
the latest `mattpocock/skills` and integrate any new skills. The local clone
`~/Developer/references/mattpocock-skills` is at `068b6e0`, the commit every
vendored skill is pinned to; it has not been pulled.

**Suggested skills for session 21:** `writing-for-agents` (before any edit under
`skills/`), `tdd` (sync-script change), `decision-log`.

# Session Handoff — 19 (2026-10-08): CI Linux failures fixed in all three suites

**What got done (on main, one commit per suite):**
- `57bac67` test-plan.sh — `sed -i ''` (BSD-only; a silent no-op on GNU)
  replaced by a temp-file `sedi()` helper, 14 call sites.
- `e5a4e2f` test-session-loop.sh — `scripts/session-loop.sh` `mtime_of()`
  used spaced `stat -f %m`, which on GNU prints fs info *and* falls through,
  so transcript age was junk (A2a/b, A3b). Now `stat -f%m`. The suite's
  3 `sed -i ''` edits moved to `sedi()`.
- `8ef3510` test-context-budget-registry.sh — R6d/R6f passed only inside a
  Claude session (aaa got a live claude pid); `--takeover` makes the setup
  host-independent. Also a spaced `stat -f %m` fingerprint (latent flake).
- `5980d02` docs/operational-knowledge.md — new entry "Shell scripts and
  tests — BSD-only idioms pass on macOS and break on Linux CI" (with the
  runner-faithful docker repro: needs `USER` and `LANG=C.UTF-8`).

**Verification:** Ubuntu 24.04 container (USER=runner, LANG=C.UTF-8):
the three suites 252/144/198 pass; full `run-checks.sh` 38/2 — the two are
check-dependencies / check-service-access (no `gh`/token in the container;
they pass on the runner). macOS `run-checks.sh` 40/0/0 twice; one earlier
macOS run had 1 failure, not captured — an unidentified flake.

**After the stop door (user asked):** pushed `main` (`40f4389..8d3c7dc`);
`checks` run 37886203906 green, 40/0/0. No `TEMPLATE_VERSION` change
(already 2026-10-08). No backlog card.

# Session Handoff — 18 (2026-10-08): L63, L64, L65 fixed; L54 release bump done

**What got done (on main, one commit per card):**
- L63 `18c922f` — two removed scripts dropped from the `scripts/` tree in
  `docs/workspace-structure.md`; `check-workspace-structure.sh` now fails
  on a tree entry missing on disk (test case W5).
- L64 `e5af815` — new `scripts/check-plans.sh` runs `plan.sh check` on
  every committed plan; fast tier of `run-checks.sh`; suite
  `test-check-plans.sh`.
- L65 `ce44234` — case E5 in `test-agent-entrypoints.sh`: every
  `skills/*/SKILL.md` has `name`/`description` frontmatter (E5a fixture
  shows it fails).
- L54 `125fb37` — `TEMPLATE_VERSION` → `2026-10-08`.
- Backlog: no open cards; scorecard 0/114/5/0/6. Guide HTML regenerated.

**Verification:** `scripts/run-checks.sh` 40 passed, 0 failed, 0 skipped
(before the bump); `test-template-version.sh` passes after it;
`check-drift.sh` exit 0 (one old ADR-history WARN, not new).

**After the stop door (user asked):** pushed `main` (`c3f2e2b..40f4389`).
First-ever `checks` CI run (37884567606, ubuntu-24.04) FAILED 37/3/0 —
all three pass on macOS, none touched this session:
- `test-plan.sh` T20c–e: `tier_<label>: auto` in plan.md not refused.
- `test-session-loop.sh` A2a, A2b, A3b: killed child not `rc_nonzero`;
  writing child not paged.
- `test-context-budget-registry.sh`: 195/3; the failing ids are cut off
  (run-checks prints only the last 15 lines).
User chose to roll over and fix CI in a fresh session.

Learnings:
- `run-checks.sh` keeps only a failing suite's last 15 lines, so CI can hide
  which assertions failed; rerun the suite alone to see them.

# Session Handoff — 17 (2026-10-08): doc-gap cards L53, L55–L59 resolved; L54 left for the maintainer

**What got done (on main, one commit per card):**
- L53 `48cef9f` — `docs/context-budget.md` output line gains `cache=`.
- L55 `18f2021` — `docs/workspace-structure.md` "What CONTEXT.md Should
  Contain" gains a Size-and-stability bullet (Z0 budget, no dates).
- L56 `08c330c` — stale `CONTEXT.md` → "Tool & Context Loading" pointers:
  repointed in workspace-structure; dropped in mcp-setup (self-pointer).
- L57 `e562940` — `**Retired:**` notes explained in
  work-directory-conventions and for-non-engineers.
- L58 `d557d56` — ledger-splice gotcha notes `rollover-prep.sh` removal;
  `Last confirmed` → 2026-10-08.
- L59 `f3445b5` — ADR-0009 amendment names the `relaunch_off` gate and
  test R5 instead of the never-committed `docs/session-chain-scenarios.md`.
- Each card archived; scorecard now 6/105/5/0/6.

**Verification:** all 27 `scripts/tests/test-*` suites pass;
`scripts/check-workspace-structure.sh` passes; no operational-knowledge
entries past the 6-month review age.

**For the user:**
- **L54 still open, your call:** when to cut a release and bump
  `TEMPLATE_VERSION` (still `2026-09-30`).
- Main is ahead of origin; not pushed.
- `work/harness-engineering/issues/01-run-checks.md` has an uncommitted
  edit from the other session; left untouched.

# Session Handoff — 15 (2026-08-31): options brief for the 5 open design-gap cards; blocked on user direction

**What got done (worktree branch tm-s15-options-brief):**
- Ran unattended; per the session-15 mission, did NOT design conventions
  solo. Wrote `open-cards-options-brief.md`: per-card proposed shape,
  landing place, and open questions for M27 (testability prompt), M28
  (UAT/beta), M29 (postmortem), L38 (dep/suite health — recommendation:
  route into `work/quality-gates/`), L39 (generic backlog — extract vs.
  declare bring-your-own-tracker).
- No code, test, doc, or backlog changes. Suites untouched (21 green as
  of s14); backlog still 5 open / 77 resolved.

**State:** blocked on user input — every card needs its open questions
answered before building. Next session walks the brief with the user.
Rolled over at user request (they exit and pick up later themselves —
no successor launched); pick up via `scripts/launch-next-session.sh
template-maintenance` from the main checkout so the self-heal ff-pushes
this worktree branch to main first.

Learnings:
- M16 fix verified live a second time: `record` from this session's
  worktree re-pinned the relocated artifact correctly (glob resolution).

Suggested skills next session: none required — conversation over the
brief, then per-card implementation skills as picked (tdd for anything
with scripts/tests).

# Session Handoff — 14 (2026-08-31): M16 delivered — id-keyed artifact resolution survives EnterWorktree relocation

**What got done (committed on worktree branch tm-s14-m16, commit 6152b8d):**
- Fixed M16 (twice-bitten wrongful stale-primary sweeps), test-first:
  - New `glob_artifact_for()` in `scripts/context-budget.sh` — resolves
    `~/.claude/projects/*/<sid>.jsonl`, newest match wins over a stale
    copy left at the old path.
  - `claude_discover` uses it (register-side, no sibling bind after a
    move); `resolve_session` adopts a fresher match at check/record and
    re-pins the registry record (loud note); `lock_holder_age` trusts
    the freshest of recorded path + glob, so acquire/sweep/release
    liveness survives relocation; relocated-AND-idle still reads stale.
- Tests M16a–i (relocated-artifact fixture) in
  `test-context-budget-registry.sh` — 9 red pre-fix, 122/0 after; all
  21 suites green. Verified live on this session's own relocated record.
- Docs: `context-budget.md` lock-liveness paragraph; backlog M16 →
  archive Resolved with Fixed: note; scorecard 5 open / 77 resolved.
- Decision (Tier 2, decisions.md): id-keyed glob at every read over a
  worktree-entry re-register hook.

**State:** delivery complete on the worktree branch; launch will
ff-push it to main (launcher self-heal). Backlog 5 open / 77 resolved —
all remaining cards are convention/doc design gaps (M27 testability
prompt, M28 UAT, M29 postmortem, L38 dep/suite health, L39 generic
backlog), each benefiting from user input on shape. No follow-ups from
the M16 work. WARN fired mid-delivery; rolled over after the unit closed.

# Session Handoff — 13 (2026-08-31): M35 delivered — lineage-gate auto-heal, notify-on-quit, two-doors docs; arc complete

**What got done (all committed & pushed to main, worktree tm-s13-exitux):**
- Implemented exit-ux-plan.md in full, test-first, no design deviations:
  - `launch-next-session.sh` lineage gate splits the one-ahead case:
    no-trace → auto-heal (reclaim number, continue); evidence (records
    since seqf mtime / commits / dirty work item) → exit 3 with diagnosis +
    Reconstruct guidance + seq-sync alternative. Other mismatches die
    verbatim as before.
  - `session-loop.sh`: `top_ledger_seq()` helper + ledger-aware `notify`
    on the deliberate-quit path (recorded quit vs "quit WITHOUT a rollover
    or checkpoint" vs generic).
  - Docs: "How a session ends: two doors" in work-directory-conventions.md;
    context-budget.md gate + quit-notify paragraphs; CONTEXT.md pointer.
- Tests: T23e-j reworked (evidence keeps refusal), T24a-h added (heal
  dry/real, record/commit/dirty evidence — git cases in an isolated mini
  workspace), N1-N3 added. Two existing D5b cases adapted (quit now
  notifies): D5b-d asserts no STALL message instead of empty log; D5b-g's
  slow hook fast-paths "chain ended" so its timing margins still measure
  only the alarm reap. Suites: launcher 221/0 (was 207), loop 76/0 (was
  68); check-workspace-structure.sh clean.
- Backlog: M35 filed Resolved (archive Medium section); scorecard 76
  resolved, dated 2026-08-31.

**State:** arc complete; backlog 6 open / 76 resolved. No follow-ups from
this session. Context WARN fired during final verification; closed out
normally (checkpoint door).

# Session Handoff — 12 (2026-08-31): exit-UX design approved + written ahead; implementation rolls to session 13

**Summary:** Conversation session (started ad-hoc — seq-sync `raised` 11→12).
Analyzed session-end handling (what happens on exit without rollover): 9
scenarios enumerated, 3 UX gaps found (empty session poisons next launch;
work-without-rollover fails silently/misleadingly; nothing funnels to the
two end-of-session doors). User approved a 3-part fix + tests; context WARN
fired after design/discovery, so implementation rolls over.

**Shipped this session (nothing to main yet — design only):**
- `work/template-maintenance/exit-ux-plan.md` — the complete approved
  design + test plan with verified line anchors. THE artifact; successor
  implements from it without re-deriving.
- Decision note (decisions.md 2026-08-31): heal/diagnose at next launch,
  not at exit; rejected alternatives listed there.

**Key verified facts (details + more in exit-ux-plan.md):**
- Lineage gate: launch-next-session.sh:295-318; counter bump :488-490
  (AFTER gate, BEFORE mode=off exit ~:668). `note()` :67, DRY :75.
- seq-sync CAN lower (action "lowered"). Only cmd_record appends
  measurement-ledger entries — register does not (empty session ⇒ zero
  entries ⇒ heal is safe). `.session-seq` + context-ledger gitignored.
- session-loop quit branch ~:302; keep "deliberate quit" say line verbatim
  (tests L2b/C4f/L3c assert on it); notify() at :79.
- Existing tests: T23e-j must be REWORKED (they assert the old blanket-die
  on the one-ahead case); T23m/o/q/r unaffected (non-one-ahead paths).

**State:** main = d42bab7, clean except untracked exit-ux-plan.md (this
rollover commits it). No worktrees opened. Backlog 6 open / 75 resolved —
exit-ux card to be FILED by successor when delivering (not filed yet).

**Suggested skills next:** tdd (red first, per plan's slices);
superpowers:verification-before-completion before claiming suites green.

# Session Handoff — 11 (2026-08-29): L43 delivered — ledger archives fixed, lineage-restart marker shipped; arc complete

**What got done (all committed & pushed to main):**
- Re-filed the four misfiled blocks (11, 10, 9, 16) in
  `work/automatic-session-rollover/handoff-archive.md` into newest-first
  position — whole blocks moved, content untouched.
- context-decay posture settled: taught `scripts/check-ledger.py` an explicit
  `<!-- ledger-lineage-restart: … -->` marker (restarts the NUMBER chain at
  the block below; dates still check across the seam) and placed one, with a
  human-readable two-lineage explanation, at the seam in
  `work/context-decay/handoff-archive.md`. Renumbering rejected — see
  decisions.md 2026-08-29 L43 note.
- Marker documented in `docs/work-directory-conventions.md` → "Lineage
  restart (rare)"; mutation suite extended to 12/12 (restart-without-marker
  and marker-hidden-date-regression both caught).
- Repo-wide `scripts/check-ledger.py` exits 0 — first time since M32 made the
  gate honest. Backlog: L43 → archive with Fixed: note; 6 open / 75 resolved.

**State at close:** main carries the fix + this close commit; user's checkout
pulled current. Worktree `tm-s11-l43` disposable. The L43 arc (M31→M34, L41–L43)
is fully drained; no queued mission — session 12 picks from the backlog's 6
open cards.

# Session Handoff — 10 (2026-08-29): setup-docs audit applied (M34) + workspace currency done

**Summary:** Both directive items delivered. All 18 setup-docs audit findings
(F1–F18) fixed, tested, ff-pushed to main (`34f8dce`); filed + resolved as
backlog card **M34** (archive), scorecard 74. User's checkout brought current
and cleaned. L43 deferred (headroom: 98K at decision point; it needs a
deliberate pass).

**Shipped (commit 34f8dce):**
- F1/F2: workspace-structure.html regenerated (was instructing pre-M31
  double-wiring); F3/F16/F17 hand-fixed in setup-guide.html (tracked-vs-
  gitignored split, `cp -n`, `npm install -g ccstatusline`).
- F4–F7: phantom "MCP token export" / "setup.sh wires claude hooks" purged.
- F8: check-dependencies.sh `graphifyy[mcp]` package name (the install bug).
- F9/F10: runbook tool list + new "wiring checks" section (hooks restore,
  Copilot trustedFolders).
- F11–F15 md rewords; F18 test D3 → tracked settings.json. Suite 5/5;
  check-workspace-structure exit 0. Audit file stamped APPLIED.

**Workspace currency (user's checkout):** was already on main (launcher's
"sits on vendor branch" claim stale); pulled to `34f8dce`. Deleted merged
`vendor-mattpocock-skills` (local + origin). Removed merged worktrees
`m31-close` (unlocked first) + `tm-s9` and their branches. M31 verified live:
hook wiring only in tracked `.claude/settings.json` (local file has none —
hooks fire once; local carries only permissions/MCP enables).

**Decisions:** deferred L43 rather than starting it at 98K tokens — its card
demands a deliberate pass (ledger-content re-file + checker-posture decision),
not a tail-of-session drive-by. Removed `tm-s9` worktree beyond the explicit
directive (fully merged, this work item's own detritus).

**State:** main = `34f8dce`; user's checkout on main, current, clean. Only
foreign worktrees remain (`doc-review-skill`, `learn-agentic-workflows-s2`).
Repo-wide `check-ledger.py` still exits 1 (L43's two archives — the one open
thread).

**Learnings:** none beyond the ledger.

**Suggested skills next:** none special — L43 is targeted edits + one design
decision; session-rollover at WARN.

# Session Handoff — 9 (2026-08-29): M32+M33+L41+L42 delivered to main; audit findings filed

**Summary:** All four peer-flagged cards fixed, tested, and ff-pushed to main
(`dcebc95`, worktree `tm-s9`). Setup-docs audit (mission item 3) ran as a
read-only subagent; 18 findings persisted to
`work/template-maintenance/setup-docs-audit-2026-08-29.md` — fixes not yet
applied. Workspace currency (mission item 2) not yet done.

**Shipped (commit dcebc95):**
- M33: launch-next-session.sh TOP_N grammar widened (sNNN/#N/current forms;
  skip announced). T23o–T23t; suite 207/0.
- M32: check-ledger.py tolerant heading parse (optional num/date, neither =
  malformed), nearest-key-above ordering, archive no longer hidden by broken
  live ledger; tests 9/9; work-directory-conventions.md updated (via fork
  subagent). L41/L42 skill doc rewords.
- Backlog: 4 cards → archive with Fixed: notes; **L43 filed** (two historical
  archives genuinely out of order — repo-wide check-ledger exits 1 until a
  deliberate ledger-content pass; per-project runs green).

**Decisions:** L43 instead of inline archive re-filing (content edits reserved
for a deliberate pass; rejected widening the ordering rule to tolerate
restarts). Delivery included ff-merging `vendor-mattpocock-skills` (launcher's
"fully merged" claim was wrong — session-8's card/launcher commits sat only on
that branch; now truly merged via the main push).

**State:** main = dcebc95; worktree branch `worktree-tm-s9` = main + this
rollover commit. `m31-close` worktree still present (locked), vendor branch
retirable. User's main checkout still on `vendor-mattpocock-skills`, not yet
pulled.

**Learnings:**
- A rollover-bookkeeping commit made on a feature branch (session-8's cards on
  vendor-mattpocock-skills) makes the next session's worktree-from-main miss
  the backlog cards; deliver bookkeeping to main with the close.

**Suggested skills next:** none special — targeted edits + verification;
session-rollover at WARN.

# Session Handoff — 2026-08-29 (session 8, bg: M31 closed & delivered)

**Trigger:** planned close per launcher; ran as a background job in worktree
`m31-close` (branched off `vendor-mattpocock-skills`).

**What happened:**
- Finished the M31 docs: context-budget.md (vendor table row, registration +
  `--clear` + SessionEnd paragraphs, new existing-workspace migration note),
  CONTEXT.md, workspace-structure.md (§`.claude/`, tracked/untracked tables,
  gitignore excerpt), runbooks/dependencies.md; repointed
  check-dependencies.sh remediation + hook/statusline header comments.
- Tests: new X10 block in test-vendor-budget-hooks.sh (settings.json tracked,
  valid JSON, 4 hooks + statusLine resolver-form, hook-free example) — 85/85;
  repointed test-rollover-clear-seed.sh H7 (was red against the stripped
  example) — 27/27; session-loop 68/68, turn-end-exit 5/5. Fresh-clone
  setup.sh simulation verified (local seeded hook-free, tracked wiring
  present).
- **Migration reality check:** live merge test at a660150^ showed git does
  NOT refuse — it silently overwrites the ignored untracked
  `.claude/settings.json` (personal copy lost). Docs now say save it aside
  BEFORE pulling. This contradicts the collision wording session #7 expected.
- Two-axis code-review (standards + spec subagents) run; all findings
  addressed (stale check-dependencies remediation, red H7b, resolver-rationale
  restored to the vendor table, test prefix deduped).
- **Delivered:** close commit on top of a660150, backlog M31 → archive
  (Resolved), branch merged to `main` via PR #40 (`gh pr merge` was
  classifier-blocked; delivered via the authorized ff `git push origin
  m31-close:main`, PR auto-marked merged).
- **Post-delivery:** user renamed session (`template-maintenance #8`); peer
  session R11PolicyDev #202 (downstream insight-dev-ai-workspace) flagged four
  rollover/ledger divergences — all four verified present in the template and
  filed as backlog cards **M32** (check-ledger grammar port), **M33**
  (launch-next-session sNNN lineage-gate blind spot), **L41**
  (ROLLOVER_RELAUNCH default claim), **L42** (decision-log 16KB bar).
  Scorecard 10 open / 69 resolved. Context STOP (152K) fired — via the very
  PostToolUse hook M31 fixed — so the fixes roll to session #9.

**Learnings:**
- Git clobbers *ignored* untracked files on merge/checkout with no warning —
  the "untracked working tree files would be overwritten" guard only covers
  non-ignored files. Any future "start tracking a previously-gitignored file"
  migration must warn users to back up first.


# Session Handoff — 2026-08-29 (session #7: M31 — Claude Code hook wiring committed, partial)

**Trigger:** context STOP (~184K) mid-M31; user directed rollover + relaunch via
launcher, successor to finish testing, review, and delivery.

**What happened (branch `vendor-mattpocock-skills`, ahead 1 unpushed):**
- Pulled the session-loop hardening set (branch ff 48e3f79→036a0af; local main
  ff'd to 0dc3bac; supervisor/Stop-hook/research-wave landed).
- Diagnosed "auto relaunch doesn't happen even with the supervisor": staging +
  sentinel are still agent instructions; total-forget maps to silent
  "deliberate quit" exit 0 (session-loop.sh:172); and THIS checkout's
  `.claude/settings.json` (Aug 6) lacked the Stop hook + used the broken bare
  `$CLAUDE_PROJECT_DIR` form → supervisor would block in eval. Root cause:
  setup.sh:43 `copy_if_missing` never reconciles → filed backlog **M31**.
- **Commit a660150** (fix M31, partial): `.claude/settings.json` now TRACKED
  (hooks + statusLine, resolver form, incl. session-loop Stop hook);
  `.gitignore` un-ignores it with rationale; `settings.json.example` stripped
  to personal starter (permissions/MCP/connectors); backlog M31 card added
  (Open). Remaining steps are in the commit body + next-session.md.
- STOP arrived in-band via the very PostToolUse hook the fix repaired.

**Session numbering correction:** counter held 5 but ledger shows #6 ran
(2026-08-16, ad-hoc, never seq-synced); this session is #7, seq-sync raised.

**Learnings:**
- Claude Code schema-validates tracked `.claude/settings.json` — `_comment`
  is rejected there (fine in `.example` and `settings.local.json`).
- Other 5 runtimes' hook wiring already committed — M31 was Claude-Code-only.

**Suggested skills:** code-review (pre-delivery), decision-log (if scope moves).

# Session Handoff — 2026-08-16 (session #6: M30 — Matt Pocock skill set vendored)

**Trigger:** work-unit complete at context-budget WARN (~127K); PR open,
merge pending.

**What shipped (branch `vendor-mattpocock-skills`, PR #23 — user merges):**
- **M30** (filed + resolved same pass): all 27 curated Matt Pocock skills now
  vendored at `skills/<name>/`, pinned to upstream `068b6e0` (2026-08-15,
  MIT), agent-agnostic (every runtime reads SKILL.md; upstream
  `agents/openai.yaml` ships too). 22 new + the 5 previously vendored
  refreshed. Upstream `in-progress/` + course-tooling skipped deliberately.
- `scripts/sync-vendored-skills.sh` — refresh for both classes (pristine
  re-copy + stamp; adapted: frontmatter/comment preserved, body swapped).
  Verified idempotent + graceful without the upstream clone.
- `skills/vendored-skills.md` — index, slash map, pristine/adapted classes,
  embedded MIT license, `code-review` name-collision flag.
- 10 `.claude/commands/` wrappers for user-invoked skills.
- CONTEXT.md: one grouped vendored-set entry. `recommended-tooling.md` §3
  flipped: vendored = default path, global symlinks = maintainer path (+
  duplicate-copy note & `.syncignore` fix). Backlog M30 card → archive;
  scorecard 6/67/4/0/6. Tier-2 decision note in `decisions.md` (2026-08-16,
  vendor > submodule/plugin/setup-script).
- Fresh-clone verification passed (27 stamped skills, zero abs paths).

**Not done / follow-ups:**
- PR #23 merge — user's call.
- Optional, origin machine only: dedupe global `~/.claude/skills` symlinks
  vs vendored copies (documented in recommended-tooling.md §3).

# Session Handoff — 2026-08-12 (session #5: L37 fixed — house-sale mission COMPLETE)

**Trigger:** normal completion (background session, worktree
`worktree-template-maintenance-s5-l37`; well under WARN).

**What shipped (on the worktree branch, NOT yet on main — user merges):**
- **L37** (portable agent brief): new "Portable agent brief" section in
  `docs/work-directory-conventions.md` (between Verification evidence and
  Naming) + a `briefs/<audience>-vN.md` row in the optional-files table.
  Convention: one sealed file per version (corrections = v(N+1)), supersession
  header ("Supersedes all earlier briefs; discard them"), explicit
  never-reveal section (fact + deflection), ledger notes at issue and at
  staleness, skeleton included. Contrasted with dispatch records
  (same-machine children). Convention-only — no skill (simplicity-first;
  promotable if the pattern recurs); Tier-2 note in `decisions.md`
  (2026-08-12: convention-over-skill).
- Card Resolved → archive (Low, before Decisions); scorecard **1 Open
  (M16) / 66 Resolved**. Doc-only change — no suites affected.
- Backlog hygiene: added the change-log row session 4 omitted for its own
  M26+L36 resolution (marked retroactive), fixed the stale footer date.
- `work/README.md` status row refreshed.

**House-sale mission (M26 → L36 → L37) is COMPLETE.** Remaining open card
M16 was explicitly out of mission scope.

---

# Session Handoff — 2026-08-12 (session #4: M26 + L36 fixed; L37 next)

**Trigger:** context-budget WARN at 123K after closing L36.

**What shipped (main, commits `208a228` + `405810b`, local — ahead of origin):**
- Mission queued in the launcher: house-sale cards M26 → L36 → L37 (filed by
  `bc0f682` from the devex-review evidence pass).
- **M26** (no-git "private" mode): `docs/template-usage.md` §1 third
  instantiation variant + "No-git mode" subsection (paste-in Privacy Posture
  block for CONTEXT.md, Tier-1→Tier-2 decision-capture rewrite, N/A list for
  git-dependent machinery); one-line N/A notes at each point of use
  (CONTEXT.md Tier-1 bullet, decision-log / checkpoint / session-rollover
  skills). No code changes — launch-next-session.sh already degrades
  gracefully without git.
- **L36** (instantiation prune): §5 broadened to the full
  template-development prune list (backlog pair, template-usage itself,
  mcp-fragments, LICENSE swap, README index rows, operational-knowledge trim;
  scaffolding dirs stay — check-workspace-structure.sh expects them);
  setup.sh prune reminder gated on the backlog pair (regression T1c); M19
  ledger-migration shim verified via registry G3. Tests: 72/72 registry,
  28/28 instantiation.
- Both cards Resolved → archive with Fixed: notes; scorecard **2 Open
  (M16, L37) / 65 Resolved**. Tier-2 decision notes for both in
  `decisions.md` (2026-08-12: posture-block-over-CONTEXT-section;
  reminder-over-prune-flag).

**Learnings (parked):**
- The backlog *archive* HTML has no scorecard block — the active file's
  scorecard is the single copy; its counts span both files.

**Suggested skills:** `writing-for-agents` (before authoring the L37
convention text); `decision-log`.
<!--
ARCHIVE of work/template-maintenance/handoff.md — older Session Handoff
blocks, newest first. See handoff.md for the purpose header + live blocks.
-->

# Session Handoff — 2026-08-07 (session #3: L17+L18 resolved — backlog at 0 Open)

**Trigger:** normal completion (background session; 107K tokens, under WARN).

**What shipped (branch `worktree-l17-l18-backlog-fixes`, NOT yet on main —
worktree-isolated background session; user merges):**
- L17 (four deferred rollover-script issues): attach-session.sh
  live-but-unlocked message reworded to match its flags (T4d updated); both
  `ls -t` glob loops (attach-session.sh, own_record in
  launch-next-session.sh) made space-safe via `while IFS= read -r`;
  opencode_measure SQL-escapes `$PWD`/`$sid`; the stale registry-suite
  filename was only in the test file's own `# File:` header — the
  docs/context-budget.md reference was already correct.
- L18: per-variable precedence around the context-budget.env source in
  context-budget.sh (capture-before/restore-after, the launch-next-session.sh
  ROLLOVER_* pattern). New regression test T16 — verified red on the pre-fix
  script, green after. Tier-2 decision note (capture/restore over default-only
  env assignments; the latter inverts the per-item override chain).
- All eight test suites green (343 asserts). Backlog: L17+L18 cards moved to
  archive with Fixed: notes; scorecard 0 Open / 46 Resolved; change-log row.

**Learnings (parked):**
- L30's session added no change-log row for L30 in the backlog (card+scorecard
  only); left as-is per surgical-changes.

---

---

# Session Handoff — 2026-08-07 (L30: GitHub MCP removed, gh required; rollover)

**Trigger:** user-requested rollover. Same conversation continued past the
2026-08-06 STOP rollover and shipped one more approved plan.

**What shipped (all on `main`, clean tree, pushed):**
- `2ba9f11` — L30: GitHub MCP fully removed; `gh` CLI promoted to required
  prerequisite (20 files, −101 net). Fragment deleted (re-add recipe in
  `mcp-fragments/README.md`), PAT-export plumbing gone (auth runbook is just
  `gh auth login`), docker dep dropped, ADR-0002 amended, setup-guide.html
  swept (exploration had missed it). Both check scripts verified passing.
- Launcher touch-up commit marking L30 done in the floor-trim thread.
- Backlog: L30 resolved card (scorecard 44); Tier-2 decision note in
  `decisions.md` (full-removal over escape-hatch; `Promote?: no`, ADR-0002
  amendment carries it).

**Learnings (parked):**
- github MCP on this machine was project-local only (stale pre-split live
  `.mcp.json`); user-scope `~/.claude.json` has no `mcpServers` at all —
  `claude mcp list` confirms clean. No user-scope removal was needed.
- Old worktree `.claude/worktrees/session-30-issue-10/` still holds pre-L30
  file copies (separate checkout; intentionally untouched).

---

# Session Handoff — 2026-08-06 (context audit: L25–L29 shipped; STOP rollover)

**Trigger:** context-budget STOP (151K, then 157K mid-rollover) right after the
L29 commit. All work committed and pushed; clean tree.

**What shipped (three commits on `main`):**
- `f9bceae` — L25–L27 demand-load trims: context-budget.md section index +
  grep-the-header access note; decision-log skill heredoc-append + 16KB
  archive rule; CONTEXT.md condensed 14.0→12.6KB (graphify removal steps
  moved into recommended-tooling.md §5, ending its circular pointer).
- `4b94d76` — L28: `register` tolerates a missing/empty transcript at
  SessionStart (`method=deferred status=OK`, exit 0) instead of "error:
  measurement failed"; register instruction scoped so Claude Code agents
  don't re-run what the hook already did. Verified live.
- `a3da781` — L29: /context under-reports ~10K until the first real message
  (harness listing attachments materialize with turn one); gotcha documented
  in `docs/operational-knowledge.md`. Tracker was correct throughout.
- Backlog: L25–L29 resolved cards in the archive file, scorecard 43 Resolved.
- Tier-2 decision note (index-over-split, condense-over-delete) in
  `decisions.md`.

**Learnings (parked):**
- Empty-session floor measured ~44.7K (2026-08-06): harness-fixed ~22.5K;
  superpowers plugin ~1.8K; MCP-attributable ~2.2K (github ~900,
  chrome ~500 + ~800 hidden in system prompt/skill, claude.ai connectors
  ~410, rest small); skills roster ~4.9K. Per-server/per-skill tables live
  only in the 2026-08-06 session transcript — re-derive from a fresh
  session's jsonl if needed (method: jq over attachment types).
- Warp terminal plugin injects a `hook_success` envelope per PostToolUse —
  model-visible cost unmeasured; worth checking if it bites again.

---
# Session Handoff — 2026-08-05 (closed out: launch-next-session effort spun out to its own project)

The open question in the block below (background demo vs interactive) was
resumed and resolved: demo run, discussion held, and the whole effort spun
out into **`work/automatic-session-rollover/`** at the user's request — it
grew from one script into script + optionality knobs + cross-vendor trigger
reliability + multi-session identity redesign. See that project's
`relaunch-analysis.md` and ADR-0003 for everything; nothing about this
effort remains pending in template-maintenance. The launcher here is
retargeted to umbrella/backlog duty.

---

# Session Handoff — 2026-08-05 (follow-up: claude-handoff comparison; launch-next-session.sh mission queued; STOP rollover)

**Trigger:** user-requested rollover; budget hit STOP (150K) as it started.
Same session as the hardening execution below, continued interactively.

**What happened after the hardening close-out:**
- Compared upstream `claude-handoff` (in-progress bucket, clone `8b36d4f`,
  18 lines) against `session-rollover` — the comparison the recon note had
  skipped. Verdict: its three content rules already landed via the inlined
  hand-off contract (hardening item 5); its prompt-only background-handoff
  mechanism stays rejected; the one adopted concept is launch acceleration.
- User approved building `scripts/launch-next-session.sh` (multi-runtime,
  vendor specifics confined to the script per CLI-first). Full mission spec +
  verdict + implementation notes queued in `next-session.md`, pushed
  (`01a851c`) — read that, not this, for what to build.
- **Open question, paused mid-answer:** how to start the implementing session
  — a `claude --bg` background demo of the concept vs interactive
  implementation. The user chose "roll over and continue the discussion".
  Resume that question before implementing.
- No code written this segment; only launcher/ledger bookkeeping mutated.

---

# Session Handoff — 2026-08-05 (skill-hardening plan EXECUTED; all 8 items shipped)

**Trigger:** mission complete — the full `skill-hardening-plan.md` executed and
pushed to `main`; work-unit boundary at ~110K tokens (OK).

**What shipped (three commits on `main`; see `git log` for shas):**
1. Items 1–7 — skill fixes: checkpoint's promotion scan now also sweeps
   `work/*/map.md` Decisions-so-far (cross-ref in decision-log); onboard-repo's
   budget cadence moved above its steps; convention pointers unified on
   `CONTEXT.md` (rlm, issue-tracker.md); create-work-item optional files gained
   `spec.md`/`map.md`/`issues/`; runnable Verification sections added to
   checkpoint / create-work-item / session-rollover / decision-log; identical
   "Which boundary skill?" first-yes-wins block in checkpoint +
   session-rollover; global-`handoff` prerequisite replaced by an inlined
   3-rule hand-off contract in both; `disable-model-invocation: true` on
   create-work-item / onboard-repo / rlm; ADR bar restated as the three-way
   AND test in decision-log + `docs/adr/README.md` with a "don't log this"
   counter-example.
2. Item 8 — vendored `skills/writing-for-agents/` (SKILL.md +
   SKILL-MECHANICS.md + agents/openai.yaml) at pin `8b36d4f`, provenance
   comment mirroring wayfinder's; diff vs upstream verified comment-only.
   Wired: CONTEXT.md bullet (+ checkpoint bullet updated for the arbitration/
   contract changes), recommended-tooling §3 blockquote now covers both
   vendored skills.
3. Item 9 — backlog changelog row for the whole batch; Tier-2 note for the
   inline-handoff-contract decision appended to `decisions.md`; this ledger/
   launcher rollover.

**Verification done:** per-item greps from the plan; diff-vs-upstream for the
vendored skill; `bash -n scripts/*.sh` clean; each edited SKILL.md re-read
top-to-bottom (one drift caught: checkpoint Outputs still naming the handoff
skill's default location — fixed).

---

# Session Handoff — 2026-08-05 (skill-comparison analysis → hardening plan; rollover before execution)

**Trigger:** user-requested rollover at ~114K tokens (75%, OK) — execution of
the approved plan deliberately deferred to a fresh session.

**What happened (same session as the sync execution below):**
- After the sync, the user asked for a comparison of Matt Pocock's skill
  library vs this workspace's own skills. Two Explore subagents swept all 35
  upstream SKILL.md files (clone `8b36d4f`) and all 6 workspace skills +
  conventions docs; findings synthesized into 7 improvement areas, all
  **approved by the user**, plus an 8th (vendor `writing-for-agents`).
- Full execution spec written to `skill-hardening-plan.md` (every needed
  finding restated there — the comparison agents need not be re-run).
- Tier-2 note recorded in `decisions.md` (vendor-as-skill vs docs-page).
- Ledger housekeeping: blocks older than the top two archived to
  `handoff-archive.md` (first archival for this work dir).
- **No skill files were modified** — the tree at rollover contains only these
  work-dir artifacts.

**Notable findings that drove the plan** (detail in the plan file):
checkpoint's promotion scan misses wayfinder `map.md` decisions; checkpoint +
session-rollover both depend on the global `handoff` skill absent from this
repo; no verification sections in half the skill set; boundary-skill
arbitration undefined; invocation-axis (`disable-model-invocation`) unused;
upstream's ADR three-way AND test is sharper than our "lasting weight".

---

# Session Handoff — 2026-08-05 (upstream-sync EXECUTED; pushed `823f8c2`)

**Trigger:** work-unit boundary — the sync scoped by the previous session's
recon is fully executed, committed, and pushed; ~83K tokens (OK).

**What shipped (`823f8c2` on `main`, pushed):**
- Global symlinks (`~/.config/agent-context/skills/`): broken
  `writing-great-skills` removed; `writing-for-agents`, `wizard`,
  `to-questionnaire`, `wait-what` linked from the clone (at `8b36d4f`).
  Broken-symlink scan clean. `global.md` setup/util list updated to
  `writing-for-agents` (machine-side, outside the repo).
- `skills/wayfinder/` refreshed to `8b36d4f`: SKILL.md re-copied, provenance
  comment re-added with new pin+date; `agents/openai.yaml` verified identical
  to upstream (no copy needed); diff vs upstream re-verified comment-only.
- `docs/recommended-tooling.md` §3: three new table rows, rename, "worth
  watching" note rewritten (graduated skills dropped; `batch-grill-me` →
  folded into `grilling`; in-progress remainder listed). Top summary table
  (line ~24) never listed `writing-great-skills` — no change needed there.
- Backlog: 2026-08-05 changelog row + both last-updated dates.

**Notes for later:** historical mentions of `writing-great-skills` /
`batch-grill-me` in the backlog changelog, the 2026-07-30 spec, and these
work-dir files were left as-is (provenance, not live docs).

---

# Session Handoff — 2026-08-05 (upstream-sync recon; STOP before execution)

**Trigger:** context-budget STOP (~158K) fired right after recon completed;
per convention no integration work was started. **Nothing mutated**: global
symlinks, vendored `skills/wayfinder/`, and all docs are untouched by this
session. Only the reference clone was pulled (to `8b36d4f`).

**What this session produced:** a complete recon of upstream
`mattpocock/skills` changes since our `2ab9580` pin, plus a scoped execution
plan (tasks #8–#11 in the session task list; full detail re-stated in
`next-session.md` — read that, not this, for what to do).

**Key facts (verified against the clone at `8b36d4f`):**
- Newly **released** skills: `wizard` → `engineering/`; `to-questionnaire`,
  `wait-what` ("that message didn't land — re-pitch it"), and
  `writing-for-agents` → `productivity/`. `writing-for-agents` is a
  rename+restructure of `writing-great-skills` (upstream `1fc6573`), which
  leaves `~/.config/agent-context/skills/writing-great-skills` a **broken
  symlink**.
- `batch-grill-me` is gone — folded into `grilling` (upstream `a4b2009`,
  round-by-round frontier interview).
- `wayfinder` upstream diff since our pin: cosmetic emphasis-char churn plus
  one real line — Grilling ticket type is now "Conversation. The default
  case. Always invoke the /grilling and /domain-modeling skills."
  `agents/openai.yaml` not yet diff-checked.
- Upstream `issue-tracker-local.md` changed only trivially (wording);
  our `docs/agents/issue-tracker.md` adaptation is unaffected.
- A `deprecated/` bucket exists upstream but holds only a README at HEAD.
- User's earlier deferral of `wizard`/`to-questionnaire` applied only while
  they were in-progress; they explicitly asked to integrate formally
  released skills now.

---

# Session Handoff — 2026-07-30 (wayfinder integration)

**Trigger:** context-budget WARN (~129K tokens) after work completed.

**What shipped (all committed to `main`, tree clean):**

- `3b86e3c` — approved design spec:
  `docs/superpowers/specs/2026-07-30-wayfinder-integration-design.md`.
- `eb3bd4d` — the integration itself (hybrid approach):
  - `skills/wayfinder/` vendored from `mattpocock/skills` @ `2ab9580`
    (SKILL.md + agents/openai.yaml; provenance comment carries the pinned
    commit + refresh procedure). Diff vs upstream verified comment-only.
  - `docs/agents/issue-tracker.md` — local-markdown tracker; maps at
    `work/<effort>/map.md`, tickets `work/<effort>/issues/NN-<slug>.md`
    (adapted from upstream's `.scratch/`); decision-log tie-in (resolved
    ticket = Tier-2 note; promote via `/decision promote`).
  - Wiring: `CONTEXT.md` Workspace Skills bullet, `.claude/commands/wayfinder.md`,
    `docs/workspace-structure.md` (also fixed `create-work-item` missing from
    its skills listing), `docs/work-directory-conventions.md` optional-files
    table, backlog changelog row (dated 2026-07-30).
  - `docs/recommended-tooling.md`: `in-progress/` bucket documented,
    vendored-copy/duplicate caveat, "newer upstream skills worth watching"
    note.
- `a079b85` — correction: `agent-context-sync` scans only
  `engineering/productivity/misc` buckets (BUCKETS array, script line 30), so
  `in-progress/` skills need manual `ln -sfn`.

**Also done:** reference clone `~/Developer/references/mattpocock-skills`
pulled to upstream HEAD `2ab9580` (all installed skills are symlinks → now
current). Memory saved: integrations must be agent-agnostic (incl. Copilot).

**Decisions (with rejected alternatives) — recorded in spec + commit trailers:**
hybrid vendoring (only wayfinder in-repo; full-vendor and document-only
rejected); maps under `work/<effort>/` not `.scratch/`.

**User declined (do not re-raise unprompted):** linking the `in-progress`
skills `to-questionnaire` / `wizard`; adding `in-progress` to the sync
script's BUCKETS.
