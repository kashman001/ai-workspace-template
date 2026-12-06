# Session Handoff — 20 (2026-12-06) (session #20: L116–L119 — duplicate ID, silent mode override, required .gitignore rules, Linux runner promoted; user present)

**Summary.** L41 duplicate renumbered to **L116** (`04866cb`). User reported the chain was still interactive: root cause a git-ignored `work/context-decay/.interactive` marker (2026-12-05) overriding every `--loop-mode handsoff` since s16; **L117** (same commit) the launcher now announces a marker override on stderr, test E2o/E2p; the user deleted the marker. **L118** (`b5bc0ac`, user-requested) `scripts/lib/required-ignores.txt`; `setup.sh` appends missing rules before creating per-user files; `check-workspace-structure.sh` fails on them; tests W6, T9. **L119** (`185c3f4`, user-approved) runner moved to `scripts/linux-suites.sh` (file list args, Docker check, exit 1 on failure), test X1–X3, VS Code Copilot rule added. Each new test seen red first. macOS run-checks: 51/52, the one failure (copilot-wrapper V1, missing rule for the new script) fixed and that suite re-run green; full suite not re-run after. Linux full run (before L119): 42/42 both locales; after L119 only test-linux-suites + emit-mode run on Linux.

**Decisions.** decisions.md s20 (L117 announce-not-refuse; L118 setup repairs + check verifies; L119 manual, not a run-checks gate).

**Current state.** main ahead of origin/main by 21 commits, nothing pushed. No mode marker in the work item.

**Open questions.** None new. User-gated items unchanged (push, other machine, Gemini key).

**Next steps.** Launcher (`next-session.md`): WSL backlog card + `.gitattributes` (user-requested at rollover).

**Key files.** `scripts/launch-next-session.sh`, `scripts/setup.sh`, `scripts/check-workspace-structure.sh`, `scripts/lib/required-ignores.txt`, `scripts/linux-suites.sh`, backlog archive L116–L119.

**Suggested skills.** `tdd`.

Learnings:
- A git-ignored override file is invisible in `git status`; it outlived its purpose for 4 sessions.

Inbox: none closed

# Session Handoff — 19 (2026-12-06) (session #19: Linux pass finished — L112–L115; all suites green on Linux, both locales; user away, hands-off)

**Summary.** Triaged the 6 remaining Linux failures. Real bugs: **L112** (`bdeafeb`) `check-workspace-structure.sh` tree parse used `[├└]`, vacuous pass in byte locales → `(├|└)`, test W5c; **L113** (same commit) rsync, needed by `sync-vendored-skills.sh`, now a recommended dependency (check + runbook), test D7. Container artifacts (no code change): registry T20g, inbox I3r/I3s fail only as root — pass as non-root. Runner `linux-suites.sh` now runs as `ubuntu` with rsync; full run of every suite: zero failures under C.UTF-8 and POSIX. Then launcher open items 2/3: **L114** (`22daf37`) session-loop logs an ignored `--runtime` when a command is already staged, test V2r; **L115** (`cc95574`) launcher keeps exported `CONTEXT_DUMB_ZONE_*` for the exec'd successor, test M1t (python3 pty). Each test seen red first; changed suites green on macOS (default + `LC_ALL=C`) and Linux (both locales).

**Decisions.** L114 announce-not-refuse → `decisions.md` (s19). Root-only failures judged container artifacts (commit trailer `bdeafeb`). L115 reuses session-loop's capture/restore (trailer).

**Current state.** main ahead of origin/main by 16+ commits, nothing pushed. Supervisor pid 92029. User said mid-session: mode must not be interactive (away) — staged handsoff.

**Open questions.** Promote `work/context-decay/linux-suites.sh` to `scripts/` as a template tool? Not asked (user away).

**Next steps.** Launcher (`next-session.md`).

**Key files.** `scripts/check-workspace-structure.sh`, `scripts/check-dependencies.sh`, `scripts/session-loop.sh`, `scripts/launch-next-session.sh`, `work/context-decay/linux-suites.sh`, backlog archive L112–L115, `docs/operational-knowledge.md` (Linux section).

**Suggested skills.** `tdd` for any further fix; `checkpoint` if the remaining items are all user-gated.

Learnings:
- `python3 -c 'import pty,sys; pty.spawn(sys.argv[1:])' cmd </dev/null` gives a test a real tty (macOS + Linux); used for M1t.

Inbox: none closed

# Session Handoff — 18 (2026-12-06) (session #18: L110 freshness gate fixed; first Linux run — L111 fixed; user away, hands-off)

**Summary.** Push not done (user: skip it). VS Code relaunched from Dock; `DUMB_ZONE` env confirmed gone (new pid, no var). Fixed launcher open item 1 as backlog **L110** (`bb6f2bb`): freshness gate scanned `rev-list --all`, so VS Code checkpoint refs `refs/agents/*` tripped `launcher_stale refs=unknown`; now `--branches --remotes`, test F6. User then set a standing rule: everything must work on macOS, Linux and Windows (Windows = WSL per `docs/runbooks/dependencies.md`). First Docker Linux run of all suites found ~200 failures; fixed the two causes as **L111** (`aa1e97b`): `[—-]` em-dash bracket breaks in byte locales (now `(—|-)`), and `$USER@$(hostname -s)` aborts under `set -u` with USER unset (now `${USER:-$(id -un)}@$(uname -n | cut -d. -f1)`). Tests A8b, R8o2, R1o/p, L1m — each seen red first.

