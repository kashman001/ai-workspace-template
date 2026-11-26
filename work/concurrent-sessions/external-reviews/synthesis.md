# External review synthesis — research.md (session 4, 2026-11-15)

Reviewers (read-only, same brief `prompt.md`): Codex CLI (default model, gpt-5.6-terra),
Copilot CLI `gpt-6.1-terra`, Copilot CLI `gemini-3.8-flash` (newest Gemini this account
can use: `gemini-4-*` refused as "not available"; Gemini CLI's Google login is dead,
see docs/operational-knowledge.md). Raw reports beside this file.

All three: **sound with changes**. None proposed dropping the inbox.

## Findings, with the orchestrator's check

| # | Finding | Raised by | Checked |
|---|---|---|---|
| 1 | Closing only `filled` is not enough: under a live supervisor a helper can also `--takeover` a live child, or `adopted` a crashed one. Gate every ownership change while a supervisor is live, unless the env pair matches. | all three | Confirmed: `scripts/context-budget.sh:866` (takeover), `:880` (adopted when owner dead) |
| 2 | "Consumed" at session start loses a steer if the session then crashes or defers it. Mark done only once acted on (or add a claimed state). | Codex, GPT | Design gap, `research.md:81-83` |
| 3 | Entry ids collide (same helper, same second); free text can fake a header or a `consumed` line. | Codex, GPT | Confirmed: id = UTC second + 8 chars, `research.md:78` |
| 4 | The guard is advisory on most runtimes and does not cover shell writes; say so, don't claim "writes only inbox". | all three | Agrees with `research.md` D |
| 5 | Read point: the hook's auto-register discards output, and launchers say "skip register if the hook bound you", so the `register` line can be missed. Put the inbox read in the bootstrap prompt / First actions unconditionally. | GPT | Confirmed: `scripts/hooks/context-budget-hook.sh:139-141` (`>/dev/null`); `next-session.md` step 1 |
| 6 | No rule for a steer vs the launcher's plan: say unread steers override `next-session.md`. | Gemini | Design gap |
| 7 | `inbox.md.lock` is not git-ignored; a stray lock would also move the stall fingerprint. | Gemini | Confirmed: `.gitignore:36-37` ignores only `session-state.json.lock/` |
| 8 | Stall guard: excluding the inbox is right; a session that only consumes a steer then counts as a stall — decide whether that is intended. | Codex, GPT | Design note |
| 9 | Helpers in a worktree review stale code; tell them to read the main checkout. | Gemini | Plausible |
| 10 | Commit race: an append after the owner's `git add` misses the commit; accept a dirty tail. | GPT | Plausible |

## Runtime-table corrections (reported by Copilot models from Copilot CLI's own docs; not probed here)

- Copilot CLI has `preToolUse` (can deny), `postToolUse`, `userPromptSubmitted`, `agentStop`.
  `sessionStart` is only what this repo wires, so mid-session surfacing and a pre-write
  deny are possible on Copilot CLI.
- Copilot CLI also loads Claude-style hooks, so a "Claude" `PreToolUse` hook may cover it too.
- Codex: table row confirmed against repo wiring; pre-write deny still unknown.

## Simpler alternative (Gemini)

An inbox **directory**: each helper writes one new file `work/<item>/inbox/<id>.md`
(write to tmp + `mv`); the owner moves handled ones to `inbox/done/`. No lock, no
parser, no id collisions or fake lines (#3, #7 vanish), and appends never race a rewrite.
