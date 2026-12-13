---
id: 05-budget-ledger
title: Does context-budget WARN/STOP make sessions stop early? Answer from the ledger
status: done
kind: work
wave: 1
blocked_by: []
sessions: [1]
---

## Goal

The post measured an undersized token budget making agents stop early and write handoff notes (41% vs 100% resolution). The question: does our WARN 160K / STOP 200K rollover (TADR-0016) do the same? Look for evidence in `.context-budget/context-ledger.jsonl` and the handoff ledgers. Do sessions that cross WARN finish fewer units, start wrapping up sooner, or leave work half-done more often than sessions that don't? Read TADR-0016 and `work/context-decay/threshold-research.md` first: the thresholds were chosen for measured quality decay, which is a real limit, not a fictional one. Do not change thresholds or wording here.

Write the answer to `work/harness-unhobbling/findings/05-budget-ledger.md`: the method, the numbers, the verdict (no effect / some effect / can't tell from this data), and, if some effect, the smallest change to test (for example, wording that shows the real remaining budget instead of "wrap up"). If the answer points to a change in the core system, say so: the reconcile will consider promoting it to its own work item.

## Acceptance

- [x] `findings/05-budget-ledger.md` exists, with the commands or queries used, so the numbers can be rerun
- [x] The verdict is one of the three, and the evidence supports it
- [x] No threshold, script or doc changed

## Log
- s1 · started, tier standard unavailable (no runtime; session model)
- s1-d · data limit: .context-budget/context-ledger.jsonl has 2 rows (both OK); the 774-row ledger threshold-research.md used is gone (gitignored, no copy); 2 transcripts left. Evidence base = 286 handoff blocks
- s1-d · hand-coded 84 rollover events by file:line → work/harness-unhobbling/findings/05-budget-ledger-coded.tsv; tally script work/harness-unhobbling/findings/05-budget-ledger-mine.py (--coded, --rows)
- s1-d · verdict can't tell from this data (WARN partly-done 1/44, STOP 4/11, 10 rollovers with room left; nearly all under 120K/150K) → work/harness-unhobbling/findings/05-budget-ledger.md, with probe, candidate WARN rewording (core hook, for the reconcile), drift docs/plans.md:50-51
- s1-d · on disk: findings/05-budget-ledger.md, -coded.tsv, -mine.py, .agent-dispatch/05-budget-ledger.report.md; not on disk: no threshold/script/doc change, no ledger writes, frontmatter untouched
- s1 · done
