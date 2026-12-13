# Catchup prompt — Docs prompt audit (paste into a new agent session)

We're resuming docs-prompt-audit. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## Mission

Finish the prompt audit of `docs/` (excluding `docs/archive/`) against Claude
Opus 5.5 and complete `audit/docs.md`: a report plus a proposed diff. Do not
edit any doc unless the user asks.

## Read these, in order

1. `work/docs-prompt-audit/README.md`
2. `work/docs-prompt-audit/handoff.md` (top block)
3. `audit/docs.md` — the assumptions, the "Not yet audited" list, and F1–F18
4. The claude-api skill's `shared/prompt-audit.md` (Claude Code: invoke `/claude-api prompt-audit` with the same scope to load it)

## Do NOT reload

- The 22 files under "Read in full" in `audit/docs.md` are done; don't re-read them.
- Records and HTML pages get greps only, by design.
- `context-budget.env` and `plan-tiers.env` are excluded as `.env` files.

## State snapshot

Branch `main`. Uncommitted: `audit/docs.md` and `work/docs-prompt-audit/`.
No running processes.

## First actions

1. `scripts/context-budget.sh register --project docs-prompt-audit`
2. Inbox (never skip): `scripts/inbox.sh list --project docs-prompt-audit` and handle every pending entry before the rest. A pending `steer` overrides these steps; change this session's work to match, and the next launcher you write.
3. Read the remaining in-scope files, starting with `docs/workspace-structure.md` (use targeted reads), then `recommended-tooling.md`, `agents/issue-tracker.md`, `kit/AUTHORING.md`, `kit/DIAGRAMS.md`, `adr/README.md`, `adr/0000-template.md`, `postmortems/*`, `runbooks/dependencies.md`, `runbooks/remote-ide.md`, `remote-ide.md`, `for-non-engineers.md`, `template-usage.md`, `workspace-setup.md`, and the backlog's "Maintaining this backlog" section (grep it; never load the backlog whole).
4. Check every path, command and figure those files name against the repo, as for F1–F9.
5. Add the new findings and hunks to `audit/docs.md`, update the Summary counts, remove "Not yet audited" and the PARTIAL banner, then tell the user what was found.
6. Record at each work-unit boundary with `scripts/context-budget.sh record --label "..."`.
