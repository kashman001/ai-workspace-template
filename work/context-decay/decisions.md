# Decisions — context-decay

## 2026-08-07 — Rollover option capture: approval mode only, never model
**Chose:** `capture-rollover-options.sh` mechanically captures only `ROLLOVER_OPT_APPROVAL` (from the claude transcript's last recorded `permissionMode`); `ROLLOVER_OPT_MODEL`/`ROLLOVER_OPT_EXTRA` stay hand-set and are preserved across re-captures.
**Because:** the transcript's model id can't be distinguished from "the runtime default at the time", so auto-pinning it would silently opt successors out of default-model upgrades; approval mode has no such ambiguity — the recorded `permissionMode` IS the session's live mode.
**Rejected:** capturing model from assistant `message.model` — ambiguity above; capturing nothing and keeping step 6 knowledge-only — sessions rarely know their own launch flags, which is exactly why inheritance silently failed (a background auto-mode session's successors launched in default mode).
**Blast radius:** `scripts/capture-rollover-options.sh` (new), `skills/session-rollover/SKILL.md` step 6, `docs/context-budget.md` option-inheritance + Quickstart.
**Promote?:** no

## 2026-08-07 — Phase snapshots are computed post-hoc, not captured live
**Chose:** the three-snapshot protocol (S1 session-start prediction / S2 post-first-message / S3 post-workload) is implemented as transcript analysis (`context-inspect.sh --phases`) plus a headless driver (`context-experiment.sh`), not as a snapshot-taking daemon or hook.
**Because:** every assistant turn already carries an exact context total in the transcript's usage envelope — snapshots need marking, not taking; and S1 *cannot* be exact (no API call exists before the first message), so it is honestly a disk-side prediction whose delta vs S2 is itself a finding.
**Rejected:** live snapshot hooks per phase — duplicates what the transcript records, adds standing hook cost to every session.
**Blast radius:** `scripts/context-inspect.sh` (`--phases`), `scripts/context-experiment.sh` (new), `docs/context-budget.md` Quickstart — agent.
**Promote?:** no

## 2026-07-22 — Threshold env file name/location
**Chose:** new checked-in root file `context-budget.env`, sourced by `context-budget.sh`.
**Because:** this workspace has no checked-in env file (`.env` is gitignored and reserved for secrets); thresholds are non-secret and must ship with the template, raised in one place.
**Rejected:** putting the vars in `.env.example` — values wouldn't be live without user copying; reusing the spec's `insight-environments.env` — origin-workspace name, meaningless here.
**Blast radius:** `context-budget.env`, `scripts/context-budget.sh`, `docs/context-budget.md`, `docs/workspace-structure.md`, `CONTEXT.md`.
**Promote?:** no

## 2026-07-22 — Hook wiring placement
**Chose:** live hook block in gitignored `.claude/settings.json`; the same block shipped in tracked `.claude/settings.json.example`.
**Because:** this template gitignores `.claude/settings.json`; the spec's rule for that case is example-file + local copy, and downloaders opt in by copying.
**Rejected:** tracking `.claude/settings.json` — would flip the template's existing gitignore decision, out of scope.
**Blast radius:** `.claude/settings.json`, `.claude/settings.json.example`, `docs/context-budget.md`.
**Promote?:** no

## 2026-07-22 — Ledger path stays `work/context-decay/`
**Chose:** keep the spec's ledger path `work/context-decay/context-ledger.jsonl`.
**Because:** the ledger is this project's research data (D9); the path is one variable (`LEDGER`) in `context-budget.sh`, documented as adaptable.
**Rejected:** a neutral `.context-budget/` location — gitignored state dir would hide research data; a generic `work/context-budget/` — invents a work dir for a non-project.
**Blast radius:** `scripts/context-budget.sh` (`LEDGER`), `docs/context-budget.md`.
**Promote?:** no

## 2026-07-22 — Checkpoint clauses in onboard-repo + rlm only
**Chose:** add the measured-checkpoint clause to `onboard-repo` (per step/repo) and `rlm` (per loop phase); skip `checkpoint`/`decision-log`/`session-rollover`.
**Because:** the spec targets long-running/orchestrator skills; the other three are short boundary rituals and rollover already records at both ends.
**Rejected:** adding it to every skill — ceremony without long-running risk.
**Blast radius:** `skills/onboard-repo/SKILL.md`, `skills/rlm/SKILL.md`.
**Promote?:** no

## 2026-07-22 — M9 fix: `register` bypasses the session registry
**Chose:** `resolve_session()` skips the registry lookup only when the command is `register`, forcing fresh discovery; `check`/`record`/`watch` still trust the registry.
**Because:** `register`'s purpose is to (re)bind the current session; trusting the previous binding made every post-first session measure the prior session's transcript (observed live: false WARN at 146,794 tokens in a fresh session).
**Rejected:** deleting the registry file during session-rollover — fixes only rollover-initiated sessions, not `/clear` or plain new sessions; mtime-comparing registry artifact vs newest discovery — heuristic, and `register` has no legitimate use for a stale binding anyway.
**Blast radius:** `scripts/context-budget.sh` (one guard in `resolve_session`), backlog entry M9.
**Promote?:** no

## 2026-07-22 — Gemini exact counts via workspace-local telemetry
**Chose:** telemetry block in the *tracked workspace* `.gemini/settings.json` (`target: local`, `logPrompts: false`, outfile `.gemini/telemetry.log`, gitignored); adapter parses the last response's input tokens, accepting both `input_token_count` (documented api_response event) and `gen_ai.usage.input_tokens` (OTel semconv — the 0.46 log observed live uses `gen_ai.*` names); when the telemetry log has no response yet, estimate from the chat log, never from the telemetry file's size.
**Because:** workspace-level settings ship with the template so every clone gets exact Gemini counts with zero per-user setup; local-file target sends nothing off-machine; a real (auth-failed) run proved the wiring activates and revealed the semconv attribute names.
**Rejected:** user-level `~/.gemini/settings.json` — per-machine setup the template can't ship; parsing the cumulative `gemini_cli.token.usage` metric — measures lifetime total, not live context; bytes÷4 of the telemetry log as fallback — its size reflects telemetry volume, not context (observed: 223KB from one failed call).
**Blast radius:** `.gemini/settings.json`, `.gitignore`, `scripts/context-budget.sh` (gemini discover/measure), `docs/context-budget.md`, `CONTEXT.md` + `docs/recommended-tooling.md` (graphify-deletion guidance now preserves the file), `docs/workspace-structure.md`.
**Promote?:** no

## 2026-08-07 — Decline turn-1 context trims (options 1+2)
**Chose:** no trims — leave skill_listing descriptions and project CLAUDE.md as-is; `trim-estimates.md` stands as the record.
**Because:** user's bar is "unused AND no negative implications"; measurement showed no repo-side candidate meets it — workspace share of skill_listing is only ~307 tok (trigger-accuracy risk to cut), and every sizable CLAUDE.md section is load-bearing for non-Claude runtimes, template downloaders, or always-on behavioral rules. Combined saving (~0.7–1.45K of 43.9K turn-1) doesn't justify the downsides.
**Rejected:** CLAUDE.md moderate (~600–800 tok) and aggressive (~1,000–1,300 tok) link-out passes; workspace skill-description tightening (~100–150 tok); user-global cleanup (option 3, superpowers/hooks/user skills — deferred by user, not evaluated for action).
**Blast radius:** none (no files changed); closes mission steps 1–2 of session #4's launcher.
**Promote?:** no

## 2026-08-11 — rollover-prep.sh is a sibling script, not a context-budget.sh subcommand

Rollover-cost R1 (one-shot mechanical prep) shipped as `scripts/rollover-prep.sh`
calling context-budget.sh/capture-rollover-options.sh, rejecting a
`context-budget.sh rollover-prep` subcommand: that file is measurement-only
and already large; prep is orchestration, not measurement. Also: rotation
leaves handoff.md at ONE block pre-write (rejected: rotate-after-write —
would need a second call and re-introduce the agent-side splitting hazard).

## 2026-08-11 — Purge work email via full history rewrite

**What:** Removed `kashif.siddiqui@core42.ai` from all 12 affected commits with
`git filter-repo --email-callback` (→ `kashman001@users.noreply.github.com`) and
force-pushed; HEAD tree hash verified unchanged. Backup bundle:
`~/Developer/experiments/ai-workspace-template-pre-filter-backup.bundle`.
**Why:** Public repo tied to an employer via commit metadata; config-only fix
would leave the 12 existing commits exposed.
**Rejected:** noreply-config-only (stops recurrence but doesn't erase);
rewriting the personal yahoo email too (user explicitly accepted it as public).

## 2026-12-05 — explainer page follow-ups live in context-decay, not a new item (s7)
Decision: track the context-decay explainer artifact's follow-ups in this item. Rejected: a new `work/context-decay-explainer/` item — overhead for ~2 follow-ups, and the open chain-claim question is about this item's mechanism docs. Decided by the user.

## 2026-12-05 — explainer keeps "unattended chains supported" for Codex and Copilot CLI (s9)
Decision: leave the Codex and Copilot CLI cards' "Unattended chains supported" wording as published. It is inferred (session-loop.sh takes --runtime; both runtimes have end-of-turn SIGTERM hooks), with no recorded live chain on either. Rejected: softening to "supported by design, not yet run live"; verifying with a live `session-loop.sh --runtime codex` run. Decided by the user.

## 2026-12-05 — Copilot chains pre-approve workspace scripts (s13)
Decision: the launcher passes `--allow-tool shell(scripts/<name>:*)` for each executable in scripts/, and a committed preToolUse hook (`.github/hooks/workspace-scripts.json`) allows a lone `scripts/<name>` call in every Copilot CLI session in the workspace. Rejected: leaving Copilot chains attended (18 prompts in V9d run 2); `--allow-all-tools` (any command unprompted); seeding `~/.copilot/permissions-config.json` from setup.sh (per-machine, undocumented format). Decided by the user.

## 2026-12-05 — Copilot launcher also allows printf and exit (s14)
Decision: after V9d run 3 (5 prompts, all compound commands), the launcher appends `--allow-tool shell(printf) shell(exit)`. `copilot -p` probes showed Copilot splits chains and checks each part; with the script rules, only `printf` and `exit` parts were flagged. A printf rule adds no write ability: `echo x > file` and `script > file` already run unasked. Rejected: widening the preToolUse hook to parse chains (security-sensitive shell parsing in bash; hand-started sessions still prompt on chains — open); rewriting skill text to avoid printf (the agent invented the pattern, no skill text to change).

## 2026-12-05 — hand-started Copilot: a wrapper for the CLI, auto-approve rules for VS Code (s16)
Decision: `scripts/copilot.sh` starts Copilot CLI with the launcher's rules (shared via `scripts/lib/copilot-rules.sh`; the wrapper itself gets no rule), and `.vscode/settings.json` carries `chat.tools.terminal.autoApprove` rules — one anchored regex per workspace script plus printf/exit — kept in sync with scripts/ by a test. Live check (s16): VS Code ignores this key in workspace settings, so the block stays as a documented reference copy to paste into User settings — the user chose documenting over removing it. Both keep Copilot's own per-part chain check. A probe showed a preToolUse hook "allow" approves the WHOLE chain (no per-part check), so any hook parsing bug becomes a full bypass. Rejected: widening the hook to parse chains (that bypass risk; would reimplement Copilot's read-only list); a `scripts/` prefix regex in VS Code (would auto-run a script the agent just wrote); `COPILOT_ALLOW_ALL` / `defaultPermissionMode` (far broader, per user). No repo-level allow setting exists for Copilot CLI 1.0.121. Decided by the user.

## 2026-12-06 — VS Code auto-approve rules: setup offers them y/N (s17)
Decision: `scripts/setup-vscode-rules.py` adds the missing reference rules to VS Code User settings (text insertion keeps comments; never changes existing entries; backup first; `--dry-run`), and `scripts/setup.sh` offers it y/N in interactive runs only, printing a hint otherwise. Live check s17: with the rules in User settings, a `plan.sh …; printf …` chain ran unprompted. Rejected: always-add in setup (User settings cover every folder — a same-named `scripts/` file in another repo would be approved, silently, machine-wide for template users); hint-only. Decided by the user.

## 2026-12-06 — session-loop: `--runtime` over an existing stage is announced, not refused (s19)
Decision: when `--runtime` is given and a command is already staged, `session-loop.sh` logs one `--runtime <rt> ignored: session #N is already staged (command: …)` line and runs the staged command (L114). Rejected: refusing the start (a supervisor restart after a crash routinely re-passes `--runtime`; a refusal would stall an unattended chain overnight); restaging with the requested runtime (overrides the dying session's choice and makes the flag destructive). Decided by the agent, hands-off session.

## 2026-12-06 — L117/L118/L119 (s20)
Decision: a `.interactive`/`.hands-off` marker that overrides `--loop-mode` is announced, not refused — it is the human's override (rejected: refuse, or let the flag win). Required `.gitignore` rules: `setup.sh` appends, `check-workspace-structure.sh` verifies via `git check-ignore --no-index` on sample paths (user chose this over check-only / setup-only). `scripts/linux-suites.sh` stays a manual tool, out of `run-checks.sh` (rejected: gate — ~4 min/locale and needs Docker).

## 2026-12-06 — L120 `.gitattributes` and its check (s21)
Decision: `.gitattributes` pins `*.sh`, `*.py`, `*.mjs`, `scripts/git-hooks/*` to `eol=lf`; `check-workspace-structure.sh` fails on any tracked file starting with `#!` that no rule covers (finds by content, so an extensionless script is caught). One `awk` pass + one `git check-attr --stdin` keeps the check at ~0.17s. Rejected: `* text=auto` alone (normalizes in the repo but still checks scripts out CRLF on Windows); a blanket `* text eol=lf` (forces LF on every text file, including ones Windows users edit natively); a per-file `head`/`check-attr` loop (2.7s vs 0.15s); a `setup.sh` repair like L118 (the file ships with the template, no per-user state to repair). Decided by the agent, hands-off session.

## 2026-12-06 — Context thresholds raised to WARN 160K / STOP 200K (s23)
Decision: the shared pair in `context-budget.env` goes from 120K/150K to 160K/200K; the script fallbacks (`context-budget.sh`, `fleet.sh`) follow. 120K/150K stays the documented per-item override for Haiku-led sessions and for Claude Code with the 1M window off or behind a 200K gateway. Evidence (`threshold-research.md`): a 200-fact state-tracking probe scored Opus 5.5 20/20 at 50K–300K and Sonnet 5.5 20/20 at 150K/300K, while Haiku 5.5 slipped (19/20 at 150K, 14/20 at 300K). The old "STOP < ~200K auto-compact" bound lapsed: Claude Code 2.1.337 compacts 1M-window models near 367K. Sessions here start at 50–58K, leaving ~65K of work before the old WARN. Rejected: keep 120K/150K (safe, but more rollovers for no measured gain); go higher than 200K (the probe hit the ceiling with one sample per cell and was a static read, not an agent session; Codex reportedly compacts near 245K); more probing first (~$10–20 more, user declined). Decided by the user.
Promote?: done → TADR-0016

## 2026-12-06 — per-item WARN/STOP thresholds made real (PR #79 review)
Decision: `context-budget.sh` reads `CONTEXT_DUMB_ZONE_TOKENS` / `CONTEXT_DUMB_ZONE_WARN_TOKENS` from `work/<item>/context-budget.env` for the item the graded session is bound to (`--project`, else its registry record, else its parent's), and `fleet.sh children` takes the pair from the measurer instead of computing its own. Precedence per value: explicit env > item file > workspace file > default; an item file that sets STOP also owns WARN (80% when unset). Rejected: correcting the docs and TADR-0016 to say "global only" (Haiku and 200K-window setups need the override the ADR relies on); plain per-variable WARN inheritance (an item STOP of 150000 would pair with the shared WARN 160000, and WARN would never fire). Design: `per-item-thresholds-design.md`.
