# Machine-switch sync check Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Warn at session start when the checkout is behind/ahead/diverged from `origin`, and remind the user to push at the session-ending doors.

**Architecture:** One standalone script, `scripts/sync-check.sh`, does the fetch + compare and prints one line. `context-budget.sh register` — the call every runtime makes at session start (by hook, or by the agent for `register=agent` runtimes) — runs it and prints the line when it is not ok, following the existing `link-local-work.sh` precedent in `cmd_register`. `checkpoint` and `session-rollover` run it after their final commit.

**Tech Stack:** POSIX-leaning bash (portable BSD/GNU), git, the repo's `scripts/tests/test-*.sh` harness style.

**Spec:** `docs/superpowers/specs/2026-12-13-machine-switch-sync-design.md`

## Global Constraints

- Never push or pull from a session; the script only fetches (updates remote-tracking refs).
- Never block or fail session start: `register`'s exit code must not change because of the sync check; offline / no upstream / no git → `skipped`.
- Portable on macOS (BSD) and Linux (GNU); no `timeout(1)` (absent on stock macOS).
- No change to the `work/<item>/` layout.
- Output lines start with `sync: `.
- Windows is supported as WSL only; the fetch must never open a credential prompt, terminal or GUI (`GIT_TERMINAL_PROMPT=0`, `GCM_INTERACTIVE=never`).

## Review Focus

1. **No network / auth prompt hangs session start** — expect `sync: skipped (fetch failed)` within ~10s, never an interactive credential prompt. Test: origin URL pointing at a nonexistent path → skipped, rc 0 (Task 1, `S5`).
2. **Detached HEAD or branch with no upstream** (worktrees, plan nodes) — expect `sync: skipped (no upstream)`. Test `S6` (Task 1).
3. **Not a git repo** (a downloader unzipped the template) — expect `sync: skipped (not a git repo)`. Test `S7` (Task 1).
4. **Dirty `work/` combined with an otherwise ok tree** — expect the uncommitted-work warning even when in sync. Test `S8` (Task 1).
5. **register with `--quiet` from tests/hooks** — the sync line must not break existing `register` callers' exit codes. Test `R2` (Task 2) asserts register rc is unchanged when behind.

---

### Task 1: `scripts/sync-check.sh`

**Files:**
- Create: `scripts/sync-check.sh` (executable, purpose header in the style of `scripts/link-local-work.sh`)
- Test: `scripts/tests/test-sync-check.sh` (self-contained, `mktemp -d`, `ok`/`bad`/`assert_eq` helpers as in `scripts/tests/test-board.sh`)

**Interfaces:**
- Produces: `sync-check.sh [--quiet] [<dir>]` — `<dir>` defaults to `$PWD`. Prints exactly one `sync: …` line on stdout (with `--quiet`, prints nothing for `ok` and `skipped`), plus a second line `sync: uncommitted changes under work/ — commit before switching machines` when `git status --porcelain -- work/` is non-empty (printed even with `--quiet`). Exit: 0 ok/skipped, 1 behind, 2 ahead, 3 diverged.
- Lines (exact copy):
  - `sync: ok (in step with <upstream>)`
  - `sync: BEHIND <upstream> by N commit(s) — pull before working`
  - `sync: AHEAD of <upstream> by N commit(s) — push before switching machines: git push`
  - `sync: DIVERGED from <upstream> (ahead N, behind M) — reconcile before working`
  - `sync: skipped (<reason>)` with reason one of `not a git repo`, `no upstream`, `fetch failed`

- [ ] **Step 1: Write the failing tests** in `scripts/tests/test-sync-check.sh`. Fixture: `git init --bare origin.git`; clone A and clone B with a seed commit pushed (set `user.name`/`user.email` locally in each clone). Cases:
  - `S1` in step → rc 0, line `sync: ok (in step with origin/main)`; with `--quiet` stdout empty.
  - `S2` B pushes one commit; A runs → rc 1, line `sync: BEHIND origin/main by 1 commit(s) — pull before working`.
  - `S3` A commits locally, no push → rc 2, line starts `sync: AHEAD of origin/main by 1 commit(s)`; `--quiet` still prints it.
  - `S4` both → rc 3, line `sync: DIVERGED from origin/main (ahead 1, behind 1) — reconcile before working`.
  - `S5` `git remote set-url origin "$TMP/missing.git"` → rc 0, `sync: skipped (fetch failed)`.
  - `S6` `git checkout --detach` → rc 0, `sync: skipped (no upstream)`.
  - `S7` plain dir → rc 0, `sync: skipped (not a git repo)`.
  - `S8` in step but an untracked `work/x/note.md` → rc 0, both the ok line and the uncommitted-work line.
  - `S9` (Windows/WSL, no prompt) in step, with `git config credential.helper "!f() { touch $TMP/prompted; exit 1; }; f"` and origin set to a `file://` URL that forces a credential lookup is not reliable — instead assert the fetch runs with `GCM_INTERACTIVE=never` and `GIT_TERMINAL_PROMPT=0` exported: put a fake `git` wrapper first on `PATH` that records `env` for the `fetch` subcommand and execs the real git; assert both variables are present.
  Pin the branch name: `git init -b main` / `git clone` then `git checkout -B main --track origin/main` so the test is independent of the host's `init.defaultBranch`.

