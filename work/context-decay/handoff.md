<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 23 (2026-12-06) (session #23: thresholds raised to 160K/200K, TADR-0016, per-item thresholds; PR #78 and #79 merged; item CLOSED; user present)

**Summary.** PR #78 CI green → user merged; local `main` rebased. Deleted merged `deliver/main-s14/-s15/-s21/-s23`. Fable research child (`threshold-research.md`, live probe in `threshold-probe/`) → user chose WARN 160K / STOP 200K (`7ef5271`, L126) → TADR-0016 (`db61419`). PR #79 Sourcery review: scorer answer-block fix, Sonnet wording, 55K start figure, README (`d9bc341`); `.gitattributes` LF for `context-budget.env` (`1c537ef`, W7f); per-item WARN/STOP made real — Fable design → Opus implementation (`797fae5`, `per-item-thresholds-design.md` / `-impl.md`). All 7 threads answered (5 fixed, Codex = per-item override, Haiku auto-detect pushed back). User merged #79 (`cb41feb`).

**Tests.** Every new check seen red first. Registry 337/0, fleet-children 34/0, vendor-budget-hooks 180/0, check-workspace-structure 30/0 plus 10 other related suites, macOS; Linux C.UTF-8 run of registry, fleet-children and vendor-budget-hooks rc=0 (by the implementer). CI green on #79.

**Decisions.** `decisions.md` s23 notes (thresholds → TADR-0016; per-item thresholds); commit trailers.

**Current state.** Item CLOSED at the user's request. `main` == `origin/main` at `cb41feb` plus this closing commit (not pushed). No `deliver/*` branches remain.

**Open questions.** None for this item. Remaining user-gated leftovers are listed in README "Left open".

**Next steps.** None — closed. Follow-on work: `work/ide-supervised-sessions/`.

**Key files.** `context-budget.env`, `scripts/context-budget.sh` (`apply_item_thresholds`), `scripts/fleet.sh`, `docs/template-adr/0016-*.md`, `threshold-research.md`.

**Suggested skills.** —

Learnings:
- `git add --renormalize .` stages every modified file, including a running child's edits — unstage them before committing.
- Thresholds were read only from the workspace file until s23; a documented override is not proof it works — test the path.

# Session Handoff — 22 (2026-12-06) (session #22: PR #78 Sourcery review — 11 fixed, #8 pushed back, all threads answered; user present)

**Summary.** Worked `pr78-review.md` test-first; pushed to `deliver/main-s21` (head `107e4dc`), replied in all 12 threads. `2da99d3` #1 (High): `copilot_no_rule` in `scripts/lib/copilot-rules.sh` keeps `setup-vscode-rules.py` and `copilot.sh` out of all three auto-approve paths (VS Code rules, CLI `--allow-tool`, the Copilot preToolUse hook — the hook was a path the triage missed, and it approved `copilot.sh` too). `4738b74` #4–7/#10/#11: settings writer — mkstemp + re-read-before-replace, realpath, copymode, comments-only = `{}`, utf-8-sig/newline kept, WSL `%APPDATA%` target (stub-tested only). `1a95516` #2/#3/#9: new `scripts/lib/required-ignores.sh` (scratch repo with only the committed `.gitignore`; tracked-file check with `git rm --cached`; CR strip + `scripts/lib/*.txt eol=lf`). `9d6bcb6` #12 + backlog L122–L125 (archive, resolved; scorecard 175). `107e4dc` Linux fix: git 2.43 read no patterns from `--exclude-from=/dev/stdin`. #8 pushed back with the Docker `su` evidence.

**Tests.** Every new check seen red first. macOS `run-checks.sh` 52/52 (before `107e4dc`). Linux C.UTF-8 + POSIX: setup-vscode-rules 40, copilot-wrapper 19, copilot-allow-hook 24, structure 28, instantiation 40 — all green.

**Decisions.** In commit trailers (exclude-not-prompt for #1; re-read over a lock for #4; scratch repo over a hand-written gitignore parser for #2).

**Current state.** Local `main` = `deliver/main-s21` + this rollover's work commits. PR #78 open, awaiting the user's review/merge; CI result on `107e4dc` not checked.

**Open questions.** L121 (real-WSL CI job, cost) or a new focus — user not yet asked to choose.

**Next steps.** See `next-session.md`.

**Key files.** `scripts/lib/copilot-rules.sh`, `scripts/lib/required-ignores.sh`, `scripts/setup-vscode-rules.py`, their tests; `pr78-review.md` (now done).

**Suggested skills.** none until the user picks the focus; `tdd` for any fix.

Learnings:
- User: run only the suites a change warrants locally; the full suite runs in GitHub CI (memory `targeted-local-tests`).
- zsh does not word-split `$VAR` — list test files literally when calling `linux-suites.sh`.

Inbox: none closed

# Session Handoff — 21 (2026-12-06) (session #21: L120 `.gitattributes`, L121 WSL-testing card; hands-off)

**Summary.** **L120** (`6d0bad3`, user-requested at s20): new `.gitattributes` pins `*.sh`, `*.py`, `*.mjs`, `scripts/git-hooks/*` to `eol=lf`; `check-workspace-structure.sh` fails on any tracked `#!` file no rule covers (batched `awk` + `git check-attr --stdin`; a first per-file loop took 2.7s vs 0.15s baseline, now 0.17s). Test W7 seen red first; documented in `docs/workspace-structure.md`. **L121** opened (card only): real WSL testing, recommends GitHub Actions `windows-latest` + `Vampire/setup-wsl`; CI cost is the user's call. macOS `run-checks.sh`: 52/52. Linux: the structure test only, C.UTF-8 and POSIX, 19/19 each; full Linux run not repeated.

**Decisions.** decisions.md s21 (content-based check, not extension; rejected `* text=auto`, blanket `* text eol=lf`, setup repair).

**Current state.** main delivered as PR #78 (`deliver/main-s21`), unmerged; local main 1 commit ahead of it (triage file). Drift sweep: one pre-existing WARN (TADR-0009 names a removed hook — ADR history, left alone).

**Open questions.** Whether to add the L121 CI job (cost).

**After checkpoint (user back).** User asked for PRs: pushed `main` as `deliver/main-s21` → **PR #78** (s15–s21, 24 commits; CI green). Sourcery left 12 inline findings; each checked against the code and triaged in `pr78-review.md` (10 fix, #11 trivial, #8 wrong — `su` keeps env, verified in Docker). No fix written, nothing replied yet — budget WARN; user chose rollover.

**Next steps.** Launcher (`next-session.md`): work `pr78-review.md`.

**Key files.** `.gitattributes`, `scripts/check-workspace-structure.sh`, `scripts/tests/test-check-workspace-structure.sh`, backlog L121, archive L120.

**Suggested skills.** `checkpoint` / none until the user picks the next focus.

Learnings:
- A per-file subprocess over ~1.6k tracked files costs seconds; one `xargs awk` + one `--stdin` git call keeps a check instant.

Inbox: none closed