**Decisions.** L110: branches+remotes over excluding `refs/agents/*` by name (commit trailer). L111: regex alternation over forcing a locale in scripts (commit trailer).

**Current state.** main 12+ ahead of origin/main, nothing pushed. Linux (Docker ubuntu:24.04, no USER) still fails 6 cases, not yet diagnosed: context-budget-registry 2, inbox 2, sync-vendored-skills 1 (`pstack not synced`), check-workspace-structure W5 under POSIX only. Runner: `work/context-decay/linux-suites.sh <locale>` (results in its output; ~4 min per locale).

**Open questions.** Should the Linux runner be promoted to `scripts/` as a template tool (first-class addition)? Not asked yet.

**Next steps.** Diagnose the 6 remaining Linux failures test-first; then open items 2/3 in the launcher.

**Key files.** `scripts/launch-next-session.sh`, `scripts/context-budget.sh`, `scripts/fleet.sh`, `docs/operational-knowledge.md` (BSD/Linux section), backlog L110/L111 (archive).

**Suggested skills.** `diagnosing-bugs` / `tdd`.

Learnings:
- Backlog archive has two different cards both numbered L41 (pre-existing ID collision).
- macOS tar to Linux: use `COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs` or extraction spams xattr warnings.

Inbox: none closed

# Session Handoff — 17 (2026-12-06) (session #17: threshold=2000 leak diagnosed; VS Code User-settings rules confirmed live; setup-vscode-rules.py shipped; 9 commits undelivered)

**Summary.** User chose to push `deliver/main-s16` and open the PR themselves (not done in-session). run-checks re-run green (50/50, then 51/51 after the new suite). VS Code live test (Autopilot off, fresh chat): `scripts/plan.sh status …; printf 'rc=%s\n' "$?"` ran with NO prompt with the rules in User settings — doc noted (f7c5d92; caveat: plain always-allow entries also present). threshold=2000 root cause: the VS Code app process itself carried `CONTEXT_DUMB_ZONE_TOKENS=2000/WARN=1000` — launched via `code .` from an iTerm shell that had run the V9d runbook's `export` line; no script bug. Runbook now sets them per command (f9e6286). Built test-first `scripts/setup-vscode-rules.py` + setup.sh y/N step + `test-setup-vscode-rules.sh` (26 cases, red before) + instantiation T8 (279cf5a). User ran it on their machine: 1 rule added, dry-run now up to date.

**Decisions.** decisions.md s17 entry (setup asks y/N; rejected always-add, hint-only).

**Current state.** main 9 ahead of origin (fda7597 … 279cf5a + this rollover commit); nothing pushed. User's VS Code still running with the leaked 2000/1000 env until they Cmd+Q and reopen.

**Open questions.** (1) Did the user push + open the PR? (2) Has VS Code been restarted?

**Suggested skills.** `diagnosing-bugs` / `tdd` for the freshness-gate false positive.

Inbox: none closed

Learnings:
- An `export` in a runbook leaks into every app later started from that shell (`code .`) — set probe env per command.
- The interactive "y" path of setup.sh's VS Code step has no automated test (needs a tty).

# Session Handoff — 16 (2026-12-05) (session #16: hand-started Copilot gap closed — CLI wrapper, VS Code rules documented; 4 commits undelivered)

**Summary.** Brainstormed the hand-started Copilot chain-prompt gap with the user. A Fable subagent probe showed Copilot CLI 1.0.121 has no repo-level allow setting, and a preToolUse hook `allow` approves a WHOLE chain (no per-part check) — so widening the hook was rejected. Shipped (1f15ce0): `scripts/copilot.sh` hand-start wrapper; rules moved to `scripts/lib/copilot-rules.sh` (shared with `launch-next-session.sh`; the wrapper gets no rule); `.vscode/settings.json` `chat.tools.terminal.autoApprove` block (one anchored regex per script + printf/exit); `scripts/tests/test-copilot-wrapper.sh` (W1-W4, V1-V3, keeps the block in sync with scripts/), launcher P5f, `test-emit-mode.sh` fixture copies the lib; `docs/context-budget.md` stale Copilot lines fixed + support matrix; backlog L41 (archived, resolved). Live: a `script; printf "$?"` chain ran under the wrapper via `copilot -p`, denied under plain `copilot -p`. User's VS Code live check: workspace rules IGNORED (both parts prompted) — 7b63da8 relabels the block as a reference copy (user chose documenting over removing). At the user's request the block was merged into their VS Code User settings (backup `settings.json.bak-s16`); not yet re-tested live. run-checks: 49/50 then the one failure (emit-mode fixture) fixed and that suite re-run green; full suite not re-run after.

**Decisions.** decisions.md s16 entry (wrapper + VS Code rules; hook widening rejected; document not remove).

**Current state.** Local main 4 ahead of origin (fda7597, 6bb6818, 1f15ce0, 7b63da8) + this rollover commit. Push of `main:deliver/main-s16` was DENIED by the permission classifier — nothing pushed; the user was asked to approve or run it. Supervisor live → staged.

