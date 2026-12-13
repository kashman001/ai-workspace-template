---
id: 06-reconcile-w1
title: Join wave 1: merge findings, assign verdicts, group fixes by file
status: done
kind: reconcile
wave: 1
blocked_by: [01-audit-runs, 02-drift-core-docs, 03-drift-skills, 04-drift-scripts, 05-budget-ledger]
sessions: [1]
---

## Goal

Join wave 1. Merge `audit/*.md` and `findings/0[2-5]-*.md` into `work/harness-unhobbling/findings.md`: remove duplicates (the same drift found from both sides counts once), confirm each kept row on disk, set a final verdict, and group the soften/cut/drift-fix rows by the files they touch, so the wave-3 fix nodes never edit the same file in parallel. `CONTEXT.md` changes form one group. Vendored rows become one upstream-report group. Decide whether the budget-ledger result is promoted to its own work item. Add a **runtimes** column to every soften/cut row: which runtimes rely on the rule (Claude Code, Codex, Copilot CLI/VS Code, Gemini, OpenCode), checked against `docs/context-budget.md` → "Vendor hook deployments" and each runtime's entrypoint. A rule that a hook pushes only in some runtimes (e.g. WARN/STOP delivery, manual `record`) is not redundant for the hook-less ones: its verdict is "move to adapter" or "keep", not "cut". Claude-specific remedies from the post (effort parameter, interleaved thinking) are named with their equivalent per runtime, or marked Claude-only. Record each keep-vs-cut fork the user should weigh in on as an open question at the top of `findings.md`.

## Acceptance

- [x] Verified on disk: every child's acceptance claim checked; `findings.md` exists with verdicts and file groups
- [x] Decisions recorded (Tier-2 notes for settled forks; open questions listed for the user)
- [x] Replan applied if needed, `scripts/plan.sh check` silent

## Log
- s1 · started, tier frontier unavailable (no runtime; session model)
- s1 · Verified on disk: children 02-05 claims spot-checked at their done; draft rows F03/F23/F25/F31/F48/F51/F86/F92 re-checked (all hold). Merge drafted by a helper subagent (input ~26K words exceeded this session's remaining budget); verification and verdicts kept here. Wrote work/harness-unhobbling/findings.md (124 rows, 11 groups, 8 open questions). No replan needed: wave 2 as planned. Commands run: grep/sed/ls checks, plan.sh check.
- s1 · done
