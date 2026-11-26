# 08: Stage 1 wrap-up: skills, docs, L97

**Status:** ready-for-agent
**Spec:** S16
**Blocked by:** 04, 05, 06, 07

**What to build:** `checkpoint` and `session-rollover` update the item's `**Status:**` line instead of the `work/README.md` row (and may run `--write-readme`). `board.sh` is documented and wired into `run-checks.sh`. L97 gets a `Fixed:` note pointing here, and a new backlog card records the separate "something died" check for open (crashed) dispatches.

- [ ] Skill edits follow `writing-for-agents`; skill-description check passes
- [ ] `run-checks.sh --fast` runs `test-board.sh` green
- [ ] L97 moved to the archive with `Fixed:`; new card added per the backlog's rules
- [ ] CONTEXT.md / docs index mention `board.sh` in one line each
