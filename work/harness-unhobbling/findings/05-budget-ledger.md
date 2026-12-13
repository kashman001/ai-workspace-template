# 05 — Does context-budget WARN/STOP make sessions stop early?

Node `01-audit-and-trim/05-budget-ledger`. Report-only: nothing outside `findings/` was changed.

## Verdict

**Can't tell from this data** whether the budget lowers outcomes the way the post's undersized budget did (41% vs 100% resolution). Here is what the data does show:

- **WARN does not leave work half-done.** In 44 WARN rollovers where the block says what state the unit was in, 36 rolled at a unit boundary, 7 finished the unit they were in when WARN fired and then rolled, and 1 skipped a tail of minor items. Partly done: 1 of 44 (2%).
- **STOP sometimes does.** 4 of 11 STOP rollovers with a known unit state left something partly done or deferred. Examples: review fixes moved to the next session, one fix stopped mid-way (M31, at 184K), and one close-out moved to the successor. Ending a session is what STOP is for, but this is the closest local match to "stopped early to write handoff notes".
- **Sessions do roll over with room left.** 10 of 84 events rolled before WARN, or at WARN citing headroom, without starting the next unit (median 115K; the old STOP was 150K). The reason given is a forecast that the next unit wouldn't fit. That forecast comes from the `session-rollover` pre-flight rule and from sizing text that now understates the room (see "Drift found").
- **What the data can't answer.** Would those sessions have finished more, or done worse, if they had kept going? Nothing on disk records the counterfactual. Nothing gives a units-per-session count for sessions that never crossed WARN, so there is no baseline. Work is not lost when a session rolls over (a successor picks it up), so the cost shows up as restart tokens (~52K start plus 10–20K to hand off, per TADR-0016), not as unresolved tickets.

Also, **almost all the evidence is from the old 120K/150K pair.** Of the 12 blocks dated on or after 2026-12-06, only one records a budget signal under 160K/200K: `remote-ide-access` s1, "Rollover update (parent session, at STOP)", with no token count. The question is about the new pair, so the numbers below are a proxy.

## Data sources and their limits

| Source | What is there | Usable? |
|---|---|---|
| `.context-budget/context-ledger.jsonl` | **2 rows** (2026-12-07 and 2026-12-13), both `OK`, max 159,253 tokens, no WARN/STOP rows | No. `work/context-decay/threshold-research.md` mined **774 rows / 239 sessions** from this file on 2026-12-06. Those rows are gone: the file is gitignored and no copy exists under `~/DevStuff`. Cause unknown; the first surviving row's label is "main reset to origin/main". |
| Claude transcripts (`~/.claude/projects/-Users-kashif-DevStuff-ai-workspace-template/`) | 2 sessions | No (the research used 41; the rest have been pruned) |
| `work/*/handoff.md` + `handoff-archive.md` | 51 files, 286 session blocks, 7,979 lines; 274 blocks under 120K/150K, 12 dated on or after 2026-12-06 | Yes. This is the evidence base. The text is free-form and written by the agent. |

Thresholds in force: 120K/150K from 2026-07-22 until 2026-12-06, then 160K/200K (`git log -L` on `context-budget.env`, commit 7ef5271).

## Method

1. **Automated pass (rough).** `05-budget-ledger-mine.py` splits every handoff file into session blocks. For each block it pulls out the reported token count, how the session ended (STOP / WARN / early-roll / checkpoint / unknown), and an outcome flag (partial / done / unclear), using regexes. A spot-check showed the "partial" regex is mostly false positives: it matched "in-progress bucket", "uncommitted rows", "Partial 11" in a scorecard, and so on. So the automated table is kept only as a coverage count and not used for the verdict.
2. **Hand-coded pass (used for the verdict).** I took every handoff line that states a WARN/STOP crossing or a rollover trigger with a token count (`grep` below), read the surrounding text, and coded what the session did. Result: 84 events in `05-budget-ledger-coded.tsv`, each keyed to `file:line` so it can be re-checked. Codes:
   - U = signal arrived at or just after a unit boundary, and the session rolled
   - F = signal arrived mid-unit, the unit was finished anyway, then the session rolled
   - P = rolled leaving the current unit partly done, or its tail deferred
   - E = rolled with room left, before starting the next unit
   - X = the user chose the rollover, or the reason wasn't the budget
   - ? = the block doesn't say
   Every `file:line` was checked to contain the signal (loop below).

## Numbers

Hand-coded tally (`--coded`):

```
hand-coded events: 84
signal   U    F    P    E    X    ?    n
WARN     36   7    1    1    5    6    56
STOP     6    1    4    0    2    3    16
none     1    0    0    9    2    0    12
WARN: budget-driven events with known unit state = 44; P (left partly done / tail deferred) = 1 (2%)
STOP: budget-driven events with known unit state = 11; P (left partly done / tail deferred) = 4 (36%)
E (rolled with room left): n=10 end_k median=115 min=72 max=135
```

