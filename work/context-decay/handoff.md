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

**Open.** Merge PR #75 (user). Whether to retire the claude.ai artifact and the local `context-decay-explainer.html` or keep them in sync is still undecided.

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