- [ ] **Step 2: Run to verify it fails**
  Run: `bash scripts/tests/test-sync-check.sh`
  Expected: FAIL lines for every case (script missing).

- [ ] **Step 3: Implement `scripts/sync-check.sh`.** Upstream via `git rev-parse --abbrev-ref --symbolic-full-name @{u}`. Fetch only that remote with `GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never GIT_SSH_COMMAND="ssh -o BatchMode=yes -o ConnectTimeout=5" git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=5 fetch --quiet <remote>`, stderr discarded. Counts via `git rev-list --left-right --count HEAD...@{u}`.

- [ ] **Step 4: Run to verify it passes**
  Run: `bash scripts/tests/test-sync-check.sh`
  Expected: all `ok:`, no `FAIL`, rc 0.

- [ ] **Step 5: Commit** — `git add scripts/sync-check.sh scripts/tests/test-sync-check.sh`, message `feat(sync-check): warn when checkout is behind/ahead of origin` with a `Decision:` trailer (session-start warning over auto-push sync branch).

### Task 2: Run the check from `context-budget.sh register`

**Files:**
- Modify: `scripts/context-budget.sh` — in `cmd_register`, directly after the `link-local-work.sh` call (~line 1003)
- Test: append `R1`/`R2` to `scripts/tests/test-sync-check.sh`

**Interfaces:**
- Consumes: `sync-check.sh --quiet "$PWD"` from Task 1.
- Produces: `register` stdout gains the non-ok sync line(s); exit code unchanged.

- [ ] **Step 1: Write the failing tests.** Sandbox clone A as in Task 1, plus `scripts/context-budget.sh`, `scripts/lib/session-lib.sh`, `scripts/sync-check.sh` copied in and a `context-budget.env` (copy the two-line env from `scripts/tests/test-context-budget-registry.sh:17`); `export HOME="$TMP/home"`.
  - `R1` A behind → `"$CB" register --runtime gemini` stdout contains `sync: BEHIND origin/main by 1 commit(s)`.
  - `R2` same state → register rc equals the rc of the same register run with `sync-check.sh` removed from the sandbox.
  - `R3` in step → stdout contains no `sync:` line.

- [ ] **Step 2: Run to verify `R1` fails**
  Run: `bash scripts/tests/test-sync-check.sh`
  Expected: `FAIL: R1`.

- [ ] **Step 3: Add the call** — guarded `[ -x "$WORKSPACE_ROOT/scripts/sync-check.sh" ] && "$WORKSPACE_ROOT/scripts/sync-check.sh" --quiet "$WORKSPACE_ROOT" 2>/dev/null`, its rc ignored; one-line comment naming the spec.

- [ ] **Step 4: Run tests** — `bash scripts/tests/test-sync-check.sh` and `bash scripts/tests/test-context-budget-registry.sh` (regression). Expected: both all `ok`.

- [ ] **Step 5: Commit** — `feat(context-budget): surface sync-check at register`.

### Task 3: Leave check in the session-ending skills, agent instruction, docs

**Files:**
- Modify: `skills/checkpoint/SKILL.md` — step 3 "Confirm repo/branch state": add running `scripts/sync-check.sh` after the commit; on AHEAD/DIVERGED, the final message names the push command for the user to run before switching machines (session does not push).
- Modify: `skills/session-rollover/SKILL.md` — "Outputs" closing paragraph: same one-line instruction.
- Modify: `CONTEXT.md` — in "Context Budget" session-start bullet: one sentence that a `sync:` line from `register` is relayed to the user before any work.
- Modify: `docs/work-directory-conventions.md` — new `## Switching machines` section after "How a session ends: two doors" (~6 lines: work/<item>/ is one shared copy; git carries it; sessions never push; what the start warning and leave reminder mean; Windows = WSL: keep the checkout inside the WSL filesystem (`~/…`, not `/mnt/c/…`) or CRLF/mode noise trips the uncommitted-work warning).
- Modify: `docs/template-workspace-backlog.html` — new card per its "Maintaining this backlog" section (grep the last ID; targeted edit only), resolved with a `Fixed:` note if the template rules allow resolving on creation, else open with the delivering commit named.

- [ ] **Step 1:** Consult `skills/writing-for-agents/SKILL.md` before editing the skills; make the edits above.
- [ ] **Step 2: Verify** — `bash scripts/run-checks.sh` (includes skill-description, workspace-structure and drift checks). Expected: no new failures vs. a run on the base commit.
- [ ] **Step 3: Commit** — `docs: switching-machines guidance and leave check`.

### Task 4: Cross-platform verification

- [ ] **Step 1:** `bash scripts/linux-suites.sh` limited to `test-sync-check.sh` and `test-context-budget-registry.sh` if it supports selection, else the full run. Expected: pass on Linux (Docker). Report any skip (exit 77) as a skip, not a pass.
