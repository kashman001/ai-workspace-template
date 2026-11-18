# 04: Loop sessions handle the inbox

**Status:** done
**Spec:** S4, S5, S12 (its part)
**Blocked by:** 02

**What to build:** Every loop session checks the inbox at start, as its own
step, and acts on what it finds. The rollover skill's launcher template gains,
right after `register`, a step that is never skippable: run
`scripts/inbox.sh list --project <item>` and handle pending entries before
START HERE. It must not depend on `register`'s output (the auto-register hook
discards it). The skill states that a pending `steer` overrides the launcher's
START HERE, and the session revises its own work and the next launcher to
match. Entries are closed with `done`/`decline` only after they are acted on;
the ledger block names each entry closed and its disposition. As a backup
signal, `register` on a successful bind prints `inbox: pending=<n>` to stdout
when n > 0.

- [x] `skills/session-rollover/SKILL.md` and its launcher template contain the inbox step and the steer-overrides-launcher rule (grep test)
- [x] The ledger-block guidance asks for the closed entries and their dispositions
- [x] `register` with one pending entry prints `inbox: pending=1` on stdout (test, seen failing first); no line when n = 0
- [x] `docs/inbox.md` gains "What the loop does with entries"; `docs/context-budget.md` lists the new `register` line
- [x] Existing rollover/launcher test suites still pass (check for pinned-text suites before editing the template)

## Comments

- s6: done. Launcher step 2 is the inbox step (after `register`, never
  skipped); ledger blocks gain an `Inbox:` disposition line. `register` counts
  `inbox/*.md` itself (same glob as `inbox.sh`) and prints the line even under
  `--quiet`, like the measurement line. `review` handling wording in
  `docs/inbox.md` is ours; the spec defines only `steer`.
