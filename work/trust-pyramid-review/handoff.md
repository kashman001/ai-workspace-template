<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 5 (2026-12-22): M59 shipped as PR #137; L152 drafted, not tested

**Summary.** Built M59: `scripts/hooks/secret-read-guard.sh` wired in every
runtime's hooks, a warn-only `scripts/git-hooks/commit-msg`, `CONTEXT.md`
trimmed to 14,557 bytes. All 70 checks ran: 69 passed, `test-secret-live.sh`
skipped (opt-in). PR #137 is stacked on #136; CI is green; not merged.

**State.** L152 is applied but uncommitted in `.claude/worktrees/l152` (branch
`fix/l152-check-remedies`, cut from `fix/m59-secret-read-guard`): the six
messages, a relative-Markdown-link scan in `check-drift.sh`, and their test
cases. Its suites have not been run, before or after the change: the command
that should have done it failed on zsh word splitting. The backlog card, the
docs rows and the ledger-message test are still to do. L153 and L154 not started.

**Decisions.** `work/trust-pyramid-review/decisions.md` (three notes).

**Not verified (M59).** The guard was tested against each runtime's documented
contract, not in a live session; OpenCode does not document that a throwing
plugin blocks the call. Codex will ask to trust its hooks again after the merge.

**Open questions for the user.** Unchanged: L19 and L20 are each used for two cards.

**Suggested skills:** `implement`, `tdd`; `session-rollover` at WARN.

Inbox: none closed

Learnings: the Bash tool is zsh, so `for t in $S` does not split; list the items
or run a bash script file. `.tmp/backlog-build/` (ignored) holds helpers:
`all.sh <logdir>` runs every check 6 at a time in about 8 minutes, `ed.py` has
`resolve()` to move a card to the archive and update the scorecard.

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
