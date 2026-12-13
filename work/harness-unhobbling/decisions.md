# Decisions — harness-unhobbling

## 2026-12-12 — Verdicts must be vendor-neutral

**Decision:** Judge every finding against all supported runtimes (Claude Code, Codex, Copilot, Gemini, OpenCode), not only Claude Code.
**Why:** The workspace serves several vendors' agents through one `CONTEXT.md` (`CLAUDE.md`, `AGENTS.md` and `GEMINI.md` are symlinks to it). The post's evidence is Claude-only (Opus 5.5 on a support benchmark), so "Claude no longer needs this" doesn't show that other models don't need it. Some rules exist because a runtime lacks the hook that would make them redundant.
**Rejected:** Trimming to the post's Claude-only evidence. That's cheaper, but it risks breaking hook-less or weaker-model runtimes without anyone noticing.
**How to apply:** Add a runtimes column in `findings.md`. Prefer moving a rule to a runtime adapter or hook over cutting it. The `/doctor` and `/claude-api` audits are Claude tools: their findings are inputs, not verdicts.

## 2026-12-12 — A final docs-accuracy pass after the fixes

**Decision:** Add a dedicated docs-accuracy wave after the fix wave and before code review, and require each fix node to update the docs for its own change.
**Why:** The user asked that the docs match the workspace's final state. Drift was the main finding of this audit, and parallel fixes across 11 groups are themselves a source of new drift.
**Rejected:** Relying on each fix node alone. A per-node update can't see a doc that a different group's change made stale.
