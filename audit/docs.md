# Prompt audit — `docs/` (excluding `docs/archive/`)

> **Status: PARTIAL.** The session ran out of context budget partway through.
> The findings below cover the files listed under "Read in full". The files
> under "Not yet audited" got the signal greps only (Step 4) and still need a
> full read. To resume, start a fresh session with
> `/claude-api prompt-audit on docs/, leaving out docs/archive/, saved to audit/docs.md`.
> Read this file first, skip the files already read, and add the new findings here.

## Assumptions (Step 0)

- **Project root:** `/Users/kashif/DevStuff/ai-workspace-template` (the working directory; `.git` checked: a plain directory, owned by the current user, no symlinks, no `commondir`/`alternates`/`.mailmap`, and no include, mailmap or refstorage keys in `.git/config`). Git history was available (git 2.54).
- **Scope:** every file under `docs/` except `docs/archive/` (69 files). Neither `docs/` nor `docs/archive/` is a symbolic link, and nothing under `docs/` is a symbolic link. Files outside `docs/` were not audited. They were opened only to check claims the docs make (scripts, `work/` paths, `.github/workflows/checks.yml`).
- **Target model:** Claude Opus 5.5. These are a coding agent's instruction files, so they are audited against the model running this audit. No file in scope pins its own model.
- **What kind of surface:** agent instruction docs (the files `CONTEXT.md` sends agents to) plus human-facing pages and records. ADRs (`template-adr/`, `adr/`), dated design specs and plans (`superpowers/`), and the HTML pages are records or human pages, not instructions. History in them is correct, so they got the greps only and are not judged by the history-narrative row.
- `context-budget.env` and `plan-tiers.env` match the `.env` exclusion. Values the docs quote from them (for example `ROLLOVER_RELAUNCH`) were checked by name only, not against the file contents.
- .env files, credential files, private keys, and a coding agent's settings and MCP files are outside this audit, so a prompt or model ID kept in one may not have been checked.
- No non-Anthropic provider code in scope. The model names in `operational-knowledge.md` (Codex/Copilot/Gemini) are about what those CLIs can run, not dated prompting.

## Summary

Group 1 (dated prompt text) is essentially clean. The greps found no all-caps emphasis, no `!!`, no trait claims, no "be careful/thorough" boosters, no reasoning scaffolds and no word caps in the instruction docs. The findings are almost all **Group 2: stale facts and history narratives**, where the docs now say something the scripts no longer do. The three with the most impact:

1. **`operational-knowledge.md` tells agents to work around two mechanisms that no longer exist.** One is a one-file-per-runtime registry; it is now session-keyed, and the scripts delete the old file as "legacy". The other is a `.active-session` lock with `role=primary`/`auxiliary` stamps, now listed among the old files `import-session-seq.sh` cleans up. An agent that follows those entries debugs or takes over against state that isn't there.
2. **`plans.md` sizes a plan node against the old WARN threshold.** It says a node gets "roughly 60K of real budget below WARN". With WARN at 160K and a ~60K baseline, that is now ~100K, so plans get cut into nodes that are too small.
3. **`context-budget.md` has dead pointers.** Three paths carry a `repos/ai-workspace-template/` prefix the files don't have, one cross-reference names a section that doesn't exist, two evidence files are gone, and the "~9K tokens" read warning is about half the file's real size.

Counts: Group 1 — 0 (1 Group 1 phrasing issue folded into F12). Group 2 — 14 with an edit proposed, 4 flags. Group 3 (tool descriptions) — not applicable, since `docs/` holds no tool definitions. Group 4 (request config) — not applicable, since `docs/` holds no request-building code.

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.

## Inventory (Step 1)

**Read in full and audited:** `README.md`, `stakes-to-ceremony.md`, `zoom-model.md`, `work-directory-conventions.md`, `context-budget.md`, `operational-knowledge.md`, `plans.md`, `inbox.md`, `agent-onboarding-check.md`, `service-access.md`, `mcp-setup.md`, `system-design.md`, `repos-registry.md`, `repo-context/README.md`, `repo-context/_templates/{api,code-structure,design}.md`, `runbooks/{README,authentication,glossary-migration,adr-namespace-migration}.md`.

