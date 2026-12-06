<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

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

# Session Handoff — 18 (2026-12-06) (session #18: L110 freshness gate fixed; first Linux run — L111 fixed; user away, hands-off)

**Summary.** Push not done (user: skip it). VS Code relaunched from Dock; `DUMB_ZONE` env confirmed gone (new pid, no var). Fixed launcher open item 1 as backlog **L110** (`bb6f2bb`): freshness gate scanned `rev-list --all`, so VS Code checkpoint refs `refs/agents/*` tripped `launcher_stale refs=unknown`; now `--branches --remotes`, test F6. User then set a standing rule: everything must work on macOS, Linux and Windows (Windows = WSL per `docs/runbooks/dependencies.md`). First Docker Linux run of all suites found ~200 failures; fixed the two causes as **L111** (`aa1e97b`): `[—-]` em-dash bracket breaks in byte locales (now `(—|-)`), and `$USER@$(hostname -s)` aborts under `set -u` with USER unset (now `${USER:-$(id -un)}@$(uname -n | cut -d. -f1)`). Tests A8b, R8o2, R1o/p, L1m — each seen red first.

**Decisions.** L110: branches+remotes over excluding `refs/agents/*` by name (commit trailer). L111: regex alternation over forcing a locale in scripts (commit trailer).

**Current state.** main 12+ ahead of origin/main, nothing pushed. Linux (Docker ubuntu:24.04, no USER) still fails 6 cases, not yet diagnosed: context-budget-registry 2, inbox 2, sync-vendored-skills 1 (`pstack not synced`), check-workspace-structure W5 under POSIX only. Runner: `work/context-decay/linux-suites.sh <locale>` (results in its output; ~4 min per locale).

**Open questions.** Should the Linux runner be promoted to `scripts/` as a template tool (first-class addition)? Not asked yet.

**Next steps.** Diagnose the 6 remaining Linux failures test-first; then open items 2/3 in the launcher.

**Key files.** `scripts/launch-next-session.sh`, `scripts/context-budget.sh`, `scripts/fleet.sh`, `docs/operational-knowledge.md` (BSD/Linux section), backlog L110/L111 (archive).

**Suggested skills.** `diagnosing-bugs` / `tdd`.

Learnings:
- Backlog archive has two different cards both numbered L41 (pre-existing ID collision).
- macOS tar to Linux: use `COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs` or extraction spams xattr warnings.

Inbox: none closed
