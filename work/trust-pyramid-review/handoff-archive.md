<!--
PURPOSE: Ledger blocks moved out of handoff.md, newest on top. Read only when
the two most recent sessions there don't answer the question.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 4 (2026-12-22): item closed, then reopened to build the cards; M58 shipped as PR #136

**Summary.** Confirmed session 3's leftovers were done: PRs #132, #133 and #134
merged, the main checkout matched `origin/main` (7304fe6), the restarted
supervisor exports `WORKSPACE_SESSION_*`. Closed the item (PR #135). The user
then asked for the cards the review had filed to be built, starting with M58,
and later said to continue with the rest while they are away. The item is
reopened to hold that work, because its supervised chain was still live.

**State.** M58 is PR #136, branch `fix/m58-mechanical-gotchas`, worktree
`.claude/worktrees/m58`: CI green, not merged, not reviewed. PR #135 (this
item's bookkeeping, branch `work/trust-pyramid-review-closeout`, checked out in
the main checkout) is open too. Left to build: M59, L152, L153, L154.

**Decisions.** The user approved one PR per card. The four cards edit the same
backlog scorecard and M58 is unmerged, so each branch is cut from the previous
card's branch and every PR has base `main`.

**Open questions for the user.** The backlog archive has two different cards
each for L19 and L20; IDs are permanent by rule, so nothing was changed.

**Optional cleanup for the user.** Worktrees `session-prefix` and
`trust-pyramid-pr` under `.claude/worktrees/` (clean, merged), and
`.tmp/sort-main-checkout.sh` with `.tmp/main-checkout-backup/`.

**Suggested skills:** `implement`, `tdd`; `session-rollover` at WARN.

Learnings: `scripts/board.sh --write-readme` drops the `docs-prompt-audit` and
`harness-unhobbling` rows that PR #134 restored; edit this item's row by hand.
A new executable in `scripts/` also needs a line in `.vscode/settings.json`
(`test-copilot-wrapper.sh` V1) and in the `docs/workspace-structure.md` tree,
followed by `scripts/build-guide-html.sh`.

Inbox: none closed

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

# Session Handoff — 1 (2026-12-18): item scaffolded from a first read of the talk

A free session read the talk's auto-captions (yt-dlp), compared its seven
ideas with the template, and found that the verification skills and
"promote to a check" are already present. It wrote six candidate gaps A–F
with first evidence into `source-notes.md`. The user chose a new item over
reopening the closed `external-tools-review` or folding the review into
`quality-gates`. Nothing audited yet. Next: the gap audit in
`next-session.md`.