**Not yet audited (greps only, no full read):** `runbooks/dependencies.md`, `runbooks/remote-ide.md`, `remote-ide.md`, `agents/issue-tracker.md`, `kit/AUTHORING.md`, `kit/DIAGRAMS.md`, `adr/README.md`, `adr/0000-template.md`, `postmortems/README.md`, `postmortems/0000-template.md`, `for-non-engineers.md`, `template-usage.md`, `workspace-setup.md`, `recommended-tooling.md`, `workspace-structure.md` (1,209 lines; the largest instruction doc left), and the "Maintaining this backlog" section of `template-workspace-backlog.html`.

**Records and human pages (greps only, by design):** `template-adr/*`, `superpowers/specs/*`, `superpowers/plans/*`, `*.html` (except the backlog maintenance section above), `kit/*.{css,js,sh}`, `.nojekyll`.

**Searches:** the Step 4 signal greps for Groups 1–3 and the 1d/2 signals were run over every file in scope (`docs/archive/` excluded) with the shell's `grep`. That `grep` may skip files listed in `.gitignore`.

## Findings

### F1 — Registry entry describes the old one-file-per-runtime registry
- **Location:** `docs/operational-knowledge.md:26-42`
- **Evidence:** "the registry is one file per *runtime* (`.context-budget/session-claude.json`) … Root fix (session-keyed state) is designed in `work/automatic-session-rollover/relaunch-analysis.md`."
- **Pattern:** Group 2, Volatile specifics (a claim the repository contradicts).
- **Why obsolete:** `scripts/context-budget.sh:512,546,641` read and write `.context-budget/sessions/<runtime>-<session-id>.json`, and `:1023` deletes `session-$RUNTIME.json` as the "legacy scalar registry". `docs/context-budget.md:962` documents the session-keyed registry as current. The "root fix" has shipped, so this Cause and Rule describe a failure that can no longer happen in that form.
- **Confidence:** High. **Action:** `rewrite` (see hunk).

### F2 — A retired entry still gives instructions for a lock that no longer exists
- **Location:** `docs/operational-knowledge.md:425-463`
- **Evidence:** "> **Retired (Stage 4, TADR-0010):** the lock is gone … Kept for the attach-session history." It is followed by instructions about `.active-session`, `role=primary`, `auxiliary`, and `--takeover` stamping the holder `superseded`.
- **Pattern:** Group 2, Volatile specifics + History narratives.
- **Why obsolete:** `docs/context-budget.md:432` says "No roles, no locks, no stamps", and `scripts/import-session-seq.sh:46` lists `.active-session` in `OLD_FILES`. The body still tells an agent when to "reach for" a takeover by lock semantics (`role=primary`, three-hour staleness) that the current `register` doesn't use. A retirement banner doesn't stop a model from acting on the imperatives under it.
- **Confidence:** High. **Action:** `remove`. If the history matters, move it to `docs/postmortems/` per the doc's own line 23.

### F3 — Three paths carry a `repos/ai-workspace-template/` prefix that doesn't exist
- **Location:** `docs/context-budget.md:258`, `:795`, `:1044`
- **Evidence:** `repos/ai-workspace-template/work/automatic-session-rollover/issues/08-per-role-thresholds.md`, `…/smoke-test-copilot.md`, `…/issues/01-vscode-agent-mode-hooks.md`
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** none of the three exists at that path. All three exist under `work/automatic-session-rollover/` (checked with `ls -d`).
- **Confidence:** High. **Action:** `rewrite` (drop the prefix).

### F4 — Cross-reference to a section that doesn't exist
- **Location:** `docs/context-budget.md:815-816`
- **Evidence:** "(see "Multi-session model" above; shipped 2026-08-05)"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** no heading named "Multi-session model" exists in the file or anywhere in `docs/` (this line is the only match). The session-keyed registry it means is described under "Session registration".
- **Confidence:** High. **Action:** `rewrite`.

### F5 — The "don't read whole" token estimate is about half the file's real size
- **Location:** `docs/context-budget.md:40`
- **Evidence:** "**Agents — don't read this file whole (~9K tokens).**"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** the file is 76,721 bytes, about 19K tokens by the bytes÷4 rule the same doc uses (`:787`). The figure is the number an agent uses to decide whether to read the whole file, so understating it by half defeats the warning.
- **Confidence:** High. **Action:** `rewrite`.