**Open questions.** (1) Push + PR approval (user). (2) The user's VS Code test session measured against threshold=2000 (V9d's probe value) and started an unprompted rollover; it refused correctly (`supervised_stage_only`) but wrote a `rollover start` ledger row — find where VS Code gets `CONTEXT_DUMB_ZONE_*`=2000 (env leak from V9d?).

**Suggested skills.** none special.

Inbox: none closed

Learnings:
- Copilot preToolUse hook `allow` bypasses per-part chain checks entirely (probe s16).
- VS Code ignores `chat.tools.terminal.autoApprove` in workspace settings; "always allow" saves plain prefix rules to User settings.

# Session Handoff — 15 (2026-12-05) (session #15: PRs #76, #75, #77 merged; local cleanup; explainer copies retired; checkpoint)

**Summary.** Both PRs green (run-checks, secret-scan, Sourcery); user had the session merge them: #76 then #75 (merge commits 7f6ce84, 76f8873); local main fast-forwarded. `fix/session-lock-noclobber` (005f835) checked against main: lock fix superseded by M54/M55 (owner-named lock, stronger), its L105 card collides with main's L105; only unique content was the 2026-11-10 PR #69 backlog change-log row — salvaged (8a43229), branch deleted. All 12 other local branches (0 commits off origin/main) deleted with `git branch -d`; 3 clean worktrees removed. Explainer: claude.ai artifact `2e5a65d1…` deleted (user-confirmed), `context-decay-explainer.html` removed; `docs/context-budget-explainer.html` is the only copy (README updated). The s15 commits went up as **PR #77** (`deliver/main-s15`); Sourcery's 3 findings fixed (35a1279: stale README status line, launcher `gh pr create` lacked `--head`, ledger held 3 blocks → block 13 archived) and replied; green; merged on the user's go (a94e39b). Checkpoint: `docs/operational-knowledge.md` gained the zsh `path` trap and the `--head` note on the protected-main entry; `work/README.md` board regenerated.

**Decisions.** Salvage the row, drop the branch (commit trailer 8a43229). Retire both explainer copies — user choice.

