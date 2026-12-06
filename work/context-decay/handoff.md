<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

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

# Session Handoff — 20 (2026-12-06) (session #20: L116–L119 — duplicate ID, silent mode override, required .gitignore rules, Linux runner promoted; user present)

**Summary.** L41 duplicate renumbered to **L116** (`04866cb`). User reported the chain was still interactive: root cause a git-ignored `work/context-decay/.interactive` marker (2026-12-05) overriding every `--loop-mode handsoff` since s16; **L117** (same commit) the launcher now announces a marker override on stderr, test E2o/E2p; the user deleted the marker. **L118** (`b5bc0ac`, user-requested) `scripts/lib/required-ignores.txt`; `setup.sh` appends missing rules before creating per-user files; `check-workspace-structure.sh` fails on them; tests W6, T9. **L119** (`185c3f4`, user-approved) runner moved to `scripts/linux-suites.sh` (file list args, Docker check, exit 1 on failure), test X1–X3, VS Code Copilot rule added. Each new test seen red first. macOS run-checks: 51/52, the one failure (copilot-wrapper V1, missing rule for the new script) fixed and that suite re-run green; full suite not re-run after. Linux full run (before L119): 42/42 both locales; after L119 only test-linux-suites + emit-mode run on Linux.

**Decisions.** decisions.md s20 (L117 announce-not-refuse; L118 setup repairs + check verifies; L119 manual, not a run-checks gate).

**Current state.** main ahead of origin/main by 21 commits, nothing pushed. No mode marker in the work item.

**Open questions.** None new. User-gated items unchanged (push, other machine, Gemini key).

**Next steps.** Launcher (`next-session.md`): WSL backlog card + `.gitattributes` (user-requested at rollover).

**Key files.** `scripts/launch-next-session.sh`, `scripts/setup.sh`, `scripts/check-workspace-structure.sh`, `scripts/lib/required-ignores.txt`, `scripts/linux-suites.sh`, backlog archive L116–L119.

**Suggested skills.** `tdd`.

Learnings:
- A git-ignored override file is invisible in `git status`; it outlived its purpose for 4 sessions.

Inbox: none closed

# Session Handoff — 19 (2026-12-06) (session #19: Linux pass finished — L112–L115; all suites green on Linux, both locales; user away, hands-off)

**Summary.** Triaged the 6 remaining Linux failures. Real bugs: **L112** (`bdeafeb`) `check-workspace-structure.sh` tree parse used `[├└]`, vacuous pass in byte locales → `(├|└)`, test W5c; **L113** (same commit) rsync, needed by `sync-vendored-skills.sh`, now a recommended dependency (check + runbook), test D7. Container artifacts (no code change): registry T20g, inbox I3r/I3s fail only as root — pass as non-root. Runner `linux-suites.sh` now runs as `ubuntu` with rsync; full run of every suite: zero failures under C.UTF-8 and POSIX. Then launcher open items 2/3: **L114** (`22daf37`) session-loop logs an ignored `--runtime` when a command is already staged, test V2r; **L115** (`cc95574`) launcher keeps exported `CONTEXT_DUMB_ZONE_*` for the exec'd successor, test M1t (python3 pty). Each test seen red first; changed suites green on macOS (default + `LC_ALL=C`) and Linux (both locales).

**Decisions.** L114 announce-not-refuse → `decisions.md` (s19). Root-only failures judged container artifacts (commit trailer `bdeafeb`). L115 reuses session-loop's capture/restore (trailer).

**Current state.** main ahead of origin/main by 16+ commits, nothing pushed. Supervisor pid 92029. User said mid-session: mode must not be interactive (away) — staged handsoff.

**Open questions.** Promote `work/context-decay/linux-suites.sh` to `scripts/` as a template tool? Not asked (user away).

**Next steps.** Launcher (`next-session.md`).

**Key files.** `scripts/check-workspace-structure.sh`, `scripts/check-dependencies.sh`, `scripts/session-loop.sh`, `scripts/launch-next-session.sh`, `work/context-decay/linux-suites.sh`, backlog archive L112–L115, `docs/operational-knowledge.md` (Linux section).

**Suggested skills.** `tdd` for any further fix; `checkpoint` if the remaining items are all user-gated.

Learnings:
- `python3 -c 'import pty,sys; pty.spawn(sys.argv[1:])' cmd </dev/null` gives a test a real tty (macOS + Linux); used for M1t.

Inbox: none closed
