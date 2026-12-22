<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 4 (2026-12-22): item closed; everything merged and the supervisor restarted

Nothing was built. Session 3's leftovers are done: PRs #132, #133 and #134 are
merged, the main checkout matches `origin/main` (7304fe6), and the restarted
supervisor exports the new `WORKSPACE_SESSION_*` names (seen in session 4's own
environment). PR #133 got no review: its only comment is Sourcery saying its
monthly quota is used up. Closed the item: README status, `work/README.md` row
and launcher updated on branch `work/trust-pyramid-review-closeout`.

- **Open questions:** none for this item. The accepted ideas continue as backlog
  M58, M59, L152, L153 and L154, and as the "Incoming scope" bullet in
  `work/quality-gates/README.md`.
- **Optional cleanup for the user:** worktrees `.claude/worktrees/session-prefix`
  and `.claude/worktrees/trust-pyramid-pr` (both clean, branches merged), and
  `.tmp/sort-main-checkout.sh` with `.tmp/main-checkout-backup/`.
- **Suggested skills:** `implement` for a backlog card; `grill-with-docs` to
  start `quality-gates`.

# Session Handoff — 3 (2026-12-19): TF_ → WORKSPACE_SESSION_ rename shipped as PR #133

Finished the rename in worktree `.claude/worktrees/session-prefix`. Added the
upgrade note to `docs/context-budget.md` (no fallback; restart supervisors),
the L155 decision note, and the L155 archive card (Resolved 193→194). Verified
with both families unset: `run-checks.sh --all` 63 pass / 0 fail / 1 opt-in
skip, and the docs tier 13/13 after the final edits. In a scratch clone,
`WORKSPACE_SESSION_LOOP=1` refuses `no_supervisor`, while `TF_SESSION_LOOP=1`
or nothing set gets past it. Correction to the s2 launcher: setting
`LOOP_PROJECT=<item>` with no supervisor in the record is "ambiguous" by
design and does not refuse. Squashed to 0f09834 on top of #132's commit, then
pushed and opened #133 (stacked on #132). The user should restart this chain's
supervisor after pulling.

# Session Handoff — 2 (2026-12-18): audit filed (PR #132); TF_ prefix rename half done, WIP local

Audited all six gaps and wrote `findings.md` (proposed: A adopt, B adapt,
C adopt, D adopt, E adapt → `quality-gates-input.md`, F adapt). Corrections
to s1: 26 gotchas lack `Enforced by:`, not 29. Most are machine or harness
facts; about 5 are mechanical. The real bug found: `test-vendor-budget-hooks.sh`
and `test-link-local-work.sh` fail and write into an inherited `WORKSPACE_ROOT`.
Gave the user an interim per-idea summary mid-session. The user accepted all
six verdicts: filed backlog M58, M59, L152, L153 and L154, and added an
"Incoming scope" bullet to `work/quality-gates/README.md`. Nothing
implemented. Left uncommitted for the user.

Continued on 2026-12-19:
Shipped PR #132 (trust-pyramid cards, work item, quality-gates bullet). Found
"TF" = Token Factory (the downstream workspace the session loop was ported
from, commit 3ce1765). The user chose `WORKSPACE_SESSION_*`. WS_ and AGENT_SESSION_
were rejected because they are substrings of AWS_SESSION_TOKEN and
COPILOT_AGENT_SESSION_ID. AWT_ was rejected as repo initials, and
SESSION_LOOP_ is already the config namespace. Renamed 32 files in a worktree
and committed them as local WIP. Not verified, not pushed. Rolled over at WARN.
