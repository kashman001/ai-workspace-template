# TADR-0017: Judge a rule trim against every runtime; move a rule to an adapter before cutting it

- Status: accepted
- Date: 2026-12-13
- Deciders: the user, with the agent's harness-unhobbling audit

## Context

The workspace serves several vendors' agents (Claude Code, Codex, Copilot, Gemini CLI,
OpenCode) through one `CONTEXT.md`; `CLAUDE.md`, `AGENTS.md` and `GEMINI.md` are symlinks
to it, and skills are plain Markdown any runtime reads. Anthropic's "Unhobbling agent
harnesses" guidance argues for removing scaffolding that a capable model no longer needs.
Its evidence is Claude-only (Opus 5.5 on one benchmark).

Many of the template's rules exist because some runtime lacks the hook that would make them
redundant: the in-band context-budget push, for example, is a hook in some runtimes and only
an instruction in others. A rule that is dead weight in Claude Code can be the only safeguard
in a hook-less runtime or under a weaker model. Removing it would fail without anyone seeing it.

## Decision

We judge every proposed trim against all supported runtimes, not one. A rule that a hook or
a stronger model makes redundant in only some runtimes is **kept, or moved into those
runtimes' adapters (hooks, wrappers, runtime-specific config), never cut**. A Claude-only
audit (`/doctor`, `/claude-api`) is an input, not a verdict.

## Alternatives considered

- **Trim to the Claude-only evidence** — rejected: cheaper, but it risks silently breaking
  hook-less or weaker-model runtimes.
- **Per-runtime context files** — rejected: gives up the one shared entrypoint, and those
  files drift apart.

## Consequences

- Trims are slower: each finding needs a runtimes column and a check of which adapters exist.
- Shared docs stay longer than a Claude-only reader needs; the cost is paid in tokens in
  runtimes that also have the hook.
- Moving a rule into an adapter is the preferred way to shrink shared context, so adapter
  coverage becomes the lever for further trims.
- Reproducing a prompt defect should start with the weakest model: Opus and Sonnet route
  around harmful text that Haiku follows (harness-unhobbling session 6).

## Provenance

- Promoted from: `work/harness-unhobbling/decisions.md#2026-12-12--verdicts-must-be-vendor-neutral`
- Refs: PRs #92–#107 (branches `fix/hu-*`), `work/harness-unhobbling/findings.md` (runtimes column)
