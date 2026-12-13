---
id: 04-drift-scripts
title: Drift pass: prompts and rules in scripts/ vs the code that enforces them
status: done
kind: work
wave: 1
blocked_by: []
sessions: [1]
---

## Goal

Prompts and rules that live in code: the text that `scripts/` hands an agent (session loop, `launch-next-session.sh`, rollover, hooks, `context-budget.sh` messages) and the limits it enforces (retry counts, timeouts, thresholds, loop caps). For each one, compare what the docs and skills tell the agent against what the code actually does. Also check whether the agent can see each limit (#7/#8: a timeout or cap the agent is never told about). This is the manual version of `/claude-api harness-audit`; when `audit/harness.md` exists, add to it rather than duplicate it.

Write findings to `work/harness-unhobbling/findings/{id}.md` as one table: `| # | file:line | category | evidence (quote) | proposed verdict | why |`. Category is an anti-pattern number from `source-notes.md` (1–9) or `drift`. Verdict is keep / soften / cut / drift-fix. Report only: change no template file in this node.

## Acceptance

- [x] `findings/04-drift-scripts.md` exists with the table; each row cites the script line and the doc line it disagrees with
- [x] A short list of every limit the scripts enforce, each marked visible or invisible to the agent
- [x] No file outside `work/harness-unhobbling/` changed

## Log
- s1 · started, tier standard unavailable (no runtime; session model)
- s1-c · 10-row drift/anti-pattern table written: work/harness-unhobbling/findings/04-drift-scripts.md (6 drift-fix, 2 soften, 2 keep); top items: hook STOP text prescribes --emit to unsupervised sessions; bootstrap prompt names **First actions** that 21/30 launchers lack; 4h KILL_AFTER is invisible and fires in interactive mode despite docs/context-budget.md:582
- s1-c · limits list (19 limits, each marked visible/invisible) in the same findings file, section "Limits the scripts enforce"
- s1-c · git status --short shows only pre-existing ` M work/README.md`, `?? scripts/__pycache__/…` (both in the session-start snapshot) and `?? work/harness-unhobbling/`; no template file changed
- s1-c · on disk: findings/04-drift-scripts.md, this node's Log + ticks, .agent-dispatch/04-drift-scripts.report.md; not on disk: audit/harness.md (absent, nothing to merge into), no template edits (report-only)
- s1 · done
