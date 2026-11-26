# 04: Needs me, inbox column, --needs-me and sort

**Status:** ready-for-agent
**Spec:** S7, S7a, S8, S9
**Blocked by:** 03

**What to build:** The needs-me column counts exactly: hitl frontier nodes, unresumed interactive pauses (last launch `mode: interactive`, no live owner, no live supervisor, chain not closed) and BLOCKED / NEEDS_CONTEXT dispatch returns. A separate inbox column shows the pending inbox count. `board.sh --needs-me` lists each entry with a pointer; rows needing the user sort first, then live loops.

- [ ] Fixture covers each source; an open dispatch and a pending inbox entry do NOT count toward needs-me
- [ ] `--needs-me` prints node path / record path / item for each entry
- [ ] Fixture shows the column change when a hitl node appears or the pause is resumed
- [ ] Sort order verified in terminal and `--json`
