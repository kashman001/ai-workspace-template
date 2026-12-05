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
- Not hands-off: the user approved `context-budget.sh register --project …` once, and the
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
