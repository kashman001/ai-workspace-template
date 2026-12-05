<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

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

