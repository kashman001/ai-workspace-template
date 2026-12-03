# 13: Cap and queue

**Status:** ready-for-agent
**Spec:** S22, S23, S24
**Blocked by:** 10, 12

**What to build:** At most N loops run at once (default 4; `board.sh cap <N>`). `start` beyond the cap queues the item; `board.sh queue` shows and reorders the queue; when a loop ends the next queued item starts, by the mechanism ticket 09 chose. State is machine-local and gitignored.

- [ ] Test: cap 2, start 3 → third queued; ending one starts the third
- [ ] Reorder changes which starts next
- [ ] Queue state file is gitignored
