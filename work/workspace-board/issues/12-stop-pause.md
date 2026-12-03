# 12: board.sh stop and pause

**Status:** ready-for-agent
**Spec:** S20, S21
**Blocked by:** 10

**What to build:** `board.sh stop <item>` ends the loop now (TERM to the supervisor, which kills the child). `board.sh pause <item>` sets a flag `session-loop.sh` reads between children, ending the chain after the current session with a new verdict.

- [ ] `test-session-loop.sh` covers the pause flag and new verdict; existing tests stay green
- [ ] Stop: loop column flips to `n`; the chain is not marked as a verdict
- [ ] Pause never interrupts a running child (stub child outlives the flag)