### F6 — Node sizing uses the old WARN threshold
- **Location:** `docs/plans.md:48-51`
- **Evidence:** "the harness baseline … takes ≈60K tokens before any work, so a node gets roughly 60K of real budget below WARN."
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** WARN is 160K (`docs/context-budget.md:211,269`; raised from 120K per `:220`). 160K − 60K ≈ 100K. The "60K" figure is the arithmetic for the old 120K WARN. Agents writing plans from this will size nodes at about 60% of the room they have.
- **Confidence:** High. **Action:** `rewrite`.

### F7 — Two evidence pointers name files that are gone
- **Location:** `docs/context-budget.md:110`, `:1037`
- **Evidence:** "`work/context-decay/copilot-vscode-hook-research-findings.md`"; "(as `work/context-decay/ledger-analysis.md` did here)"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** neither file exists. `ledger-analysis.md` was deleted in `a8789c4` ("clean day-1 state"), and the first path has no git history at all.
- **Confidence:** High. **Action:** `rewrite` (drop the pointers; keep the instruction at `:1037`).

### F8 — The zoom budget calls 200K the "usable window"
- **Location:** `docs/zoom-model.md:17`
- **Evidence:** "Budget figures assume the ~200K usable window (`docs/context-budget.md`)"
- **Pattern:** Group 2, Instructions that contradict each other.
- **Why obsolete:** `docs/context-budget.md:214-223` says the windows are 1M (Claude Code compacts near 367K) and that 200K is the STOP threshold, not a window. The number is right but the label is wrong, and a reader who checks the cited doc finds the contradiction.
- **Confidence:** Medium. **Action:** `rewrite`.

### F9 — The ledger example shows the old threshold
- **Location:** `docs/context-budget.md:1020`
- **Evidence:** `"threshold":150000`
- **Pattern:** Group 2, Volatile specifics. Examples are copied, so a stale number spreads.
- **Why obsolete:** STOP is 200000 (`:210`).
- **Confidence:** Medium. **Action:** `rewrite`.

### F10 — The opening claim contradicts the file's own threshold evidence
- **Location:** `docs/context-budget.md:8-9` against `:220-228`
- **Evidence:** "LLM performance degrades as context grows … regardless of advertised window size" vs. "A live recall probe found no drop for Opus 5.5 from 50K to 300K or Sonnet 5.5 at 150K and 300K … Haiku 5.5 (the only model that degraded in the probe)"
- **Pattern:** Group 2, Instructions that contradict each other (two lines of one file).
- **Why obsolete:** the file's own evidence (TADR-0016) says degradation depends on the model, so the blanket claim is unsupported. The STOP threshold is still worth keeping for cost and as a safeguard. The rewrite keeps the rule and states the reason correctly.
- **Confidence:** Medium. **Action:** `rewrite`.

### F11 — Copilot VS Code auto-register paragraph is a history narrative
- **Location:** `docs/context-budget.md:99-110`
- **Evidence:** "**This auto-register is CONFIRMED working** (verified 2026-08-11 …) … The earlier s78/s79 "DEAD END" finding was a false negative … Fixed by moving the registration block above the measurement guard (commit 27010c7 …)"
- **Pattern:** Group 2, History narratives (past tense, session IDs, a commit hash) + 1a (caps emphasis).
- **Why obsolete:** the rule that matters is that the hook auto-registers and needs no settings entry, with manual register as a fallback. The archaeology costs tokens on every read and gives no instruction.
- **Confidence:** Medium. **Action:** `rewrite`.

### F12 — The Copilot VS Code under-count warning: the fact is load-bearing, the wording is dated
- **Location:** `docs/context-budget.md:120-131`
- **Evidence:** "**⚠️ … Confirmed 2026-08-11 (R11 s84 + s85) … do NOT trust a low mid-session `record` value … roll over on the WORK-UNIT boundary"
- **Pattern:** 1a (caps emphasis) + Group 2, History narratives.
- **Why obsolete:** the failure is real and stays: the token file flushes on its own cadence, so a reading can be far below the true count. Current models over-apply all-caps emphasis, and the session IDs don't help the reader. The rewrite keeps the mechanism, the size of the error and the rule, in plain words.
- **Confidence:** Medium. **Action:** `rewrite`.

