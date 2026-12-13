---
id: 14-reconcile-w3
title: Join wave 3
status: done
kind: reconcile
wave: 3
blocked_by: [09-g1-context-md, 10-g4-scripts, 11-g5-context-budget-doc, 12-g3b-workspace-skills, 13-gv-vendored-local]
sessions: [5]
---

## Goal

Join wave 3. For each work node: verify its claims on disk (open the PR diff with `gh pr diff`, run the checks it names). Confirm the user has merged the wave's PRs; if any is unmerged, ask the user in the launcher (the next wave branches off `origin/main` and needs them). Apply the backlog-card updates the nodes listed, one at a time (`CONTEXT.md` → Template Backlog). Record decisions; replan within authority. Pass G4's final step-6 behaviour and G5's canonical session-floor figure to the wave-4 nodes (their Goals point at the Logs).

## Acceptance

- [x] Verified on disk (PR diffs read, checks re-run), and the wave's PRs merged
- [x] Decisions recorded, backlog cards applied
- [x] Replan applied if any, `scripts/plan.sh check` silent

## Log
- s5 · started, tier frontier
- s5 · A19c re-run alone on a clean origin/main worktree: test-session-loop-vscode 116 pass / 0 fail → wave-3 A19c failures were contention between concurrent suites, not a regression. check-dependencies stays a host failure (no gitleaks/hooksPath); CI secret-scan passed on every wave-3 PR.
- s5 · G4↔G5 silence rule: #94's doc gates the silent page + kill to hands-off with fallbacks 0, matching #96's FINAL; only the variable name differs (`TF_SESSION_KILL_AFTER`), already carried in node 26's Goal.
- s5 · wave-4 handoffs already in node Goals: G4 FINAL step 6 → 16; G5 floor (~55K, context-budget.md "## Thresholds" → "Session floor") → 18, 19.
- s5 · all five wave-3 PRs merged: #92–#95 (s4), #96 merged s5 at 3678d04 after required checks passed. Worktrees and worktree-agent-* branches removed.
- s5 · backlog: L96 note handed to node 26 (backlog edits land on main; docs-accuracy covers the backlog). No other cards listed by 09–13. No new decisions; no replan. Plan note for this node resolved and removed.
- s5 · done
