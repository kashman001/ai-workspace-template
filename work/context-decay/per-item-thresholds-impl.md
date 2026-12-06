# Per-item thresholds — implementation report

## Progress [gen 1] — red phase

Red rows written (registry suite: PT1–PT15 + H1; fleet suite: F1–F3). Run on unchanged code:

```
PT: per-item WARN/STOP thresholds (work/<item>/context-budget.env; PR #79 review)
  FAIL: PT1a: bound to itemA at 95000 -> item STOP pair (no [threshold=90000 warn=72000 pct=105 status=STOP] in [runtime=claude method=exact tokens=95000 threshold=150000 warn=120000 pct=63 status=OK cache=0% artifact=…/pt-aaa.jsonl])
  FAIL: PT1b: exit 2 (want [2] got [0])
  FAIL: PT2a: item sets STOP only -> WARN is 80% of it, not the workspace 120000 (no [threshold=90000 warn=72000 pct=88 status=WARN] in [runtime=claude method=exact tokens=80000 threshold=150000 warn=120000 pct=53 status=OK cache=0% artifact=…/pt-a80.jsonl])
  FAIL: PT2b: exit 1 (want [1] got [0])
  FAIL: PT3: item sets both (no [threshold=90000 warn=60000] in [runtime=claude method=exact tokens=50000 threshold=150000 warn=120000 pct=33 status=OK cache=0% artifact=…/pt-ddd.jsonl])
  FAIL: PT4: item sets WARN only -> workspace STOP kept (no [threshold=150000 warn=50000] in [runtime=claude method=exact tokens=50000 threshold=150000 warn=120000 pct=33 status=OK cache=0% artifact=…/pt-eee.jsonl])
  FAIL: PT5: explicit STOP beats the item file; WARN follows it (no [threshold=50000 warn=40000] in [runtime=claude method=exact tokens=95000 threshold=50000 warn=120000 pct=190 status=STOP cache=0% artifact=…/pt-aaa.jsonl])
  FAIL: PT6: explicit WARN beats the item file; item STOP kept (no [threshold=90000 warn=10000] in [runtime=claude method=exact tokens=95000 threshold=150000 warn=10000 pct=63 status=WARN cache=0% artifact=…/pt-aaa.jsonl])
  FAIL: PT7a: aaa (itemA) STOP (no [threshold=90000 warn=72000 pct=105 status=STOP] in [runtime=claude method=exact tokens=95000 threshold=150000 warn=120000 pct=63 status=OK cache=0% artifact=…/pt-aaa.jsonl])
  ok: PT7b: bbb (itemB, no env file) on the workspace pair
  ok: PT7c: aaa unchanged after bbb ran
  FAIL: PT8: record writes the item threshold into the ledger row (want [pt-aaa.jsonl 90000] got [pt-aaa.jsonl 150000])
  FAIL: PT9a: real register --project itemA grades on the item (no [threshold=90000 warn=72000 pct=105 status=STOP] in [runtime=claude method=exact tokens=95000 threshold=150000 warn=120000 pct=63 status=OK cache=0% artifact=…/pt-reg.jsonl])
  FAIL: PT9b: the method=deferred line carries the item pair (no [method=deferred tokens=0 threshold=90000 warn=72000] in [runtime=claude method=deferred tokens=0 threshold=150000 warn=120000 pct=0 status=OK cache=- artifact=…/pt-def.jsonl])
  FAIL: PT10: unregistered session, check --project itemA (no [threshold=90000 warn=72000] in [runtime=claude method=exact tokens=95000 threshold=150000 warn=120000 pct=63 status=OK cache=0% artifact=…/pt-unreg.jsonl])
  FAIL: PT11: hook path (--transcript, no id var) grades on the record's item (no [threshold=90000 warn=72000] in [runtime=claude method=exact tokens=95000 threshold=150000 warn=120000 pct=63 status=OK cache=0% artifact=…/pt-aaa.jsonl])
  FAIL: PT12: check --session-id aaa from bbb -> the pinned session's item (no [threshold=90000 warn=72000] in [runtime=claude method=exact tokens=95000 threshold=150000 warn=120000 pct=63 status=OK cache=0% artifact=…/pt-aaa.jsonl])
  FAIL: PT13: child record with no project -> its parent's item (no [threshold=90000 warn=72000] in [runtime=claude method=exact tokens=50000 threshold=150000 warn=120000 pct=33 status=OK cache=0% artifact=…/pt-kid.jsonl])
  FAIL: PT14a: other knobs in the item file change nothing (subshell) (no [threshold=90000 warn=72000 pct=105 status=STOP cache=0% artifact=…/pt-aaa.jsonl] in [runtime=claude method=exact tokens=95000 threshold=150000 warn=120000 pct=63 status=OK cache=0% artifact=…/pt-aaa.jsonl])
  FAIL: PT14b: exit 2 (want [2] got [0])
  ok: PT15a: no project bound -> workspace pair
  ok: PT15b: bound to itemB (no env file) -> workspace pair
  FAIL: H1: budget_hook_check escalates on the item's STOP (want [STOP 95000 90000] got [])

passed=318 failed=19
F: per-item thresholds — children are graded on the parent's item (PR #79 review)
  FAIL: F1a: own session bound to itemA -> child at 95000 is STOP on 90000 (no [agent=agent-f1c tokens=95000 threshold=90000 warn=72000 pct=105 status=STOP] in [])
  FAIL: F1b: exit 2 (want [2] got [0])
  FAIL: F2a: --parent-session bound to itemA -> child at 80000 is WARN (no [agent=agent-f2c tokens=80000 threshold=90000 warn=72000 pct=88 status=WARN] in [])
  FAIL: F2b: exit 1 (want [1] got [0])
  FAIL: F3: explicit env beats the parent's item file (no [agent=agent-f3c tokens=60000 threshold=50000 warn=40000 pct=120 status=STOP] in [agent=agent-f3c tokens=60000 threshold=50000 warn=120000 pct=120 status=STOP age=0 type=general-purpose artifact=…
results: 29 passed, 5 failed
```

