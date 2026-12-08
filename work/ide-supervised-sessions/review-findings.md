# PR #86 review findings (s2) — to fix on deliver/main-s02

Two independent reviewers (code/standards; spec), 2026-12-07. Sourcery skipped (review limit).
CI green at 53de20e. Each item verified on the code by s2 unless marked.

**s3: all fixed on deliver/main-s02 (1065274..828f060), pushed, CI green.** Items 1–3, 5, 7 test-first;
4 and 6 docs/comments; 8 closed — CI run-checks runs the full tier on ubuntu-latest.
Open residual (item 3): a bound chat can still write IDE_SESSION_APPROVE=all into the env file.

## Important
1. **Auto-approve rule for the driver is a bypass** (verified). Commit 53de20e added
   `scripts/vscode-chat-session.sh` to `.vscode/settings.json` autoApprove; also allowed by
   `copilot-allow-workspace-scripts.sh` and `copilot_allow_rules`. Any chat can start a driver
   → a new chat bound to an item with IDE_SESSION_APPROVE=all runs unprompted; its start-up
   cleanup also wipes a running driver's markers. Fix: add it to `copilot_no_rule`
   (scripts/lib/copilot-rules.sh), drop the settings line, make V1 in test-copilot-wrapper.sh
   pass that way, and make copilot-allow-workspace-scripts.sh honour copilot_no_rule (check).
2. **Leftover driver wipes a newer driver's markers** (verified). vscode-chat-session.sh:107-115
   bind loop never checks the supervisor; cleanup (:74) deletes markers by name. Ctrl-C before
   bind + restart within START_TIMEOUT → new session ends idle/no_start. Fix: supervisor check
   in the bind loop; cleanup deletes only markers carrying this driver's nonce. Add a test
   (kill supervisor before bind, start a second driver).
3. **Opt-in read by sourcing an agent-editable file** (verified sourcing). ide-session-pretool-hook.sh
   sources work/<p>/context-budget.env on every tool call: a bound chat can add
   IDE_SESSION_APPROVE=all, or code that then runs outside approval. Fix: parse with grep, not
   `.`; consider whether the opt-in should live elsewhere.
4. **Docs stale**: docs/context-budget.md ~:696 and ~:1033 say live L1/L2 pending; it passed
   (L2 interactive + hands-off; feasibility.md "Live acceptance").
## Nits
5. Approval outlives a SIGKILLed driver: pretool hook trusts any bound.json; check expect.json
   exists and driver_pid alive. Narrow bind/cleanup race leaves bound.json with no driver.
6. session-loop.sh runs the driver `eval & wait` (beyond design §4.1 "one guard"); no Tier-2
   note in decisions.md; comment at session-loop.sh ~:305 "Ctrl-C reaches the child" now wrong.
7. Weak tests: A26e/A26f use `IDE_SESSION_APPROVE=` (empty) so the hook's unset is untested;
   A12c runs before bind; A15 can't catch a hook ignoring session id; A24 checks the wrong path;
   A13 checks launch.predecessor not staged.by.
8. A25 Docker Linux run not done (CI run-checks covers Linux — confirm and close).
