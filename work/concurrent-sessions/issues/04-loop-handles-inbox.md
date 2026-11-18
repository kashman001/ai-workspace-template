# 04: Loop sessions handle the inbox

**Status:** ready-for-agent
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

- [ ] `skills/session-rollover/SKILL.md` and its launcher template contain the inbox step and the steer-overrides-launcher rule (grep test)
- [ ] The ledger-block guidance asks for the closed entries and their dispositions
- [ ] `register` with one pending entry prints `inbox: pending=1` on stdout (test, seen failing first); no line when n = 0
- [ ] `docs/inbox.md` gains "What the loop does with entries"; `docs/context-budget.md` lists the new `register` line
- [ ] Existing rollover/launcher test suites still pass (check for pinned-text suites before editing the template)
