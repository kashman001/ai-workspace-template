# V9d runbook — live supervised chain on Codex and Copilot CLI

Run in a normal terminal (needs a tty), from the workspace root.

## Run 1 — Codex
```sh
cd ~/Developer/experiments/ai-workspace-template
export CONTEXT_DUMB_ZONE_WARN_TOKENS=1000 CONTEXT_DUMB_ZONE_TOKENS=2000
scripts/session-loop.sh v9d-chain-probe --runtime codex --max-sessions 2 --reset-cap   # resets the budget and EXITS
scripts/session-loop.sh v9d-chain-probe --runtime codex --max-sessions 2   # the real run
```
- If Codex asks to trust the workspace hooks: approve. If it asks to approve a
  command: approve (note it — that is "attended", see results).
- Do not type into the agent otherwise.

## Run 2 — Copilot CLI
```sh
scripts/session-loop.sh v9d-chain-probe --runtime copilot-cli --max-sessions 2 --reset-cap --reopen   # resets and exits
scripts/session-loop.sh v9d-chain-probe --runtime copilot-cli --max-sessions 2 --min-lifetime 0   # the real run (probe sessions are <60s)
```
(same exports still set). Folder must be in `~/.copilot/config.json`
trustedFolders (`scripts/setup.sh` adds it).

## PASS
`.session-loop.log` shows `verdict=staged` (session 1 → 2) and then
`verdict=cap`, with no `broken`. Paste the output of:
```sh
tail -20 work/v9d-chain-probe/.session-loop.log
grep -E '"runtime":"(codex|copilot-cli)"' .context-budget/context-ledger.jsonl | tail -4
```
