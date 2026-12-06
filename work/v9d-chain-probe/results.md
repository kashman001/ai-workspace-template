# V9d results

## Run 1 — Codex (v0.169.0, model gpt-6.1-terra low) — 2026-12-05 — FAIL

The loop itself works: the supervisor started #1, logged `verdict=staged seq=1 successor=2`,
then started #2 (2 of 2). Each session registered, measured exact counts, wrote its ledger
block and staged its successor with `--emit`.

**Blocking defect: the Stop hook's SIGTERM kills the wrong process.** Each session's record
holds a pid that is not the Codex TUI the supervisor waits on:

| session | registered pid | TUI pid (child of supervisor 41649) | after Stop hook |
|---|---|---|---|
| #1 | 41943 | 41927 | 41943 gone; TUI shows "Automatic reconnect could not restore this session … timed out connecting to the server" and stays open |
| #2 | 71781 | 71771 | 71781 gone; TUI stays open |

Inference (41943/71781 were gone before they could be inspected): Codex 0.169's TUI runs
the agent through a separate app-server process, and the pid resolution picks that process.
SIGTERM kills the backend, the TUI survives, and the chain advances only when a person closes
the window (#1 → #2 happened after the user pressed Ctrl+C).

**Other findings**
- First run only: the user approved `context-budget.sh register --project …` once, and the
  `launch-next-session.sh … --check` / `--emit` prefixes ("always"). Session #2 needed none.
- Exported `CONTEXT_DUMB_ZONE_*` thresholds did not reach the session (`threshold=150000`);
  the sessions rolled over only because the probe launcher says to.
- Inside Codex's sandbox `context-budget.sh supervised` reports the live supervisor
  (pid 41649) "not alive" (exit 2, ambiguous); `--check` still detected it
  (`supervised_stage_only`), so staging was unaffected. Session #2's agent concluded
  "automatic startup is uncertain" from it.
- Session #1 first `register` failed (`could not write … session-state.json — not bound`)
  until the approved re-run succeeded — sandbox write denial, presumably.

**Verdict:** Codex unattended chains are NOT supported as shipped. Keep the support matrix
at unverified/failing; PR #75 wording "supported by design, not yet verified live" stands
(arguably should say the probe failed).

## Run 2 — Copilot CLI

Not run yet.

## Run 1b — Codex re-run on fix/runtime-pid-outermost — 2026-12-05

- Fix 7c5a790 (registry pid) held: session #3 recorded pid 73671 = the TUI, parent = supervisor 73539.
- Still hung ("Reconnecting to server"): the turn-end kill is `kill -TERM $PPID` in
  `budget_hook_exit`, not the registry pid. Fixed in b9e9198 (test X4n). Session #4 is the live check.
- No approvals needed this run (the "always" approvals from run 1 persisted).
- OPEN: inside the codex sandbox `context-budget.sh supervised` says the live supervisor is
  "not alive" (exit 2, ambiguous), while `launch-next-session.sh --check` detects it
  (`supervised_stage_only`). The agent then reports "automatic startup is uncertain".
  Staging is unaffected, but the two liveness checks disagree — investigate which probe
  (`ps`/`kill -0`) the sandbox blocks, and align `supervised` with `--check`.

### Run 1b verdict (session #4) — turn-end kill PASS

- Session #4 ended by itself (user confirmed: no Ctrl+C) at 59s, `rc=143`: the turn-end SIGTERM
  from b9e9198 reached the TUI. #4 staged #5 cleanly (seq/staged/predecessor/by legs all passed).
- Supervisor then logged `broken reason=staged_invalid leg=lifetime elapsed=59s min=60s` — an
  artifact of the trivial probe session (default `SESSION_LOOP_MIN_LIFETIME=60`). Re-runs: pass
  `--min-lifetime 0`.
- New: the killed TUI left the terminal in mouse-reporting/raw mode (keys echo on mouse move).
  Fixed in session-loop.sh — restore the terminal after each child exits (not hermetically
  testable: the suite has no tty; confirm on the next live run).
- Sandbox liveness (OPEN item above) — RESOLVED: not two probes disagreeing. `--check` calls the
  same `supervised`; it saw exit 0 only because its "always"-approved prefix runs outside the
  sandbox. Inside the seatbelt, `kill -0` gets EPERM and `/bin/ps` cannot exec, so no probe can
  work. Exit 2 (stage) is right; the message now says "exists but cannot be checked from here"
  instead of "not alive" (test T20g).
- Thresholds not reaching sessions — RESOLVED: session-loop.sh sourced the global
  context-budget.env (`CONTEXT_DUMB_ZONE_TOKENS=150000`) over the exported value before every
  child inherited it. Now captures/restores explicit env like context-budget.sh (test V2h).
  launch-next-session.sh has the same pattern for these two vars (unsupervised path) — not changed.

**Verdict:** Codex supervised chain works hands-off once hooks are trusted and the first-run
command approvals are granted ("always"). Support matrix: codex → supervised, verified live.

## Run 2 — Copilot CLI (session #13 of context-decay, 2026-12-05)

**False start (session #5):** `--reset-cap --reopen` left run 1b's staged codex command in
place; the supervisor runs a staged command as-is and only uses `--runtime` when it bootstraps
from nothing staged, so `--runtime copilot-cli` launched codex. The user stopped it with Ctrl-C (log:
`broken reason=no_own_measurement seq=5`). The record was clean afterwards (`staged: null`).
Gap: `--runtime` is silently ignored when a command is already staged — OPEN, not fixed.

**Real run (sessions #6 → #7):** `copilot -i …` (pid tree checked: node → copilot).
- Log: #6 `ended rc=0` → `verdict=staged seq=6 successor=7` → #7 `ended rc=0` →
  `verdict=staged seq=7 successor=8` → `verdict=cap used=2 cap=2`. No `broken`.
- Both sessions registered `runtime=copilot-cli`; ledger rows carry `threshold=2000` — the
  s12 env fix confirmed live.
- Turn-end kill: user confirmed both windows closed on their own (no key, no `/exit`).
- Terminal clean afterwards (user confirmed) — the s12 terminal-restore fix confirmed live.
- **Attended, not hands-off:** 18 permission prompts, every one approved by the user (12 in #6,
  6 in #7; transcripts `~/.copilot/session-state/{89e70012…,d235cefb…}/events.jsonl`,
  `permission.requested` events). All were workspace scripts (`context-budget.sh check|record|
  supervised`, `launch-next-session.sh --check|--emit`, `check-ledger.py`), some chained with
  `git status`/`grep`, plus one file write. 16 were answered "Yes" (once); 2 were "Yes, and
  don't ask again … in this repo" (`approved-for-location`: `write` and `scripts/check-ledger.py`),
  saved to `~/.copilot/permissions-config.json`. #7 re-asked only commands approved once.
  So Copilot approvals DO persist per repo when saved — the same shape as codex "always".
  The launcher passes no permission flags (`launch-next-session.sh:401`, `copilot -i "$PROMPT"`).
- Allow-list probe (`copilot -p`, non-interactive): `--allow-tool 'shell(scripts/inbox.sh:*)'`
  ran the script; without it the request was denied. A chained
  `scripts/inbox.sh … && git status … && grep …; true` ran with no prompt (read-only parts
  need no rule).

**Verdict:** Copilot CLI supervised chain mechanics PASS (staging, registration, thresholds,
turn-end kill, terminal restore). Like codex, the first run needs command approvals; answering
"don't ask again in this repo" makes them persist. Allow-list in the launcher: decision open.

**Fix (branch `fix/copilot-allow-workspace-scripts`, user's call):** the launcher now starts
Copilot with `--allow-tool shell(scripts/<name>:*)` for each executable file in `scripts/`
(Copilot rules cannot glob: `shell(scripts/*:*)` was denied in a `copilot -p` probe). Rules
last for that run only; nothing is saved to `~/.copilot`. Tests P5b–P5d. Live `copilot -p`
with the generated 31 rules ran context-budget.sh, board.sh and check-ledger.py unprompted.
File writes still prompt. Run 3 (live chain with the fix) not yet done.

**Workspace-wide (user's call):** `.github/hooks/workspace-scripts.json` →
`scripts/hooks/copilot-allow-workspace-scripts.sh`, a preToolUse hook answering
`{"permissionDecision":"allow"}` for one lone call to an executable `scripts/<name>`
(optional `2>&1`); silent otherwise. Probe: hook allow → `copilot -p` ran `scripts/plan.sh`;
control without the hook → denied; a `; touch …` chain → denied, file not created.
Tests: `scripts/tests/test-copilot-allow-hook.sh` (22). run-checks 49/49.

## Run 3 — Copilot CLI with the approval fixes (session #14 of context-decay, 2026-12-05)

Setup: #8 was a pre-fix staged command (`copilot -i …`, no `--allow-tool`), so it tested the
preToolUse hook alone; #9 was staged by the fixed launcher (`ps`: one `--allow-tool` with a
`shell(scripts/<name>:*)` rule per script), so it tested hook + rules.
- Log: #8 `ended rc=0` → `verdict=staged seq=8 successor=9` → #9 `ended rc=0` →
  `verdict=staged seq=9 successor=10` → `verdict=cap used=2 cap=2`. No `broken`.
- **5 prompts (run 2: 18)**, all answered with a plain "Yes": 4 in #8, 1 in #9
  (transcripts `~/.copilot/session-state/{0cf1d56d…,e384cf3a…}/events.jsonl`). No file-write prompt.
- Every prompt was a compound command written by the rollover skill:
  #8 — `context-budget.sh record … && git status --short && grep …`;
  `context-budget.sh supervised …; printf 'supervised_exit=%s\n' "$?"`;
  `launch-next-session.sh --check && scripts/check-ledger.py …`;
  `context-budget.sh record …; rc=$?; [ … ] || exit "$rc"; launch-next-session.sh --emit …`.
  #9 — `launch-next-session.sh --check; printf 'rc=%s\n' "$?"`.
- No lone script call prompted in either session (#8: the hook; #9: hook and/or rules — the
  transcript does not say which answered). #9 also ran `scripts/session-loop.sh --help 2>&1 |
  head -80` unprompted, so the rules cover a script piped into a read-only command; the
  `printf … "$?"` tail is what still asks.

**Verdict:** PASS, nearly hands-off — 1 prompt per session with the fixed launcher. The rest
come from compound commands in the skill text. Options (user's call): have the skill issue
single commands, or let the hook allow chains made only of workspace scripts plus read-only
builtins.

**After run 3 (branch `fix/copilot-allow-exit-printf`, 463161e):** `copilot -p` probes (v1.0.121,
macOS) with the launcher's rules: `script && script` and `script && git status && grep` ran
unasked; `script; printf … "$?"` was denied until `shell(printf)` was added; the
`rc=$?; [ … ] || exit "$rc"` chain was denied only for `exit` (the request lists it alone) until
`shell(exit)` was added. `echo x > file` and `script > file` ran unasked with no rule, so a
printf rule adds no write ability. Launcher now appends both rules (test P5e; green on macOS
and ubuntu 24.04/26.04). Hand-started Copilot sessions (hook only) still prompt on any chain.
Not yet seen live in a chain.
