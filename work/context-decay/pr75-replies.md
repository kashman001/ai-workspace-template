# PR #75 — reply drafts for the 12 Sourcery review comments

Fixes: `db999a1` (comments 1–7, 9–11), `9705330` (comment 12). Comment 8: reply only.
Post each as a reply: `gh api repos/kashman001/ai-workspace-template/pulls/75/comments/<id>/replies -f body=…`

1. **4811310010 — Token counts appear exact.** Fixed in db999a1: the lede no longer says "real token count"; it says most runtimes give an exact count, a few fall back to an estimate or a lagging count. The Measure step and the artifact table name the size-based estimate.
2. **4811310013 — Rollover is not automatic.** Fixed in db999a1: the lede says a person carries out the rollover on Gemini CLI and Antigravity; the general "Hand off" and "Relaunch" steps and both vendor tables say nothing stops the session at STOP there.
3. **4811310015 — Gemini reads stale counts.** Fixed in db999a1: the register step names Gemini's fixed `workspace` id; the Gemini table and artifact table say the telemetry log is shared, left alone if written in the last 10 minutes (estimate fallback), and that a check before register can read the previous session's count.
4. **4811310019 — WARN prompt disappears.** Fixed in db999a1: the caption says the agent asks at WARN unless `ROLLOVER_RELAUNCH=auto`, in which case it rolls over without asking.
5. **4811310020 — Compaction threshold seems universal.** Fixed in db999a1: the chart label reads "~200K (Claude)" and the caption and Warn-early step say "Claude Code's" auto-compaction.
6. **4811310026 — Copilot counts can lag substantially.** Fixed in db999a1: the Copilot VS Code Measure row warns that a mid-session reading can lag far behind in tool-heavy sessions, and the Hand-off row says the Stop event's settled count is the one to trust.
7. **4811310030 — STOP is not a hard cap.** Fixed in db999a1: the caption says 150K is a target, not a hard cap — the hook checks at most once a minute and the agent finishes its current step first.
8. **4811310034 — Diagram labels shrink on phones.** Not changed in this PR. All three figures follow the shared kit's diagram rule (`docs/kit/DIAGRAMS.md`: `viewBox` about 520–600 wide, text scales with the column on a phone); the sideways-scroll treatment is the kit's fallback for layouts that can't fit 600 wide, which these do. Raising the phone text size is a kit-wide change, not one for this page.
9. **4811310036 — Hook writes are described as reads.** Fixed in db999a1: the caption now says hook checks and launcher checks only read `session-state.json`, and registration writes the session's entry.
10. **4811310038 — Quitting is a third exit.** Fixed in db999a1: the heading is now "A planned ending goes through one of two doors…", and `/exit` is described as a third, unplanned way out with no hand-off.
11. **4811310039 — Compaction guard scope is missing.** Fixed in db999a1: the callout says the guard blocks auto-compaction while the session owns a work item, and that a session owning none still compacts.
12. **4811310047 — Unverified chains are presented as supported.** Fixed in two steps: db999a1 first marked them "not yet verified live"; the live probe (V9d) has since passed on both, so 9705330 sets them to verified — Codex with its first-run hook-trust and command approvals, Copilot CLI with workspace scripts pre-approved (a session prompts about once, for a chained command).
