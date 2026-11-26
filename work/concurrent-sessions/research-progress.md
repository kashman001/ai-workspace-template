# Research progress — concurrent-sessions (dispatch report file)

## [gen 1] block 1 — inputs read
- Done: read README, next-session, decisions (3 notes), input-external-tools-review,
  clear-session-loop/research.md §6–§7, workspace-board README+decisions; re-read the
  cited code in context-budget.sh (bind_record 826–905, bind_work_item 793–820, supervised
  1016–1045), session-lib.sh (lock 45–83), launch-next-session.sh (ownership 254–274, PROMPT 393,
  bump 427–437), session-loop.sh (fingerprint 318–339, consume 362–376, plan/pause 432–487),
  hooks dispatcher + adapters.conf, plan.sh cmd_start 502–523, docs sections.
- Findings beyond the brief: (1) a helper running `register --project` between two loop
  children *fills* the empty slot (launcher nulls `.session` at the bump) and the supervisor then
  refuses `staged_invalid leg=spent` — the chain stops; (2) an inbox write counts as "progress"
  for the stall guard unless excluded; (3) Gemini's fixed id `workspace` makes a Gemini helper
  indistinguishable from a Gemini owner; (4) Codex/Copilot CLI check hooks fire only at
  prompt-submit / session start, so no mid-session surfacing there.
- Next: write research.md.

## [gen 1] block 2 — research.md drafted
- Done: work/concurrent-sessions/research.md written (questions A–F, per-runtime table,
  recommendation, Verification, Unverified).
- Open: research.html twin not rendered (outside this dispatch's write scope); orchestrator
  spot-check (README success criterion 2) still pending; the `filled`-gap claim is from code
  reading, not a run fixture.
