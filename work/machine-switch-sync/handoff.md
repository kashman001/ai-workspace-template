<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 3 (2026-12-13): live Codex check passed; item closed

**Summary.** Codex relays the SessionStart `sync:` line. Throwaway clone one commit behind
(scratchpad): codex-cli 0.169.0 quoted `sync: BEHIND origin/main by 1 commit(s) — pull before
working`; a plain `codex exec` in the real workspace quoted `sync: AHEAD …`. The first three probes
said NONE but were invalid: Codex had not loaded our hook (no project trust, then no hook trust;
`-c projects.…trust_level` does not grant project trust). Needed: project trust **and** hook trust
— documented in `docs/context-budget.md` → "Hook trust". Also fixed **L144** test-first
(`sync-check.sh` stray `Terminated: 15` on stderr: unreaped watchdog; test S18).

**State.** `~/.codex/config.toml` restored to its pre-session copy (the probe's `--trust` entry
removed). Throwaway clone deleted. Backlog: L144 added+resolved, note on archived L142.

**Open.** None.

**Key files.** `scripts/sync-check.sh`, `scripts/tests/test-sync-check.sh`, `docs/context-budget.md`.

**Suggested skills.** None — item complete.

# Session Handoff — 2 (2026-12-13): final review, fixes, merged; item closed

**Summary.** Rebased onto origin/main (backlog card L138→**L142**; origin took L138–L141). Fresh
Opus whole-branch review: 3 Important + 4 Minor; all fixed test-first (user asked for the minors too):
fetch bounded at 10s by a portable watchdog, register writes its record before the fetch, hook
runtimes relay the `sync:` line via their envelopes, never-pushed named branches report AHEAD,
`core.sshCommand` kept, work/ warning on every exit, real remote name read. Merged locally into
`main` (91569ae) after merging origin/main 5defb38. Also fixed **L133** (linux-suites `--init`; A28
116/116) and **L143** (check-dependencies false MISSING on an absolute `core.hooksPath`, `-ef` compare).

**State.** Branch + worktree removed. Suites: macOS run-checks green on merged main except
check-dependencies (fixed after, L143); Linux C.UTF-8/POSIX green on the branch except A28 (fixed, L133).
Delivered as a PR from a deliver branch (user's request).

**Open.** Codex SessionStart honouring `additionalContext` is unverified live.

**Key files.** `scripts/sync-check.sh`, `scripts/hooks/context-budget-hook.sh`,
`scripts/tests/test-sync-check.sh`, spec/plan under `docs/superpowers/`.

**Suggested skills.** None — item complete.
