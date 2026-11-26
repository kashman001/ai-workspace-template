# 05: Supervisor ignores inbox files and reports pending entries

**Status:** done
**Spec:** S8, S9, S12 (its part)
**Blocked by:** 02

**What to build:** `session-loop.sh` excludes `work/<item>/inbox/` from both of
its progress checks, so a helper's entry never hides a stalled session; a
session whose only output is closing inbox entries counts as a stall, like one
that only touches the launcher and ledger. The supervisor logs
`inbox pending=<n>` before each child and before "Press Enter…" at the
interactive pause. Commit rule (S9): helpers never stage or commit; the owner
commits `inbox/` changes with its rollover commit, and an entry added after
the owner's `git add` waits for the next commit.

- [x] `test-session-loop.sh` case: a child that only adds an inbox entry counts as a stall (seen failing first)
- [x] A child that only closes inbox entries counts as a stall
- [x] Log contains `inbox pending=` before each child and at the interactive pause
- [x] `docs/context-budget.md` "The supervisor" describes the inbox exclusion and log line; `docs/inbox.md` states the commit rule
- [x] Existing `test-session-loop` suite still passes

## Comments

- s6: done. The supervisor counts `inbox/*.md` itself (no `inbox.sh`
  dependency) and logs with `say`, so the line shows on stderr next to
  "Press Enter…" as well as in `.session-loop.log`.
