# Budget probe — does context-budget WARN/STOP make sessions roll over before the room runs out?

**Status:** Scaffolded — start logging rollovers; nothing to change yet

Created by: `work/harness-unhobbling` — its ledger analysis (`findings/05-budget-ledger.md`) couldn't tell from the data whether WARN/STOP causes early stops, and the user chose to spin the probe out (Q2).

Governing skill(s): none.

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

Anthropic's unhobbling post found that an undersized token budget made agents stop early and write handoff notes. This item checks whether our WARN 160K / STOP 200K rollover (TADR-0016) does the same, by logging real rollovers and comparing the room the predecessor had left with what the successor actually spent on the deferred unit. Thresholds stay as they are: TADR-0016 rests on measured quality decay, a real limit. What may change is the WARN wording and STOP behaviour, and only if the probe shows an effect.

## Success criteria

- About 20 rollovers logged (`probe-log.md`): signal and tokens, the unit's state (boundary / finished-after / partial), the next unit's forecast, and the successor's actual spend on it (delta between its `record` labels).
- A verdict (no effect / some effect) with the numbers, rerunnable.
- If some effect: the WARN rewording ("STOP at M, M−N left; start the next unit only if it fits") tested, as a change to `scripts/hooks/context-budget-hook-lib.sh` and `skills/session-rollover/SKILL.md` step 1, with a `Decision:` trailer.
- Until a verdict exists, harness-unhobbling's F04 and F05 stay as they are.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
- Method and baseline: `work/harness-unhobbling/findings/05-budget-ledger.md` ("The cheapest probe that could tell", "Commands to rerun").
