# 03: Plan column

**Status:** ready-for-agent
**Spec:** S6
**Blocked by:** 02

**What to build:** Each row shows the bound or single open plan with wave, done/total and blocked counts, `closed` when every plan is closed, `—` when there is none or only legacy single-file plans, using `plan.sh`'s JSON forms.

- [ ] Fixture: open plan, closed plan, legacy `plans/*.md`, no plans — each renders as specified, terminal and `--json`
- [ ] A plan that fails to load shows an error marker in its row and the other rows still print