**Current state.** Local main = origin/main (a94e39b) + 1 local checkpoint commit (ops-knowledge, board, ledger, launcher) — undelivered; needs a PR (user's call). Remote branches untouched (user chose local-only cleanup); `deliver/main-s15` left on origin. Drift sweep: one WARN, `docs/template-adr/0009-clear-based-rollover-relaunch.md` names removed `scripts/hooks/rollover-clear-seed.sh` (ADR history — a person decides).

**Open questions.** None for s16's direction — after the checkpoint the user steered: next work is the hand-started Copilot chain-prompt gap + the two stale Copilot lines in `docs/context-budget.md`, delivered in one PR with fda7597 (launcher Mission). Optional V9d run 4 still open. Watch-mode rollover-cost verdict still pending.

**Suggested skills.** none special.

Learnings:
- zsh (the agent Bash tool's shell here) ties `path` to `PATH`: a loop variable named `path` makes every later command `not found`. Recorded in `docs/operational-knowledge.md`.

# Session Handoff — 14 (2026-12-05) (session #14: V9d run 3 Copilot PASS; printf/exit fix; PR #75 pushed + replied; local main delivered as PR #76)

**Summary.** V9d run 3 (Copilot CLI, user attended): #8 (hook only) → #9 (hook + `--allow-tool` rules) staged and capped cleanly; 5 prompts (run 2: 18), all compound commands. `copilot -p` probes found only `printf`/`exit` parts still flagged under the rules; the launcher now also allows both (463161e, test P5e; green on macOS + ubuntu 24.04/26.04 containers). PR #75: relaunch rows set to verified (9705330), branch pushed, all 12 Sourcery comments replied (drafts: `work/context-decay/pr75-replies.md`). User asked to push main: direct push refused (main protected: PR + status checks), so local main (25 commits incl. the merged printf/exit fix f5a4e85) went up as branch `deliver/main-s14`, **PR #76**.

**Decisions.** printf/exit rules over hook chain-parsing — `decisions.md` (s14). Protected-main delivery route — `docs/operational-knowledge.md` (last entry).

**Current state.** Local main = origin `deliver/main-s14` (PR #76, checks pending). PR #75 run-checks was pending at hand-off. Results: `work/v9d-chain-probe/results.md` "Run 3" + "After run 3". Support-matrix sentence updated in `docs/context-budget.md` ("copilot-cli — supervised").

**Undelivered inventory (verified s14).** F: `fix/session-lock-noclobber` (005f835) conflicts with origin/main, likely superseded by PRs #73/#74 — ask the user before discarding. G/H: ~12 stale local branches + 3 worktrees under `.claude/worktrees/` (doc-review-skill, stage4, tir-s2) hold nothing off origin — cleanup is the user's call. Not checked: ~28 other `origin/*` branches.

**Open questions.** Merge order #76 vs #75 (5 work commits overlap; either order is clean). Retire or keep the claude.ai explainer artifact + `context-decay-explainer.html` (launcher step 3, still unasked). Hand-started Copilot sessions still prompt on chains (hook only).

**Suggested skills.** none special; `superpowers:verification-before-completion` before claiming CI green.

Learnings:
- Copilot (1.0.121) splits a chained shell command and checks each part against `--allow-tool` rules; read-only parts (git status, grep, head, echo, `[`, `rc=$?`) need no rule; `printf` and `exit` do. The permission request lists the flagged parts (`.data.permissionRequest.commands`).

Inbox: none closed

# Session Handoff — 13 (2026-12-05) (session #13: V9d run 2 Copilot CLI PASS (attended); workspace-script approvals for Copilot)

**Summary.** V9d run 2 done with the user at a terminal. False start: `--reset-cap --reopen` left run 1b's staged codex command, so `--runtime copilot-cli` launched codex (#5, user Ctrl-C'd). Real run #6 → #7 → cap, no `broken`: copilot-cli registration, threshold=2000 env (s12 fix), turn-end kill (windows closed on their own) and terminal restore (s12 fix) all confirmed live. User approved 18 Copilot prompts; transcripts showed 16 were plain "Yes" — Copilot DOES persist approvals saved as "don't ask again in this repo" (`~/.copilot/permissions-config.json`). User asked to pre-approve all workspace scripts, scoped to the workspace: (1) launcher passes `--allow-tool shell(scripts/<name>:*)` per executable in scripts/ (rules cannot glob — probed); (2) `.github/hooks/workspace-scripts.json` preToolUse hook answers `allow` for a lone `scripts/<name>` call (undocumented by Copilot; probed live with a denied control; chains stay silent). Merged to local main (`ef460ff`). run-checks 49/49.

**Repos worked on.** This repo: `scripts/launch-next-session.sh`, `scripts/hooks/copilot-allow-workspace-scripts.sh`, `.github/hooks/workspace-scripts.json`, tests `test-launch-next-session.sh` (P5b–d), `test-copilot-allow-hook.sh` (new), `docs/context-budget.md` support matrix, `work/v9d-chain-probe/results.md` ("Run 2").

**Decisions.** decisions.md s13 entries (allow-list over attended/allow-all; repo hook over seeding permissions-config.json).

**Current state.** main = local, 16 ahead of origin (push is the user's call). PR #75 untouched this session. Run 3 (live chain with the fixes) not done.

**Open questions.** `--runtime` silently ignored when a command is already staged (session-loop bootstrap only) — not fixed. launch-next-session.sh env clobber (s12 open item) unchanged.

**Suggested skills.** tdd for any fix; none for Run 3 (runbook).

Inbox: none closed.

Learnings:
- Copilot CLI: `--allow-tool` rules cannot glob a command path; preToolUse `{"permissionDecision":"allow"}` is honoured though undocumented; `copilot -p` denies unapproved tools, which makes it a cheap non-tty permission probe.

# Session Handoff — 12 (2026-12-05) (session #12: V9d codex PASS; three supervisor fixes merged to local main)

**Summary.** V9d codex session #4 closed by itself (user confirmed), `rc=143`, after staging #5 cleanly, so the `b9e9198` turn-end kill works. Its `broken staged_invalid leg=lifetime` (59s < 60s) is a toy-session artifact; re-runs pass `--min-lifetime 0`. Fixes in `c2d3c9e`: (1) `session-loop.sh` sourced `context-budget.env` over exported `CONTEXT_DUMB_ZONE_*`, now captured/restored (test V2h); (2) the killed codex TUI left the terminal in mouse/raw mode (user saw it), and the supervisor now resets the terminal after each child; (3) `supervised` on EPERM (codex seatbelt blocks `kill -0` and `/bin/ps`) says "exists but cannot be checked", still exit 2 (test T20g). The "two checks disagree" finding was wrong: `--check` calls the same `supervised` but ran unsandboxed via the "always" approval. Support matrix in `docs/context-budget.md`: codex supervised verified live. Results are in `work/v9d-chain-probe/results.md` (commit `19af975`). run-checks all PASS. `fix/runtime-pid-outermost` was fast-forwarded into local main, which is 12 ahead of origin and NOT pushed.

**Repos worked on.** This repo: scripts, tests, docs, work/v9d-chain-probe.

**Open.** Copilot CLI run 2 (next); the terminal-reset fix has no live run yet; `launch-next-session.sh` has the same env-clobber pattern for the thresholds on the unsupervised path (not changed); PR #75 push + 12 replies; artifact keep/retire question.

**Suggested skills.** `superpowers:receiving-code-review` for the PR #75 replies.

Learnings:
- Test codex sandbox behaviour directly with `codex sandbox -- bash -c '…'` (seatbelt, no model call).

Inbox: none closed

# Session Handoff — 11 (2026-12-05) (session #11: PR #75 fixes committed; V9d codex probe found and fixed two codex 0.169 bugs)

**Summary.** PR #75: fixed 11 of 12 Sourcery comments in `docs/context-budget-explainer.html` (commit `db999a1` on branch `docs/context-budget-explainer`, NOT pushed, comments NOT replied to). Comment 12 rows now say "supported by design, not yet verified live". Kit greps 0/0, links OK, fig1 render-checked, run-checks 48/48. V9d codex probe ran live: the loop logic works, but on codex 0.169 the turn-end hook SIGTERMed the `codex app-server` child instead of the TUI, so windows hung at "Reconnecting to server". Two fixes on branch `fix/runtime-pid-outermost` (off main): `7c5a790` (registry pid, `resolve_runtime_pid`, tests P1n/P1m) and `b9e9198` (kill target in `budget_hook_exit`, test X4n). Narrowed to app-server only, so a nested `claude -p` can't SIGTERM its parent session. Findings are in `work/v9d-chain-probe/results.md`.

**Repos worked on.** This repo: docs (PR branch) and scripts (fix branch).

**State at rollover.** The user was told to Ctrl+C hung session #3. Session #4 (2 of 2) runs `b9e9198` live and is the pass/fail check: its window should close by itself and the log should show `verdict=cap`. `work/v9d-chain-probe/` files are uncommitted (the live probe writes them).

**Open.** V9d #4 result; `supervised` exit-2 "not alive" inside the codex sandbox while `--check` sees the supervisor (results.md OPEN); exported `CONTEXT_DUMB_ZONE_*` didn't reach codex sessions; Copilot CLI run 2; push PR #75 + replies; merge the fix branch (push of main is the user's call).

**Suggested skills.** `superpowers:receiving-code-review` for the PR replies.

Learnings:
- The codex turn-end kill path is `kill -TERM $PPID` in `scripts/hooks/context-budget-hook-lib.sh` (`budget_hook_exit`), independent of the registry pid. Fixing one doesn't fix the other.

Inbox: none closed

# Session Handoff — 10 (2026-12-05) (session #10: explainer ported to docs/ on the kit, PR #75)

**Summary.** Ported the explainer to `docs/context-budget-explainer.html` on the shared kit (branch `docs/context-budget-explainer`, PR #75, not merged). Content kept as is. Tables are now static HTML, and the three figures were redrawn as kit diagrams at 600 wide; all 12 render-check shots were viewed. Linked from `docs/README.md` and `docs/context-budget.md`; a backlog change-log row was added. `scripts/run-checks.sh`: 48/48 pass. The user was away and asked for the work to be finished and a PR raised.

**Repos worked on.** This repo only (docs/).

**PR #75 review.** Sourcery left 12 inline comments, all about accuracy and all carried over from the original explainer (see the launcher). CI is green. The branch also carries 5 unpushed work-item commits from local main.

**V9d probe (started this session).** Comment 12 questions the Codex/Copilot CLI "unattended chains supported" wording. Searched for evidence: `docs/context-budget.md` support matrix says unverified, `work/template-improvement-review` lists V9d as planned but never passed, and there are no codex/copilot rows in the ledger on this machine. The user asked to verify it now, so I scaffolded `work/v9d-chain-probe/` (thresholds via env, `runbook.md`). Run 1 (codex): the user's first command only reset the budget, because `--reset-cap` exits after resetting; the runbook is fixed, and the user is re-running without it. Rolled over at STOP.

**Open.** V9d results (user is running them); merge PR #75 (user); artifact/local-copy decision.


# Session Handoff — 9 (2026-12-05) (session #9: explainer finished, item back to Dormant)

**Summary.** Checked the explainer page in Chrome. All seven vendor cards render. The hero chart curves were clear, but the WARN label sat on top of the "checkpoint (work done)" note, so the label moved above its line (live v5, 1796477842-a45b; re-checked in Chrome). User chose to KEEP the Codex/Copilot CLI "Unattended chains supported" wording (decisions.md). Saved a local copy at `context-decay-explainer.html` (372 lines, matches v5) at the user's request. README Status back to Dormant with the page link; launcher restored to the dormant watch plus item 7 (explainer) and 8 (docs/ question).

**Repos worked on.** None. Only this item's files changed.

**Open questions.** Should the page also go in `docs/`? Asked at the end of s9, not answered yet (see launcher item 8).

**Suggested skills.** None needed while dormant. If the page moves to docs/, read `docs/kit/AUTHORING.md` first.

Learnings:
- To scroll inside the artifact iframe: click blank page area, then press Page_Down/Home. Wheel scroll and `find` don't reach into the iframe. Navigating to the URL again keeps the iframe's scroll position.
- read_artifact with no limit returns the whole clean source (no frame wrapper). That is simpler than the WebFetch recovery in memory when the page is under ~1 MiB.

Inbox: none closed

# Session Handoff — 7 (2026-12-05) (session #7: context-decay explainer artifact)

**Summary.** Ad-hoc Q&A session (started unregistered, bound to this item at rollover) explained context decay, checkpoint and rollover, inventoried every artifact the mechanism creates/uses, and published an explainer page: https://claude.ai/artifact/6iz8kc1PYDvVNZ3fyNeYGK (private to owner; live version 1796477373-1ea3). It has a sawtooth token chart, the measure→warn→hand-off flow diagram, the two doors, artifact tables, and a vendor section: general case (7 steps + dispatcher diagram) then one card per vendor — Claude Code, Codex, Copilot CLI, Copilot VS Code, Gemini CLI, Antigravity, opencode. Facts sourced from docs/context-budget.md, docs/work-directory-conventions.md, context-budget.env.

**Repos worked on.** None — no repo files changed except this item's ledger/launcher/README/decisions. The page source draft lived in a session scratchpad (now stale vs the live version; edit the live artifact, not a local copy).

**Current state.**
- Diagrams 1–3 verified rendering in Chrome (v2). Hero WARN/STOP label move (v3) and the three new vendor cards (v4) are NOT visually verified.
- Open claim: the Codex and Copilot CLI cards say "unattended chains supported". Inference only — session-loop.sh takes --runtime and both have end-of-turn SIGTERM hooks, but no recorded live chain on either runtime.

**Open questions.** Keep the chain claim, soften it to "supported by design, not yet run live", or verify with one `scripts/session-loop.sh <item> --runtime codex` run? (user's call)

**Suggested skills.** claude-in-chrome (visual check), decision-log if the chain wording is decided.

Learnings:
- Artifact page runs in an iframe: Chrome page scroll/JS from the parent can't reach it; use the in-page section nav links to move between sections for screenshots.

Inbox: none closed

# Session Handoff — 2026-08-11 (session #6: dormant watch check + security audit + email history rewrite)

- Watch check: 0 rollovers since session #5; only post-change data point is
  #5's own delta (~4.2K, beats the 6–7K prediction). Fixed launcher count
  baseline 37→40 (4 pre-change completes were miscounted as new); comparison
  triggers at ≥45 total `rollover complete` ledger entries.
- Verified the pasted context-decay research against primary sources via
  Chrome: Pocock dictionary 125K–150K "debated" verbatim; Chroma + RULER
  confirmed (with precision fixes); the research's "better mechanism" is
  largely lifted from the same Anthropic post it critiques, and Pocock's
  dictionary states dilution, not the quadratic story attributed to him.
  Outcome baked into `context-budget.env` header comment (threshold update
  rule + source links) — rejected a prose note in docs/context-budget.md as
  standing-context weight.
- Full secrets/PII audit of the workspace: no secrets in tree, history, env,
  or scripts; no emails/phones/IPs in file content; .gitignore coverage
  verified. Findings: commit-metadata emails on the public repo. User kept
  the yahoo address; work email purged via `git filter-repo` rewrite (12
  commits → noreply), force-pushed. **All SHAs from 2026-07-23 onward
  changed** (e.g. R1–R5 commit `6d637b1`→`23f3b9b`); tree content verified
  identical. Backup bundle (contains old history — delete when satisfied):
  `~/Developer/experiments/ai-workspace-template-pre-filter-backup.bundle`.
  Decision note appended to `decisions.md`.
- USER ACTION PENDING: other machine must `git fetch && git reset --hard
  origin/main` and switch its `git config user.email` off the work address,
  or the leak recurs on its next push.

Suggested skills: `session-rollover` (watch cadence); `decision-log`.

Learnings:
- Pre-rewrite SHAs in older handoff blocks/ledger/backlog rows are stale —
  map via commit message (`git log --all --format='%h %s' | grep`).
- gitleaks/trufflehog not installed on this machine; pattern-grep sweep is
  the fallback (`sk-` pattern false-positives on "disk-state").

# Session Handoff — 2026-08-11 (session #5: rollover-cost analysis + R1–R5 shipped)

- User question (from heavy deployment's F3): why does rollover cost ~20K, how
  to cut it. Wrote `rollover-cost-analysis-2026-08-11.md`: 36 local ledger
  deltas show median ~4.6K (July) → ~11K (Aug), tracking SKILL.md growth
  4.6→12.1KB; floor ~8–10K mechanical + 0–25K deferred bookkeeping; heavy 20K
  is the same curve further along.
- Applied R1–R5 (user-approved), commit `6d637b1` + rollover commit after it:
  `scripts/rollover-prep.sh` one-shot prep (29-assert suite
  `scripts/tests/test-rollover-prep.sh`), SKILL.md 12,074→9,222 bytes,
  write-ahead as standing discipline, ≤40-line handoff-block cap,
  self-sufficiency note (no context-budget.md load mid-rollover).
- Two-axis review (Standards+Spec subagents) findings applied: `--reason`
  infinite-loop fix + T9d, WARN-declined write-ahead branch restored, stale
  step-7 refs fixed (ADR-0007, work-directory-conventions.md). Green:
  29/29 rollover-prep, 27/27 template-instantiation, structure checks.
- Backlog: M18 filed + resolved (archived), scorecard 3/52/4/0/6, change-log
  row. Tier-2 decision note in `decisions.md` (sibling script over
  subcommand; rotate-to-one-block-pre-write).
- First live prep run archived 4 overdue blocks from this file (verified
  lossless vs HEAD). This session then dogfooded the new procedure at STOP
  (~160K after apply+review+commit) — its start→complete ledger delta is the
  first post-change data point for the savings validation.

Suggested skills: `decision-log`; `session-rollover` (measure at unit ends).

Learnings:
- Backlog change-log rows are chronological-ascending (append at table END);
  cards are newest-on-top — easy to get backwards.
- `$c:path` in zsh triggers history-modifier parsing — quote `"$c:path"` in
  `git show` loops.

# Session Handoff — 2026-08-07 (session #4: trims declined, Warp attribution settled, inspector fixed)

**Ran as a background job (worktree `context-decay-s4`), user live mid-session.**

**Trim candidates (mission steps 1–2):** measured live (turn-1 = 43,855 exact).
skill_listing ~4,026 tok is only ~307 tok workspace-controlled (built-ins
~1,511 / user-global skills ~954 / plugins ~872); CLAUDE.md moderate pass
~600–800, aggressive ~1,000–1,300, all with real downsides (non-Claude
runtimes, downloaders, always-on behavioral rules). Full table:
`trim-estimates.md`. **User declined all trims** — bar was "unused AND no
negative implications"; decision note in `decisions.md` (2026-08-07). Don't
re-propose.

**Warp attribution (mission step 3): settled.** hook_success stdout/stderr
never enter model context; only the `content` field does (context-budget
SessionStart hook: content≈stdout and visibly in context; Warp PostToolUse/
Stop: content=0; superpowers SessionStart arrives as separate
hook_additional_context). Residual analysis over two Warp-heavy transcripts:
whole-JSON attribution → median residual −43/−14 with 57–73% turns negative;
content-only → uniform small-positive (median ≈ +155). Fixed both jq measure
sites in `scripts/context-inspect.sh` (hook_success now content-length);
verified: 136 Warp records drop to 0 tok, residuals all small-positive.
Backlog L31 (archive), scorecard 49.

**Learnings (parked):**
- Every session on this machine carries Warp plugin hooks — there is no
  non-Warp control session; residual-delta comparison within a session is
  the usable method.
- Backlog archive has pre-existing duplicate IDs (two L19s, two L20s from
  parallel passes; L-series otherwise runs to L30 — new cards start L31).

---

# Session Handoff — 2026-08-07 (session #3: audit done, snapshot tool + rollover capture shipped)

**Ran as a background job in auto permission mode; rolled at WARN 128.5K.**
Work on branch `worktree-context-decay-snapshot-tool` (worktree), NOT main —
merge required before the successor sees these files.

**Audit (mission step 1–2):** turn-1 = 43,857 exact. Composition:
harness-fixed ~31.6K; skill_listing ~4.0K (largest workspace lever); project
CLAUDE.md ~3.1K; global CLAUDE.md ~1.7K; superpowers SessionStart injection
~1.9K (user-global); agent_listing ~0.8K; memory ~0.1K. Post-turn-1 pulls
~2.5K (deferred MCP tools, mcp_instructions). The user never pasted /context
outputs — superseded by building the tool instead (their call, mid-session).

**Built (user-accepted, plan in `plan-snapshot-tool.md`):**
- `context-inspect.sh --phases` — per-turn diff table: exact delta vs
  attributed est (att/msg/asst) + residual; turns grouped by requestId
  (one turn = several assistant jsonl lines sharing one usage envelope).
  Verified on a 36-turn transcript: residuals small-positive (thinking +
  est error).
- `scripts/context-experiment.sh [--workload <file>]` — headless two-run
  driver (baseline "hi" + workload), prints S1/S2/S3 summary. Live-verified:
  S2=34,063, S3=36,049 (headless baseline is ~10K lighter than interactive —
  fewer connectors/skills).
- `scripts/capture-rollover-options.sh <project>` — mechanical capture of
  the session's permissionMode → `.rollover-options` (user ask: successors
  inherit e.g. auto mode). Live-verified end-to-end: dry-run successor cmd
  carries `--permission-mode auto`. Model deliberately not captured
  (decisions.md 2026-08-07). Wired into session-rollover step 6 + docs.

**Learnings (parked):**
- Worktree sessions write transcripts under the WORKTREE-path slug, and the
  harness *moves* the live transcript file on EnterWorktree — both inspect
  and capture scripts now try `$PWD` slug before workspace-root slug.
- Transcript records `permissionMode` per line ("last wins" is correct;
  stale sibling transcripts can disagree — always pin the live session).
- Backlog: L19 + L20 added and resolved (archive); scorecard 48.

---


**Trigger:** user request during a template-maintenance background session:
a tool an agent can run to analyze context *composition* (baseline vs what
the first message pulls in), feeding future optimization work items.

**What shipped:** `scripts/context-inspect.sh` — resolves the session
transcript ($CLAUDE_CODE_SESSION_ID, else newest for the workspace slug),
prints exact per-turn context totals from the usage envelope, a harness
attachment breakdown split turn-1 vs later (skill_listing, deferred_tools,
mcp_instructions, agent_listing, hook context…), the disk-side
CLAUDE.md/memory stack (harness-injected, absent from transcripts), and the
harness-fixed remainder. Verified on two real transcripts (45.7K/43.9K
turn-1 exact; turn-1 attachments ~10K est — the L29 /context under-report,
now itemized). Doc pointer: context-budget.md → Quickstart — agent.
Claude-runtime transcripts only.

**Learnings (parked):**
- CLAUDE.md / auto-memory / userEmail never appear in the transcript jsonl —
  harness-injected; only attachments + usage are recorded. Any per-component
  audit must combine transcript + disk.
- Workspace-root resolution self-heals post-merge: the script keys on
  `scripts/context-inspect.sh` existing at the git-common root, so worktree
  runs before the merge fall back to the worktree root (memory-slug path
  misses); harmless afterward.

---

<!-- ledger-lineage-restart: the session NUMBERING restarted mid-project.
Blocks above this line (sessions #3-#4, 2026-08-07, and the live ledger's
5-6) are a later lineage than the July blocks below (sessions 3, 4, 4b of
2026-07-23) - the count began again when the project resumed, so "session
3" appears in both lineages. Blocks are still newest-first by date across
this seam; scripts/check-ledger.py restarts its number chain here. -->

# Session Handoff — 2026-07-23 (session 4b: post-rollover continuation — convention migration + ledger analysis pass 2)

Session 4 continued past its rollover (user-driven) and hit **STOP at
153.5K** — the live instance of ledger-analysis finding #5. Work done in
the continuation, all committed & pushed through `fe5072a`:

- `2ed1eec` — pulled `bd40023` (launcher/ledger work-directory convention +
  `create-work-item` skill) and migrated `work/context-decay/` to it
  (README added, purpose headers, this ledger rebuilt newest-on-top).
- `fe5072a` — **ledger analysis pass 2** (`ledger-analysis.md`): pass-1
  numbers confirmed; new findings — subagent fan-out kept a ~208K unit to
  +40K orchestrator growth; post-rollover continuation is the leak. Next
  pass at ~40 entries or first estimate/non-claude rows.

State: `main` clean, pushed. Next: dormant — gates in `next-session.md`.

# Session Handoff — 2026-07-23 (session 4: L13 + L11 remainder)

Backlog is 0 open / 27 resolved; the project is dormant.

## What got done (all committed & pushed, through `a138c6e`)

- `4ac6f49` — **Fix L13**: developer-quickstart session-lifecycle note in
  `docs/context-budget.md` + `SessionStart` registration hook in
  `.claude/settings.json.example` (reads `transcript_path` from the hook
  stdin payload; fails open). Also copied into the user's live gitignored
  `.claude/settings.json` — future Claude sessions here register
  mechanically.
- `7c29476` (pulled from origin, authored downstream) — copilot-vscode
  discovery maps `$VSCODE_TARGET_SESSION_LOG` (a `debug-logs/<id>` dir on
  current builds) to `chatSessions/<id>.jsonl`. `df12f76` reconciled the
  backlog (M10 follow-up row) since the delivering session skipped it.
- `83dcb0a` — **Fix L11 remainder** (subagent-driven: 2 sonnet research
  agents + 1 opus implementer): `codex_discover()` pins
  `rollout-*-$CODEX_THREAD_ID.jsonl` — var live-probed via a real
  `codex exec` session on this machine and confirmed in openai/codex source;
  `copilot_cli_discover()` pins
  `${COPILOT_HOME:-~/.copilot}/session-state/$COPILOT_AGENT_SESSION_ID/events.jsonl`
  (CLI ≥1.0.29 changelog) and drops the nonexistent `sessions/` path.
  Research with citations: `work/context-decay/research/*.md`.

## Decisions (commit trailers + backlog cards)

- Pin runtime-exported ids, mtime only as fallback — settled M10/M11
  reasoning extended to the last two adapters.
- Copilot CLI adapter stays **unverified**: its pin is changelog-sourced,
  not live-probed (CLI not installed here).

## Gotchas worth remembering

- `SessionStart` hook stdout is injected into session context — keep it terse.
- `codex exec` probing works for "what env does runtime X export to its
  shells" questions — it cleared a gate previously assumed machine-blocked.
- Copilot CLI's real state dir is `session-state/` (since 0.0.342), not
  `history-session-state/` (legacy) or `sessions/` (never existed).

## State at rollover / next step

Branch `main` clean, pushed. Registered 41.6K → WARN at 120.7K → rollover at
~125K. Ledger 18 entries (analysis gate ~20 is close). Next: dormant; check
gates in `next-session.md`.

# Session Handoff — 2026-07-23 (session 3: session-pinning fixes)

Session 2's handoff is in git history at `f18b830^..f18b830`.

## What got done (all committed & pushed)

- `03c19d3` — **Fix M10+M11**: session discovery pinned to runtime-exported
  ids over newest-mtime. M10 (reported live from a downstream copilot-vscode
  session: false STOP from a stale sibling log) — `copilot_vscode_discover`
  prefers `$VSCODE_TARGET_SESSION_LOG`. M11 — `claude_discover` pins
  `$CLAUDE_CODE_SESSION_ID.jsonl`; differential-verified (stale transcript
  touched newest in the same shell call: unpinned register binds it, pinned
  binds the live session).
- `f1eb1b1` — **Fix M12+L12, L11 part**: `register --runtime gemini`
  truncates the shared workspace telemetry log after binding it (fixture
  lifecycle-verified: stale 140K WARN → 0 after register → appended response
  reads exact); `gemini_measure` reports `0 estimate` when no logs exist;
  codex any-project fallback removed (fails rather than bind another
  project's rollout); single-session-per-runtime limitation documented.
- Backlog: M10, M11, M12, L12 resolved; L11 open (machine-gated remainder);
  **L13 opened at rollover** — registration lifecycle is agent-documented
  only; fix queued as the next session's first task.

## Decisions (captured in commit trailers + backlog cards)

- Authoritative session-id pin where the runtime exports one; mtime only as
  fallback (rejected: mtime-only — lazy flushes / concurrent sessions lie).
- Gemini: truncate-at-register over OTLP session-id filtering (CLI exports
  no session id to match against).

## Gotchas worth remembering

- Claude transcripts re-flush every turn: mtime differential tests must
  touch-and-measure in a single shell call or the live session instantly
  regains newest mtime.
- `check` reads the registry pin (M9 fix); only `register` re-discovers —
  test discovery changes via `register`, not `check`.

## State at rollover / next step

Registered at 41.6K, WARN hook fired at ~126K mid-turn (live demo of layer
1), rollover started at 133K. Ledger 13 entries, all claude/exact. Next:
land L13.