### F13 — The superseded worktree entry keeps a retired bullet
- **Location:** `docs/operational-knowledge.md:253-272`
- **Evidence:** "> **Superseded by fix (2026-08-06, session 19, issue 05)** …" and "- Never auto-relaunch a rollover successor from inside a worktree … *(Retired by the fix above.)*"
- **Pattern:** Group 2, Time-sensitive content / History narratives.
- **Why obsolete:** the entry says only its first bullet still applies, but it keeps an imperative "Never …" bullet that the launcher now handles itself (`context-budget.md:678-681`). The model has to reconcile a rule with its own retirement note.
- **Confidence:** Medium. **Action:** `rewrite` (keep only the live rule).

### F14 — The worktree transcript path names another machine's checkout
- **Location:** `docs/operational-knowledge.md:66-69`
- **Evidence:** "`…-experiments-ai-workspace-template--claude-worktrees-<name>/`. Consequences (observed 2026-08-05, session 7):"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** the slug depends on the checkout path. On this machine it would start `-Users-kashif-DevStuff-…`, so a literal path from the origin machine misleads anyone who greps for it.
- **Confidence:** Medium. **Action:** `rewrite`.

### Flags (no edit proposed)

- **F15 — Three figures for the session-start floor.** `operational-knowledge.md:55` (~44.7K, 2026-08-06), `context-budget.md:222` (50–58K), `plans.md:50` (≈60K). Each is a dated measurement, so history can't say which one to keep. Suggest one figure, with its date, in one place (probably `context-budget.md` → Thresholds), and pointers from the other two. Low.
- **F16 — Session and backlog IDs used as provenance inside instructions.** `context-budget.md:197` (backlog L49), `:520` (s18), `:592` (Backlog L96), `plans.md:240` (card L48). These are harmless, but the reader can't resolve them without the backlog archive. This is the History-narratives row at low confidence, since the IDs are short and some readers do follow them. Low.
- **F17 — A personal cloud project ID in a template doc.** `operational-knowledge.md:162` names one machine's default gcloud project. It is not a credential, and it doesn't match an audit pattern. It's listed because the template is meant to be cloned. Out of pattern scope.
- **F18 — The same blanket claim as F10 is in `CONTEXT.md`.** The "Context Budget" section says "regardless of advertised window size". `CONTEXT.md` is outside the requested scope, so no edit is proposed. If you take F10, apply the same wording there.

## Proposed diff

One finding per hunk. Nothing has been applied. Under Group 2, the edits for stale facts and contradictions are proposals for you to confirm, not applied.

