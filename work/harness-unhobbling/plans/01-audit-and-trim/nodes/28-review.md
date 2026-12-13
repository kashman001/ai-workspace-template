---
id: 28-review
title: Run code-review on the work since f8e3e64; fix the findings
status: done
kind: work
wave: 7
blocked_by: [27-reconcile-w6]
sessions: [7]
---

## Goal

Run code-review (`skills/code-review/SKILL.md`) on the plan's whole change: `origin/main` since base `f8e3e64`, restricted to this plan's merged PRs (branches `fix/hu-*`). Spec: `work/harness-unhobbling/findings.md` (verdicts + User answers) and `decisions.md`. Fix the blockers in one PR; fix or log each suggestion.

## Acceptance

- [x] Review run
- [x] Every blocker fixed, each suggestion fixed or logged
- [x] `scripts/run-checks.sh` passes (55/56; check-dependencies fails on host: no gitleaks, no core.hooksPath)

## Log
- s7 · started, tier standard
- s7: two-axis review (standards + spec subagents) over f8e3e64..origin/main minus #91. Spec blockers: mcp-setup.md stale pre-stage sentence (F92); code-review patch named #1594 → `none filed`. Standards bug: interactive successor told the silence kill → fixed in session-loop.sh (L140, tests P4i–P4k, P4j seen failing without fix). Also fixed: rollover archive two-vs-three blocks, check-drift `≥?` regex (C-locale miss did not reproduce on macOS), explainer:190, wraps, workspace-structure bootstrap note. Logged: L138 (START HERE heading check), L139 (doc-review isolation). Judgement calls left: why sweep depth, ops-knowledge dates, check-drift class 7/8 duplication. PR #107 (fix/hu-review).
- s7 · done
