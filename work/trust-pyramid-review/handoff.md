<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 6 (2026-12-22): L152, L153 and L154 shipped as PRs #138, #139, #140; item closed

**Summary.** Finished the last three cards. L152: six check failures name the
fix, and `check-drift.sh` reports dead relative Markdown links. L153:
`.github/pull_request_template.md`. L154: `session-loop.sh` runs the fast checks
as its last start gate and refuses `checks_red` (`--checks-override`). For each
card all 70 checks ran: 69 passed, `test-secret-live.sh` skipped (opt-in).

**State.** Nothing is merged. The PRs are stacked, all with base `main`; merge
in the order #136, #137, #138, #139, #140. #135 (this item's bookkeeping, branch
`work/trust-pyramid-review-closeout`, the main checkout) is independent. The
worktrees `.claude/worktrees/{m58,m59,l152,l153,l154}` are clean and can go after
the merges. The scorecard on the L154 branch is 16 open, 202 resolved.

**Decisions.** `work/trust-pyramid-review/decisions.md`: L153 (nothing enforces
the template), L154 (`--fast --all`; a workspace without `run-checks.sh` starts).

**Not verified.** No real chain was started with the L154 gate. GitHub applies
the template only once it is on `main`.

**Open questions for the user.** Unchanged: L19 and L20 are each used for two cards.

**Next steps.** Merge the PRs, then restart any running supervisor: it keeps the
old start gates until then.

**Suggested skills:** none needed; `code-review` if you want a review before merging.

Inbox: none closed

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
