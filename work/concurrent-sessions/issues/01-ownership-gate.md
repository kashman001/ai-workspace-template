# 01: Ownership gate — no helper can take over a running loop

**Status:** ready-for-agent
**Spec:** S7, S12 (its part)
**Blocked by:** None (can start immediately)

**What to build:** While a work item's supervisor is live (the same test the
`supervised` verb uses), `register` refuses every change of owner — `filled`,
`adopted`, `minted`, `takeover` — unless the caller carries the
`TF_SESSION_PROJECT`/`TF_SESSION_SEQ` pair matching the record (the pair the
supervisor exports to its child). The owner refreshing itself stays allowed.
The refusal prints `register: reason=supervised …`, points to the helper brief
(`scripts/inbox.sh brief <item>`; the brief itself lands in 03), and says to
stop the supervisor first to take over. The record is unchanged. There is no
override flag (decision note 2026-11-17).

Probes run in a `git init` copy of the workspace, never a worktree.

- [ ] Live supervisor + `session: null` + no env pair → not bound, record unchanged (test seen failing on current `main` first)
- [ ] Same with the matching env pair → `filled`
- [ ] Dead owner + live supervisor → not bound
- [ ] `--takeover` + live supervisor → not bound
- [ ] Owner refresh under a live supervisor still succeeds
- [ ] `docs/context-budget.md` — "Who owns a work item" and "Verbs and reason codes" describe `reason=supervised` and how to take over (stop the supervisor, then `register --takeover`)
- [ ] Existing `test-context-budget` and `test-session-loop` suites still pass