Automated pass (coverage only): 286 blocks, 112 with a token count. Reported end points: WARN-ended median 127K; 45 of 71 closed within 10K of WARN. STOP-ended median 155K (max 184K in the hand-coded set, 177K/184K overshoots in August). Most WARN sessions roll at the first unit boundary after WARN, which is what the WARN wording asks for.

## Answers to the node's three questions

- **Do WARN-crossing sessions finish fewer units?** Can't tell. There's no units-per-session count for sessions that didn't cross WARN, and the 774-row ledger that could have supplied one through its `label` field is gone.
- **Do they start wrapping up sooner?** Yes, by design: they roll at the first unit boundary after WARN, median 7K past WARN. A separate group (E, 10 events) rolls *before* WARN, using a pre-flight forecast. Whether those were premature can't be told: the next unit's real cost was never measured in the same session.
- **Do they leave work half-done more often?** Not after WARN (1 in 44). After STOP, sometimes (4 in 11). No baseline exists for sessions that never hit a signal: their blocks rarely state a token count.

## The cheapest probe that could tell

**Without changing anything:** for the next ~20 rollovers, have the orchestrating session or a reviewer log one line per rollover in `work/<item>/decisions.md` or this findings file: `signal@K, unit state (boundary/finished-after/partial), next unit's forecast K`. Then compare with the **successor's actual tokens spent on that next unit**, which is the delta between its `record` labels. If successors routinely finish the deferred unit in less than the room the predecessor had left, the E rollovers were premature, and that is the post's harm in our terms. Whoever runs this has to keep `.context-budget/context-ledger.jsonl` intact (copy it aside first). It is the only source of per-unit token deltas, and it has already been lost once.

**Stronger but costlier:** a paired replay. Take 3–5 nodes that were deferred by an E or STOP-P rollover. Resume each from the predecessor's committed state twice: once in a fresh session (today's behaviour), and once continuing in a session pre-filled to ~120K with the WARN text replaced by a neutral "N tokens used, STOP at M". Then grade both outputs against the node's Acceptance and compare tokens. Only this design measures the outcome the post measured.

## Smallest change to test if the probe shows an effect (core system; for the reconcile)

The WARN text (`scripts/hooks/context-budget-hook-lib.sh:102`) already prints the token count and the threshold. But its instruction is a countdown: "Wrap up the current work unit … prepare to run the session-rollover workflow … soon". The post's fix is "show real limits". To test it, reword WARN to state the room left and the rule, for example: "at N tokens; STOP at M (M−N left); finish the current unit, and start the next one only if its likely cost fits in M−N." This is a change to the core hook and to `skills/session-rollover/SKILL.md` step 1. If the probe shows an effect, it deserves its own work item. Thresholds stay as they are: TADR-0016 rests on measured quality decay, which is a real limit, not an invented one.

## Drift found (relevant to early stops; for nodes 02/03 or the reconcile)

- `docs/plans.md:50-51`: "a node gets roughly 60K of real budget below WARN". That was true at WARN 120K. At WARN 160K with a ~55–60K start it is ~100K. Sizing nodes against 60K makes the E-style early rollover more likely. Not changed here.

## Commands to rerun

```sh
cd <workspace root>
# live ledger (rows, statuses, max tokens)
jq -s 'length, (map(.status)|group_by(.)|map({(.[0]):length})|add), (map(.tokens)|max)' .context-budget/context-ledger.jsonl
# threshold history
git log --format="%h %ad %s" --date=short -L '/CONTEXT_DUMB_ZONE_TOKENS=/,+1:context-budget.env'
# automated pass (coverage) and per-block rows
python3 -I work/harness-unhobbling/findings/05-budget-ledger-mine.py
python3 -I work/harness-unhobbling/findings/05-budget-ledger-mine.py --rows
# candidate lines for hand-coding
grep -n -o -E "[^.]{0,120}\b(WARN|STOP)\b[^.]{0,140}" work/*/handoff*.md | grep -E "[0-9]{2,3} ?K"
# hand-coded tally
python3 -I work/harness-unhobbling/findings/05-budget-ledger-mine.py --coded
# check every coded file:line still carries its signal (prints only misses, then "verified")
awk -F'\t' '!/^#/ && $1!="source"{print $1"\t"$2}' work/harness-unhobbling/findings/05-budget-ledger-coded.tsv | while IFS=$'\t' read s k; do f=work/${s%%:*}; n=${s##*:}; line=$(sed -n "${n}p" "$f"); kk=${k%%.*}; [ "$kk" = "-" ] && kk=WARN; echo "$line" | grep -q -E -e "$kk" -e "WARN|STOP|[Rr]oll|Trigger" || echo "NOHIT $s"; done; echo verified
```

The hand-coding is one reader's judgement over free text. A second coder would probably move a few U/F rows, and possibly some E rows (whether "next unit too big" was a sound call). That wouldn't change the WARN partly-done share much, because it rests on 44 rows.
