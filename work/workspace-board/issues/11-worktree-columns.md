# 11: Worktree-aware plan, branch and ahead-of-main

**Status:** ready-for-agent
**Spec:** S19, S25
**Blocked by:** 10

**What to build:** While a loop runs in a worktree, the plan column reads the plan from that worktree, and the row shows the branch and how many commits it is ahead of `main`.

- [ ] Fixture: a node marked done in the worktree shows in the board before any merge
- [ ] Ahead count matches `git rev-list --count main..loop/<item>`