Next: implement apply_item_thresholds + fleet.sh change.

## Progress [gen 1] — green

Implemented apply_item_thresholds (context-budget.sh; called in check/record/watch/register) and fleet.sh parse_scale (threshold block deleted). Registry 337/0, fleet-children 34/0; wider set all rc=0. Mutation check: sourcing the item file in-process makes PT14a/b fail (exit 3). Next: Linux gate, docs, backlog.

## Progress [gen 1] — done

Checks run (macOS): `bash scripts/tests/<name>.sh` for registry 337/0, vendor-budget-hooks 180/0,
fleet-children 34/0, fleet-dispatch-contract 30/0, fleet-dispatch-records 59/0, precompact-hook 11/0,
emit-mode 50/0, session-numbering 18/0, attach-session 27/0, probe-twins 37/0, launch-next-session
197/0, session-loop 176/0, session-loop-notify 11/0, statusline-context-budget 20/0;
`scripts/check-workspace-structure.sh` -> All checks passed.
Linux (`scripts/linux-suites.sh C.UTF-8` registry, fleet-children, vendor-budget-hooks): all rc=0
(registry 337/0, fleet-children 34/0).

Files: scripts/context-budget.sh, scripts/fleet.sh, the two suites, context-budget.env,
docs/context-budget.md (Thresholds + deleted the "Only the relaunch knobs..." sentence),
TADR-0016 (dated Consequences line), backlog archive L126 (Follow-up line), decisions.md (Tier-2 note).

Deviations / notes for the reviewer:
- Test IDs are PT1–PT15/H1 (registry) and F1–F3 (fleet): the registry suite already uses T1.
- PT9b binds the deferred session to `itemC` (same file as itemA): a second `--project itemA`
  would be refused (live owner) and graded global, per the design's own BOUND rule.
- PT14's item file also carries `ARTIFACT=/nonexistent` as a leak probe; the design's knobs alone
  cannot change any observable. Mutation-checked: an in-process source makes PT14 fail (exit 3).
- F3 asserts the whole pair and was red before (warn=120000); after: warn=40000 (item STOP owns WARN).
- Backlog: per the parent's brief, a Follow-up line on L126 instead of a new card.
- Not touched: the design's open items (.gitattributes for env files; --project vs record order).
Nothing committed.
