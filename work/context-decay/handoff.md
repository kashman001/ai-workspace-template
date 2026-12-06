<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 17 (2026-12-06) (session #17: threshold=2000 leak diagnosed; VS Code User-settings rules confirmed live; setup-vscode-rules.py shipped; 9 commits undelivered)

**Summary.** User chose to push `deliver/main-s16` and open the PR themselves (not done in-session). run-checks re-run green (50/50, then 51/51 after the new suite). VS Code live test (Autopilot off, fresh chat): `scripts/plan.sh status …; printf 'rc=%s\n' "$?"` ran with NO prompt with the rules in User settings — doc noted (f7c5d92; caveat: plain always-allow entries also present). threshold=2000 root cause: the VS Code app process itself carried `CONTEXT_DUMB_ZONE_TOKENS=2000/WARN=1000` — launched via `code .` from an iTerm shell that had run the V9d runbook's `export` line; no script bug. Runbook now sets them per command (f9e6286). Built test-first `scripts/setup-vscode-rules.py` + setup.sh y/N step + `test-setup-vscode-rules.sh` (26 cases, red before) + instantiation T8 (279cf5a). User ran it on their machine: 1 rule added, dry-run now up to date.

**Decisions.** decisions.md s17 entry (setup asks y/N; rejected always-add, hint-only).

**Current state.** main 9 ahead of origin (fda7597 … 279cf5a + this rollover commit); nothing pushed. User's VS Code still running with the leaked 2000/1000 env until they Cmd+Q and reopen.

**Open questions.** (1) Did the user push + open the PR? (2) Has VS Code been restarted?

**Suggested skills.** `diagnosing-bugs` / `tdd` for the freshness-gate false positive.

Inbox: none closed

Learnings:
- An `export` in a runbook leaks into every app later started from that shell (`code .`) — set probe env per command.
- The interactive "y" path of setup.sh's VS Code step has no automated test (needs a tty).

# Session Handoff — 16 (2026-12-05) (session #16: hand-started Copilot gap closed — CLI wrapper, VS Code rules documented; 4 commits undelivered)

**Summary.** Brainstormed the hand-started Copilot chain-prompt gap with the user. A Fable subagent probe showed Copilot CLI 1.0.121 has no repo-level allow setting, and a preToolUse hook `allow` approves a WHOLE chain (no per-part check) — so widening the hook was rejected. Shipped (1f15ce0): `scripts/copilot.sh` hand-start wrapper; rules moved to `scripts/lib/copilot-rules.sh` (shared with `launch-next-session.sh`; the wrapper gets no rule); `.vscode/settings.json` `chat.tools.terminal.autoApprove` block (one anchored regex per script + printf/exit); `scripts/tests/test-copilot-wrapper.sh` (W1-W4, V1-V3, keeps the block in sync with scripts/), launcher P5f, `test-emit-mode.sh` fixture copies the lib; `docs/context-budget.md` stale Copilot lines fixed + support matrix; backlog L41 (archived, resolved). Live: a `script; printf "$?"` chain ran under the wrapper via `copilot -p`, denied under plain `copilot -p`. User's VS Code live check: workspace rules IGNORED (both parts prompted) — 7b63da8 relabels the block as a reference copy (user chose documenting over removing). At the user's request the block was merged into their VS Code User settings (backup `settings.json.bak-s16`); not yet re-tested live. run-checks: 49/50 then the one failure (emit-mode fixture) fixed and that suite re-run green; full suite not re-run after.

**Decisions.** decisions.md s16 entry (wrapper + VS Code rules; hook widening rejected; document not remove).

**Current state.** Local main 4 ahead of origin (fda7597, 6bb6818, 1f15ce0, 7b63da8) + this rollover commit. Push of `main:deliver/main-s16` was DENIED by the permission classifier — nothing pushed; the user was asked to approve or run it. Supervisor live → staged.

**Open questions.** (1) Push + PR approval (user). (2) The user's VS Code test session measured against threshold=2000 (V9d's probe value) and started an unprompted rollover; it refused correctly (`supervised_stage_only`) but wrote a `rollover start` ledger row — find where VS Code gets `CONTEXT_DUMB_ZONE_*`=2000 (env leak from V9d?).

**Suggested skills.** none special.

Inbox: none closed

Learnings:
- Copilot preToolUse hook `allow` bypasses per-part chain checks entirely (probe s16).
- VS Code ignores `chat.tools.terminal.autoApprove` in workspace settings; "always allow" saves plain prefix rules to User settings.