```diff
# F1
--- a/docs/operational-knowledge.md
+++ b/docs/operational-knowledge.md
@@ -32,11 +32,9 @@
 **Symptom:** `record`/`check` report far fewer tokens than the in-band hook
 (e.g. 47K OK vs 128K WARN), citing another session's artifact. **Cause:** the
-registry is one file per *runtime* (`.context-budget/session-claude.json`);
-any concurrent same-runtime session in this workspace (including a
-background agent) overwrites it at register, and non-register commands
-prefer the registry over re-discovery. **Rule:** if another session may have
-registered since yours did, pass your own transcript explicitly
-(`--transcript "$HOME/.claude/projects/<slug>/<session-id>.jsonl"`), or
-re-run `register` (it always re-discovers and `CLAUDE_CODE_SESSION_ID` pins
-your own artifact). Root fix (session-keyed state) is designed in
-`work/automatic-session-rollover/relaunch-analysis.md`.
+registry is now session-keyed (`.context-budget/sessions/<runtime>-<id>.json`),
+so a concurrent session no longer overwrites yours; a mismatch now means the
+command resolved a different session (no id var, or a re-keyed transcript —
+see the next two entries). **Rule:** read `artifact=` in the output; if it is
+not yours, pass `--session-id <own id>` or `--transcript <path>`.

# F2
--- a/docs/operational-knowledge.md
+++ b/docs/operational-knowledge.md
@@ -425,39 +425,0 @@
-## A fork leaves the work-item lock naming the pre-fork session id
-
-**Last confirmed:** 2026-09-21
-
-> **Retired (Stage 4, TADR-0010):** the lock is gone. …
-… (whole entry, through line 463)

# F3
--- a/docs/context-budget.md
+++ b/docs/context-budget.md
@@ -258 +258 @@
-`repos/ai-workspace-template/work/automatic-session-rollover/issues/08-per-role-thresholds.md`.
+`work/automatic-session-rollover/issues/08-per-role-thresholds.md`.
@@ -795 @@
-… evidence: `repos/ai-workspace-template/work/automatic-session-rollover/smoke-test-copilot.md`. …
+… evidence: `work/automatic-session-rollover/smoke-test-copilot.md`. …
@@ -1044 +1044 @@
-  (`repos/ai-workspace-template/work/automatic-session-rollover/issues/01-vscode-agent-mode-hooks.md`).
+  (`work/automatic-session-rollover/issues/01-vscode-agent-mode-hooks.md`).

# F4
--- a/docs/context-budget.md
+++ b/docs/context-budget.md
@@ -815,2 +815,2 @@
-**Remaining limitation — gemini only.** The session-keyed registry (see
-"Multi-session model" above; shipped 2026-08-05) lets concurrent sessions of
+**Remaining limitation — gemini only.** The session-keyed registry (see
+"Session registration" below) lets concurrent sessions of

# F5
--- a/docs/context-budget.md
+++ b/docs/context-budget.md
@@ -40 +40 @@
-> **Agents — don't read this file whole (~9K tokens).** Pick your section from
+> **Agents — don't read this file whole (~19K tokens).** Pick your section from

# F6
--- a/docs/plans.md
+++ b/docs/plans.md
@@ -48,4 +48,4 @@
 **Sizing.** A node is sized to one session, and a session has less room than
 the WARN threshold suggests: the harness baseline (system prompt, tool
-schemas, skill list) takes ≈60K tokens before any work, so a node gets
-roughly 60K of real budget below WARN. In the dogfood, one standard-tier seam
+schemas, skill list) takes ≈60K tokens before any work, so a node gets
+roughly 100K of real budget below the 160K WARN. In the dogfood, one standard-tier seam

# F7
--- a/docs/context-budget.md
+++ b/docs/context-budget.md
@@ -109,2 +109 @@
-(fix-B prefixed form below) is retained only as a fallback for hook-less
-contexts (e.g. hooks disabled by enterprise policy). Full evidence:
-`work/context-decay/copilot-vscode-hook-research-findings.md`.
+(fix-B prefixed form below) is retained only as a fallback for hook-less
+contexts (e.g. hooks disabled by enterprise policy).
@@ -1036,2 +1036,2 @@
-otherwise dirty the tree every session. It is not regenerable — when mining it
-for analysis, commit a deliberate dated snapshot (as
-`work/context-decay/ledger-analysis.md` did here), never the live append-file.
+otherwise dirty the tree every session. It is not regenerable — when mining it
+for analysis, commit a deliberate dated snapshot, never the live append-file.

# F8
--- a/docs/zoom-model.md
+++ b/docs/zoom-model.md
@@ -17 +17 @@
-Budget figures assume the ~200K usable window (`docs/context-budget.md`),
+Budget figures assume the 200K STOP threshold (`docs/context-budget.md`),

# F9
--- a/docs/context-budget.md
+++ b/docs/context-budget.md
@@ -1020 +1020 @@
- "method":"exact","threshold":150000,"status":"OK","cache_read_share":0.93,
+ "method":"exact","threshold":200000,"status":"OK","cache_read_share":0.93,

# F10
--- a/docs/context-budget.md
+++ b/docs/context-budget.md
@@ -8,5 +8,6 @@
-LLM performance degrades as context grows (the "dumb zone" — STOP at 200K by
-default) regardless of advertised window size. This workspace measures every agent session's live
+A long context costs more on every turn and, on some models, degrades quality
+(see "Thresholds" for what the probe found per model); the "dumb zone" STOP sits
+at 200K by default, well below advertised windows. This workspace measures every agent session's live

# F11
--- a/docs/context-budget.md
+++ b/docs/context-budget.md
@@ -99,12 +99,6 @@
-the hook payload on the first `SessionStart`/`Stop`). **This auto-register is
-CONFIRMED working** (verified 2026-08-11, VS Code 1.132.0): `.github/hooks/` is
-a DEFAULT `chat.hookFilesLocations` location, so no settings entry is needed and
-the hook loads and fires on every session. The earlier s78/s79 "DEAD END"
-finding was a false negative — … (commit 27010c7;
-`register` handles a missing artifact as `method=deferred`). Manual registration
+the hook payload on the first `SessionStart`/`Stop`). `.github/hooks/` is a
+default `chat.hookFilesLocations` location, so no settings entry is needed and
+the hook fires on every session. `SessionStart` can fire before VS Code
+creates the token file; `register` records that as `method=deferred` and
+measures once the file exists. Manual registration

# F12
--- a/docs/context-budget.md
+++ b/docs/context-budget.md
@@ -120,12 +120,8 @@
-> **⚠️ Copilot VS Code — the `record`/`check` reading can lag the TRUE count by
-> a wide margin under tool-heavy sessions.** Confirmed 2026-08-11 (R11 s84 +
-> s85): `method=exact` returned a flat `52480` (34%) for an entire wave-scale
-> session (30 sub-agents) while the real count was `232996` (155%, past STOP) —
-> … do NOT trust a low mid-session `record`
-> value to mean you have headroom. Practical rule: at a wave-scale boundary,
-> roll over on the WORK-UNIT boundary regardless of the reported %, and have the
-> user confirm the number against the VS Code UI if it matters.
+> **Copilot VS Code — mid-session readings can be far below the true count.**
+> The `chatSessions/<sid>.jsonl` token file flushes on the runtime's own cadence,
+> not per turn; one tool-heavy session read a flat 52K while it was at 233K.
+> The `Stop`-event hook carries the settled count and is the reliable STOP signal.
+> After a large fan-out, roll over at the work-unit boundary whatever `record`
+> reports, and check the VS Code UI when the number matters.

# F13
--- a/docs/operational-knowledge.md
+++ b/docs/operational-knowledge.md
@@ -253,20 +253,8 @@
-> **Superseded by fix (2026-08-06, session 19, issue 05):** coordination
-> scripts now anchor … The first bullet below still
-> applies to *tracked* files (scripts, hooks): ship, then pull.
-
-Background/worktree sessions push tracked work to `origin/main` while the
-… (both bullets)
+Coordination state is anchored to the repository (`docs/context-budget.md` →
+"Worktrees"), so registry, records and ledger written from a worktree land in
+the main checkout. Tracked files are different: anything the user's live
+session executes (statusline script, hooks) updates only after
+`git pull --ff-only` in the main checkout — ship, then have the user pull.

# F14
--- a/docs/operational-knowledge.md
+++ b/docs/operational-knowledge.md
@@ -66,4 +66,4 @@
 Claude Code stores the live transcript under `~/.claude/projects/<cwd-slug>/<session-id>.jsonl`,
 keyed by the session's cwd. `EnterWorktree` changes the cwd, so the transcript
-**moves** to `…-experiments-ai-workspace-template--claude-worktrees-<name>/`.
-Consequences (observed 2026-08-05, session 7):
+**moves** to `<cwd-slug>--claude-worktrees-<name>/`.
+Consequences:
```

Hunks F2, F11 and F13 abbreviate the removed lines with `…`. The line numbers are exact, so apply them by hand or by line range, not as a literal patch.

## Verification (Step 7, for you)

- F1–F7, F9: re-check each path or figure (`ls -d <path>`; `wc -c docs/context-budget.md`; `grep -n '^## ' docs/context-budget.md`). `scripts/tests/test-doc-consistency.sh` pins the verb and reason-code lists in `context-budget.md`. Run it after editing that file. None of the hunks above touch those lists.
- F2, F13: after removing them, `grep -rn 'active-session\|Retired by the fix' docs` should find nothing outside `docs/archive/`.
- Out-of-band check before any removal: nothing in `scripts/` matches the removed text; `scripts/tests/test-context-budget-registry.sh` tests behavior, not the doc.
