# Decisions — harness-unhobbling

## 2026-12-12 — Verdicts must be vendor-neutral

**Decision:** Judge every finding against all supported runtimes (Claude Code, Codex, Copilot, Gemini, OpenCode), not only Claude Code.
**Why:** The workspace serves several vendors' agents through one `CONTEXT.md` (`CLAUDE.md`, `AGENTS.md` and `GEMINI.md` are symlinks to it). The post's evidence is Claude-only (Opus 5.5 on a support benchmark), so "Claude no longer needs this" doesn't show that other models don't need it. Some rules exist because a runtime lacks the hook that would make them redundant.
**Rejected:** Trimming to the post's Claude-only evidence. That's cheaper, but it risks breaking hook-less or weaker-model runtimes without anyone noticing.
**Promote?:** done → TADR-0017 (PR #109)
**How to apply:** Add a runtimes column in `findings.md`. Prefer moving a rule to a runtime adapter or hook over cutting it. The `/doctor` and `/claude-api` audits are Claude tools: their findings are inputs, not verdicts.

## 2026-12-12 — A final docs-accuracy pass after the fixes

**Decision:** Add a dedicated docs-accuracy wave after the fix wave and before code review, and require each fix node to update the docs for its own change.
**Why:** The user asked that the docs match the workspace's final state. Drift was the main finding of this audit, and parallel fixes across 11 groups are themselves a source of new drift.
**Rejected:** Relying on each fix node alone. A per-node update can't see a doc that a different group's change made stale.

## 2026-12-12 — Each fix PR branches off origin/main

**Decision:** Every fix node works in an isolated worktree on `fix/hu-<group>` cut from `origin/main`, opens its own PR, and the user merges it. Plan state stays on `work/harness-unhobbling`; the orchestrator writes the Log lines there. Each wave is blocked on the previous reconcile, which confirms the wave's PRs are merged, so the next wave branches off a `main` that has them.
**Why:** The user's choice (session 4). It keeps each PR small and free of the work item's files, and it suits the cross-group dependencies (G3a needs G4's wording, G6 needs G1, G7/G8 need G5's figure).
**Rejected:** Merging `work/harness-unhobbling` to main first, which delays every fix behind an item-files PR. Stacking all fixes on the work branch, which gives one large PR instead of small ones.

## 2026-12-12 — Wave 3 split into waves 3–5; GV split three ways

**Decision:** The 11 fix groups plus the drift check span waves 3–5 (`PLAN_WAVE_MAX=6` counts the reconcile), ordered by the Fix groups dependencies. GV becomes a local-patch node (wave 3, F94 first), an upstream-drafts node (wave 5) and a `hitl` filing node (wave 6). The drift check extends `scripts/check-drift.sh` (already in CI and weekly) rather than adding a new mechanism.
**Why:** Filing an issue publishes to someone else's repo, so a person does it. `check-drift.sh` already runs on a schedule, so extending it makes the check recurring for free.
**Rejected:** Raising the wave limit (the rule says split the wave instead). A GV node that files upstream on its own. A separate scheduled audit for drift, which would be a second mechanism to maintain.

## 2026-12-13 — onboard-repo drops its MCP step instead of pointing it at the graphify fragment

**Decision:** `scripts/onboard-repo.sh` no longer touches MCP config (PR #105). It used to copy `.mcp.json` from the example and print "graphify server included".
**Why:** After PR #103 the core set is empty and graphify-mcp is opt-in through `mcp-fragments/graphify.json`. `setup.sh` already copies `.mcp.json`, so the copy step only repeated it with a false message, and onboarding a repo shouldn't opt anyone into a server.
**Rejected:** Making onboarding merge the graphify fragment into `.mcp.json`. That would undo the opt-in from PR #103 for anyone who onboards a repo.

## 2026-12-13 — Upstream issues that didn't reproduce stay as filed

**Decision:** F103 (mp#1594), F115 (mp#1596) and F121 (mp#1597) stay open as filed, with no comment about the failed reproductions. F94's reproduction is posted on mp#1593. Evidence: `upstream-repros.md`.
**Why:** The user's call. Each is a defect in the text, and a run that didn't reproduce on one model doesn't disprove it.
**Rejected:** Posting a "did not reproduce" comment on each, or closing them.

## 2026-12-13 — Review: log doc-review lens isolation instead of reverting Q6

**Decision:** The node 28 review found that `doc-review` lenses share one context where no subagents run. Logged as backlog L139; the agent-chosen lens count from Q6 stays.
**Why:** Q6 was the user's decision. Isolation can come back without undoing it, for example by writing each lens to disk before starting the next.
**Rejected:** Restoring "reviewers must never see each other's findings" in PR #107, which would reverse a user decision during review.

## 2026-12-13 — Onboarding records a product repo's secret scan, never installs one

**Decision:** `/onboard-repo` fills a new registry field, **Secret scan**, from what the repo already has, and reports `none found` with a gitleaks suggestion (PR #108, L141). `setup.sh` warns when gitleaks is missing.
**Why:** The user asked for gitleaks to be considered at setup and onboarding time. `core.hooksPath` is set per repo, so the workspace hook never covers `repos/`. Installing hooks into someone else's product repo is the repo owner's call.
**Rejected:** Installing a gitleaks hook in each onboarded repo; adding a `run-checks` warning, which would repeat `check-dependencies.sh`, which already fails there.
