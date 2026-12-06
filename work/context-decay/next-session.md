> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s14): V9d run 3, then finish PR #75.**
Run 2 (Copilot CLI) passed but was attended (18 approvals). s13 shipped two fixes on local
main (`ef460ff`): the launcher's per-script `--allow-tool` rules, and the
`.github/hooks/workspace-scripts.json` preToolUse hook. Run 3 checks live that a Copilot
chain now runs with no (or almost no) prompts.

1. **Run 3 (user at a terminal).** The probe record already stages #8 as a pre-fix
   `copilot -i` command with NO `--allow-tool` (staged by run-2 #7; it overrides `--runtime`).
   Keep it: #8 then tests the preToolUse hook alone, and #9 (staged by the fixed launcher)
   tests hook + rules. Verify with `jq '.staged' work/v9d-chain-probe/session-state.json`. Hand the user the
   runbook "Run 2" commands (`work/v9d-chain-probe/runbook.md`) — the `export` line, then
   `--reset-cap --reopen`, then `--min-lifetime 0`. Confirm the children are `copilot -i …`
   (`ps -g <pgid>`; #9 should carry `--allow-tool`). Afterwards count prompts from the transcripts:
   `jq -c 'select(.type=="permission.requested")|.data.permissionRequest.fullCommandText // .data.permissionRequest.kind' ~/.copilot/session-state/<id>/events.jsonl`.
   Ask the user to answer any prompt with plain "Yes" (not "don't ask again"), so the count is honest.
   Record in `work/v9d-chain-probe/results.md` ("Run 3"); adjust the support-matrix sentence in
   `docs/context-budget.md` (search "copilot-cli — supervised") to match.
2. **PR #75** (branch `docs/context-budget-explainer`, `db999a1` unpushed): set comment-12
   rows (Codex: verified; Copilot CLI: verified, with the run-3 prompt result), push the
   PR branch, reply to all 12 Sourcery comments
   (`gh api repos/kashman001/ai-workspace-template/pulls/75/comments`; (8) phone labels: reply only).
   Tell the user the PR also carries 5 work-item commits from main.
3. Then ask once: retire the claude.ai artifact + `context-decay-explainer.html`, or keep them in sync?

**No human in the loop:** step 1 needs the user. Without one, do the PR #75 prep (rows +
reply drafts in `work/context-decay/pr75-replies.md`), commit, and stop with run 3 open.

**Watch mode** (background): rollover-cost verdict in `savings-validation-2026-09-10.md`;
pursue or close is pending. Don't start it unasked.

## Read these, in order

1. This file.
2. `work/v9d-chain-probe/runbook.md`; `results.md` sections "Run 2" onward.
3. TOP block of `handoff.md` (session #13).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth on this machine — settled dead ends (`docs/operational-knowledge.md`).
- Turn-1/standing-context trims — declined by user 2026-08-07.
- Security/PII audit — done session #6.
- Copilot permission design — settled s13 (decisions.md): no repo setting exists for command
  allow-lists; `--allow-tool` cannot glob; preToolUse `allow` works (probed). Don't re-probe.
- Explainer Codex/Copilot CLI "unattended chains supported" wording — the user kept it.

## Open items

1. `session-loop.sh` silently ignores `--runtime` when a command is already staged (bootstrap
   only). Not fixed; raise with the user after run 3.
2. `launch-next-session.sh` clobbers exported `CONTEXT_DUMB_ZONE_*` on the unsupervised path
   (s12 pattern). Not changed.
3. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
4. Gemini live-response verification — needs a user `GEMINI_API_KEY`.
5. Push of main is the user's call (local main is 16 ahead of origin).

## State snapshot

Branch `main` (local, includes merged `fix/copilot-allow-workspace-scripts`), clean tree.
No probe supervisor running; v9d-chain-probe record at cap (2 of 2), `staged` = #8, a
pre-fix copilot command (see Mission step 1). `ROLLOVER_RELAUNCH=manual`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE: change your work to match it, and the next launcher you write.
3. Mission step 1: check the probe record's `staged`, then hand the user the run-3 commands.
