# Prompt audit — `docs/` (excluding `docs/archive/`)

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

The rest of the files repeat the pattern: copies that drifted from their source (the "copy verbatim" principles in `workspace-structure.md`, the required-tools table in `recommended-tooling.md`), a skill named in the backlog's maintenance rules that doesn't exist (`to-issues`), and claims that skills are optional installs when they are vendored.

Counts: Group 1 — 0 (1 Group 1 phrasing issue folded into F12). Group 2 — 28 with an edit proposed (F1–F14, F19–F22, F25–F34), 9 flags (F15–F18, F23, F24, F35–F37). Group 3 (tool descriptions) — not applicable, since `docs/` holds no tool definitions. Group 4 (request config) — not applicable, since `docs/` holds no request-building code.

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.

## Inventory (Step 1)

**Read in full and audited:** `README.md`, `stakes-to-ceremony.md`, `zoom-model.md`, `work-directory-conventions.md`, `context-budget.md`, `operational-knowledge.md`, `plans.md`, `inbox.md`, `agent-onboarding-check.md`, `service-access.md`, `mcp-setup.md`, `system-design.md`, `repos-registry.md`, `repo-context/README.md`, `repo-context/_templates/{api,code-structure,design}.md`, `runbooks/{README,authentication,glossary-migration,adr-namespace-migration}.md`.

**Read in session 2:** `workspace-structure.md` lines 1–900 (F19–F24; every path checked).

**Read in session 3:** `workspace-structure.md` lines 900–1209, `recommended-tooling.md`, `agents/issue-tracker.md`, `kit/AUTHORING.md`, `kit/DIAGRAMS.md`, `adr/README.md`, `adr/0000-template.md`, `postmortems/README.md`, `postmortems/0000-template.md`, `runbooks/dependencies.md`, `runbooks/remote-ide.md`, `remote-ide.md`, `for-non-engineers.md`, `template-usage.md`, `workspace-setup.md`, and the "Maintaining this backlog" section of `template-workspace-backlog.html` (F25–F37). Commands and flags were checked by reading `scripts/` (`setup.sh`, `check-dependencies.sh`, `remote-ide.sh`, `rcode`, `onboard-repo.sh`, `run-checks.sh`, `git-hooks/pre-commit`, `lib/session-lib.sh`), never by running them. `~/`-relative paths in `recommended-tooling.md` and the URLs are not checked: they are outside the repository. `kit/*`, `adr/*` and `postmortems/*` had no findings.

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

### F19 — Vendored-skill counts disagree with the catalog
- **Location:** `docs/workspace-structure.md:366-369`
- **Evidence:** "nine lifecycle skills from [addyosmani/agent-skills] … and seven from [pstack]"
- **Pattern:** Group 2, Volatile specifics + Instructions that contradict each other.
- **Why obsolete:** `skills/vendored-skills.md:16,21` say eight and ten, and the catalog lists eight Addy Osmani and ten pstack skills. `docs/recommended-tooling.md:241-243` also says eight and ten.
- **Confidence:** High. **Action:** `rewrite`.

### F20 — The scripts tree says the sync script refreshes only the Matt Pocock skills
- **Location:** `docs/workspace-structure.md:627`
- **Evidence:** "`sync-vendored-skills.sh` # Refresh the vendored Matt Pocock skills from an upstream clone"
- **Pattern:** Group 2, Instructions that contradict each other.
- **Why obsolete:** the same file at `:371-372` says it is "one script for all three upstreams". `skills/vendored-skills.md:30` names the keys `mattpocock`, `addyosmani`, `pstack`, and the script handles the other two (14 matches).
- **Confidence:** High. **Action:** `rewrite`.

### F21 — The layout lists a `.claude/skills/` directory that doesn't exist
- **Location:** `docs/workspace-structure.md:131`
- **Evidence:** "`.claude/` # Claude Code project config (commands/, agents/, skills/ checked in; settings gitignored)"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** `.claude/skills/` doesn't exist, and no script creates it. The same file's own `.claude/` tree (`:233-237`) and its checked-in table (`:867`) list only `agents/` and `commands/`. The line also says settings are gitignored, but `.claude/settings.json` is committed (`:236`, `:865`). Only `settings.local.json` is ignored.
- **Confidence:** High. **Action:** `rewrite`.

### F22 — The entrypoint table and layout leave out `GEMINI.md`
- **Location:** `docs/workspace-structure.md:108-109`, `:166-170`
- **Evidence:** the layout and the "Agent Entrypoints" table list only `CLAUDE.md` and `AGENTS.md` as symlinks.
- **Pattern:** Group 2, Instructions that contradict each other.
- **Why obsolete:** `GEMINI.md -> CONTEXT.md` exists in the repo root, `setup.sh` creates it (`:643`), and the same file lists it at `:743` and `:848`. `CONTEXT.md` names all three symlinks. An agent that builds a workspace from this map (the Appendix tells it to copy the map verbatim) skips the Gemini entrypoint.
- **Confidence:** Medium. **Action:** `rewrite`.

### F25 — The "copy verbatim" Coding Principles have drifted from `CONTEXT.md`
- **Location:** `docs/workspace-structure.md:909-923` (and the Appendix rule at `:1034-1039` that says to copy them verbatim)
- **Evidence:** "4. **Goal-driven execution.** Define verifiable success criteria; loop until verified."
- **Pattern:** Group 2, Instructions that contradict each other.
- **Why obsolete:** `CONTEXT.md` item 4 goes on: "Report only the commands you actually ran; pending is pending and a skip is a skip, never a pass. A new check counts only once seen to fail on a bad case." That text came in with fa7d5f4 (2026-10-09), so `CONTEXT.md` is the newer passage. A workspace scaffolded from the Appendix copies the older four principles. The Context Discipline section matches.
- **Confidence:** High. **Action:** `rewrite` (match `CONTEXT.md`).

### F26 — The bootstrap Appendix creates only two entrypoint symlinks
- **Location:** `docs/workspace-structure.md:1049-1050`, `:1076-1077`
- **Evidence:** "**Use symlinks** for agent entrypoints (`CLAUDE.md`, `AGENTS.md` → `CONTEXT.md`)"
- **Pattern:** Group 2, Instructions that contradict each other.
- **Why obsolete:** the Appendix's own preconditions ask which runtimes are in use and name Gemini (`:988-990`). `CONTEXT.md` and `setup.sh` treat `GEMINI.md` as the third symlink. Same gap as F22, in the Appendix rather than the map.
- **Confidence:** Medium. **Action:** `rewrite`.

### F27 — The tracker doc calls vendored skills optional installs
- **Location:** `docs/agents/issue-tracker.md:126-130`
- **Evidence:** "Engineering-practice skills it pairs with (`tdd`, `diagnosing-bugs`, `grilling`, `domain-modeling`) are recommended but optional — install pointers in `docs/recommended-tooling.md`."
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** all four ship at `skills/<name>/SKILL.md`. `docs/recommended-tooling.md:185-186` says "The full curated set is vendored into this repo … with zero setup", and `:224` calls vendoring the default path. An agent that follows the line looks for an install step that doesn't exist.
- **Confidence:** High. **Action:** `rewrite`.

### F28 — "Required for everyone" leaves out three things the check requires
- **Location:** `docs/recommended-tooling.md:19-29`
- **Evidence:** "`scripts/check-dependencies.sh` (`req` lines) and `scripts/check-service-access.sh` (required block) are the machine-readable manifest — they exit 1 while anything below is missing" — the table lists `git`, `gh`, `jq` and the hook wiring.
- **Pattern:** Group 2, Instructions that contradict each other.
- **Why obsolete:** `scripts/check-dependencies.sh` also fails on `gitleaks` (`:65`, a `req` line), on a `ps` without `-o lstart= -p` (`:40-43`) and on `core.hooksPath` not set (`:66-69`). `docs/runbooks/dependencies.md:27-29` lists all three as required. The table claims to mirror the manifest and doesn't.
- **Confidence:** High. **Action:** `rewrite` (add three rows).

### F29 — The prune step leaves out the per-item session records
- **Location:** `docs/template-usage.md:170-173`
- **Evidence:** "Nothing the scripts or skills depend on lives there: runtime state (the context-budget measurement ledger, session registrations) lives in the gitignored `.context-budget/`"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** since TADR-0010 each item's owner record is `work/<item>/session-state.json` (gitignored, `.gitignore:36-40`), read by `scripts/lib/session-lib.sh`. The prune command `git rm -r work/*/` (`:197`) removes only tracked files, so these untracked records and their `.lock` files stay behind and keep the maintainer's directories in place.
- **Confidence:** Medium. **Action:** `rewrite`.

### F30 — `template-usage.md` sends agents to the degraded bootstrap path
- **Location:** `docs/template-usage.md:4`, `:232-234`
- **Evidence:** "includes step-by-step **Agent Bootstrap Instructions** — point an agent at that section to scaffold or extend a workspace."
- **Pattern:** Group 2, Instructions that contradict each other.
- **Why obsolete:** `docs/workspace-structure.md:963-973` titles that section "(degraded path)": it produces stubs, `skills/` empty, and says "Use it only when cloning is impossible." This file is the clone path it recommends.
- **Confidence:** Medium. **Action:** `rewrite`.

### F31 — `setup.sh --clone-repos` doesn't populate `references/`
- **Location:** `docs/workspace-setup.md:96`
- **Evidence:** "| `repos/*`, `references/*` | no (clones) | populated by `setup.sh --clone-repos` |"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** `scripts/setup.sh:127-140` clones only the URLs in `docs/repos-registry.md` into `repos/`. The script never mentions `references`.
- **Confidence:** High. **Action:** `rewrite`.

### F32 — The backlog's maintenance rules name a skill that doesn't exist
- **Location:** `docs/template-workspace-backlog.html:133-134`
- **Evidence:** "Tip: the matching skill for turning these into real tracked issues is `to-issues` (see docs/recommended-tooling.md)"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** there is no `skills/to-issues/`, and `recommended-tooling.md` doesn't mention it. The skill is `to-tickets`, and it writes to whatever tracker `docs/agents/issue-tracker.md` sets up (local markdown by default), so moving cards to GitHub Issues first needs `setup-matt-pocock-skills` (`recommended-tooling.md:318-322`). `CONTEXT.md` sends agents to this section.
- **Confidence:** High. **Action:** `rewrite`.

### F33 — "Six terms" heads a list of seven
- **Location:** `docs/for-non-engineers.md:68`
- **Evidence:** "## Glossary — the six terms you actually need"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** the list under it has seven entries (Work item, Launcher, Ledger, Rollover, ADR, Backlog card, Plan).
- **Confidence:** High. **Action:** `rewrite` (drop the count).

### F34 — "Three layers" heads a five-row table
- **Location:** `docs/remote-ide.md:39`
- **Evidence:** "Three layers, each stopping a different caller:"
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** the table under it has five rows (no listener, loopback bind, access rules plus token, token, device lock).
- **Confidence:** Medium. **Action:** `rewrite` (drop the count).

### Flags (no edit proposed)

- **F23 (downgraded from an edit) — "lock" in "Before You Add a Teammate".** `workspace-structure.md:79`, `:95-96`. The ownership lock TADR-0010 retired is gone, but `scripts/lib/session-lib.sh:8-12` still writes every record update under a lock file beside the record that names its owner, and `check-dependencies.sh:43` calls it the "session-record lock". So "the local lock" is still true of something real. Whether the passage means the retired ownership lock or this write lock is for you to decide. No edit proposed. Low.
- **F35 — Dated history in `recommended-tooling.md`.** `:173-174` "removed 2026-08-07" and `:211` "(formerly `writing-great-skills`)". This is the History-narratives row: the current rule (no GitHub MCP; the skill's name) stands without the date or old name. Low.
- **F36 — Personal hostnames and a LAN address in a template runbook.** `runbooks/remote-ide.md:175-190`: the hand checklist records `kashifs-m5max`, `kashifs-m4promini` and `192.168.50.192`. Same kind as F17. In the same table, `:186` says `caffeinate -s` is in "section 5", but it is in section 6 (Limits). Out of pattern scope apart from that cross-reference.
- **F37 — The non-engineer fallback assumes skills may be missing.** `for-non-engineers.md:60-62` "If a mentioned workflow (like `to-spec` or `to-tickets`) isn't installed". Both are vendored. The fallback still helps in a workspace that pruned them, so no edit is proposed. Low.
- **F15 — Three figures for the session-start floor.** `operational-knowledge.md:55` (~44.7K, 2026-08-06), `context-budget.md:222` (50–58K), `plans.md:50` (≈60K). Each is a dated measurement, so history can't say which one to keep. Suggest one figure, with its date, in one place (probably `context-budget.md` → Thresholds), and pointers from the other two. Low.
- **F16 — Session and backlog IDs used as provenance inside instructions.** `context-budget.md:197` (backlog L49), `:520` (s18), `:592` (Backlog L96), `plans.md:240` (card L48). These are harmless, but the reader can't resolve them without the backlog archive. This is the History-narratives row at low confidence, since the IDs are short and some readers do follow them. Low.
- **F17 — A personal cloud project ID in a template doc.** `operational-knowledge.md:162` names one machine's default gcloud project. It is not a credential, and it doesn't match an audit pattern. It's listed because the template is meant to be cloned. Out of pattern scope.
- **F24 — More backlog IDs used as provenance.** `workspace-structure.md:618` (L45) and `:765-768` (L64, L65). Same as F16. Low.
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

# F19
--- a/docs/workspace-structure.md
+++ b/docs/workspace-structure.md
@@ -366,3 +366,3 @@
-set, nine lifecycle skills from
+set, eight lifecycle skills from
 [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills)
-(security, observability, launch, CI/CD, …) and seven from
+(security, observability, launch, CI/CD, …) and ten from

# F20
--- a/docs/workspace-structure.md
+++ b/docs/workspace-structure.md
@@ -627 +627 @@
-├── sync-vendored-skills.sh        # Refresh the vendored Matt Pocock skills from an upstream clone
+├── sync-vendored-skills.sh        # Refresh the vendored skills (Matt Pocock, Addy Osmani, pstack) from upstream clones

# F21
--- a/docs/workspace-structure.md
+++ b/docs/workspace-structure.md
@@ -131 +131 @@
-├── .claude/                    # Claude Code project config (commands/, agents/, skills/ checked in; settings gitignored)
+├── .claude/                    # Claude Code project config (commands/, agents/, settings.json checked in; settings.local.json gitignored)

# F22
--- a/docs/workspace-structure.md
+++ b/docs/workspace-structure.md
@@ -109 +109,2 @@
 ├── AGENTS.md -> CONTEXT.md     # Symlink — Codex / generic agent entrypoint
+├── GEMINI.md -> CONTEXT.md     # Symlink — Gemini CLI entrypoint
@@ -170 +171,2 @@
 | `AGENTS.md` | Symlink → `CONTEXT.md` | Codex and most other agents read `AGENTS.md` |
+| `GEMINI.md` | Symlink → `CONTEXT.md` | Gemini CLI reads `GEMINI.md` |

# F25
--- a/docs/workspace-structure.md
+++ b/docs/workspace-structure.md
@@ -921,2 +921,4 @@
 4. **Goal-driven execution.** Define verifiable success criteria; loop
-   until verified.
+   until verified. Report only the commands you actually ran; pending is
+   pending and a skip is a skip, never a pass. A new check counts only once
+   seen to fail on a bad case.

# F26
--- a/docs/workspace-structure.md
+++ b/docs/workspace-structure.md
@@ -1049,2 +1049,3 @@
-- **Use symlinks** for agent entrypoints (`CLAUDE.md`, `AGENTS.md` →
-  `CONTEXT.md`). Verify each symlink resolves after creation.
+- **Use symlinks** for agent entrypoints (`CLAUDE.md`, `AGENTS.md`,
+  `GEMINI.md` → `CONTEXT.md`). Verify each symlink resolves after
+  creation.
@@ -1077 +1078,2 @@
 ├── AGENTS.md                               (symlink → CONTEXT.md)
+├── GEMINI.md                               (symlink → CONTEXT.md)

# F27
--- a/docs/agents/issue-tracker.md
+++ b/docs/agents/issue-tracker.md
@@ -126,5 +126,4 @@
 > **Implementing the tickets:** the spec chain (`to-spec`, `to-tickets`,
-> `triage`, `wayfinder`) is vendored under `skills/` and always available.
-> Engineering-practice skills it pairs with (`tdd`, `diagnosing-bugs`,
-> `grilling`, `domain-modeling`) are recommended but optional — install
-> pointers in `docs/recommended-tooling.md`.
+> `triage`, `wayfinder`) and the engineering-practice skills it pairs with
+> (`tdd`, `diagnosing-bugs`, `grilling`, `domain-modeling`) are all vendored
+> under `skills/` (`skills/vendored-skills.md`).

# F28
--- a/docs/recommended-tooling.md
+++ b/docs/recommended-tooling.md
@@ -28,2 +28,5 @@
 | `jq` | `scripts/context-budget.sh` — every session start/record runs it |
+| `ps` with `-o lstart= -p` | Session-record lock and session ownership (`scripts/lib/session-lib.sh`) |
+| `gitleaks` | Secret scan of staged changes (`scripts/git-hooks/pre-commit`) |
+| `core.hooksPath=scripts/git-hooks` | Turns that scan on in each clone; `scripts/setup.sh` sets it |
 | context-budget hook wiring | The in-band WARN/STOP push (`docs/context-budget.md`); ships committed in `.claude/settings.json` for Claude Code |

# F29
--- a/docs/template-usage.md
+++ b/docs/template-usage.md
@@ -171,2 +171,4 @@
 or skills depend on lives there: runtime state (the context-budget measurement
-ledger, session registrations) lives in the gitignored `.context-budget/`, and
+ledger, session registrations) lives in the gitignored `.context-budget/` and in
+each item's gitignored `work/<item>/session-state.json`, which `git rm` leaves
+behind (delete those directories by hand after the prune command), and
 the doc-worthy conclusions were promoted to `docs/archive/`. Keep a `work/`

# F30
--- a/docs/template-usage.md
+++ b/docs/template-usage.md
@@ -4 +4 @@
-See: docs/workspace-structure.md → "Agent Bootstrap Instructions"
+See: docs/workspace-structure.md (the layout this checklist produces)
@@ -232,3 +232,4 @@
 `docs/workspace-structure.md` is the authoritative map of the whole layout
-and includes step-by-step **Agent Bootstrap Instructions** — point an agent
-at that section to scaffold or extend a workspace.
+— point an agent at it to extend a workspace. Its **Agent Bootstrap
+Instructions** appendix is a degraded from-scratch path for when cloning is
+impossible; this checklist is the supported route.

# F31
--- a/docs/workspace-setup.md
+++ b/docs/workspace-setup.md
@@ -96 +96,2 @@
-| `repos/*`, `references/*` | no (clones) | populated by `setup.sh --clone-repos` |
+| `repos/*` | no (clones) | populated by `setup.sh --clone-repos` from `docs/repos-registry.md` |
+| `references/*` | no (clones) | clone by hand; list each in `references/README.md` |

# F32
--- a/docs/template-workspace-backlog.html
+++ b/docs/template-workspace-backlog.html
@@ -133,2 +133,3 @@
-    <p class="meta">Tip: the matching skill for turning these into real tracked issues is <code>to-issues</code>
-    (see docs/recommended-tooling.md) if you'd rather move them to GitHub Issues.</p>
+    <p class="meta">Tip: to move these to GitHub Issues, switch the tracker with <code>setup-matt-pocock-skills</code>,
+    then turn cards into tickets with <code>to-tickets</code> (see docs/recommended-tooling.md →
+    "Per-repo setup").</p>

# F33
--- a/docs/for-non-engineers.md
+++ b/docs/for-non-engineers.md
@@ -68 +68 @@
-## Glossary — the six terms you actually need
+## Glossary — the terms you actually need

# F34
--- a/docs/remote-ide.md
+++ b/docs/remote-ide.md
@@ -39 +39 @@
-Three layers, each stopping a different caller:
+Each layer stops a different caller:
```

Hunks F2, F11 and F13 abbreviate the removed lines with `…`. The line numbers are exact, so apply them by hand or by line range, not as a literal patch.

## Verification (Step 7, for you)

- F25–F34: each `Location` names the file and line that contradicts it. Re-check with `grep -n` on the quoted text before applying, since the line numbers are from this audit's read. F32 edits the backlog: grep line 133, don't load the file.
- F1–F7, F9: re-check each path or figure (`ls -d <path>`; `wc -c docs/context-budget.md`; `grep -n '^## ' docs/context-budget.md`). `scripts/tests/test-doc-consistency.sh` pins the verb and reason-code lists in `context-budget.md`. Run it after editing that file. None of the hunks above touch those lists.
- F2, F13: after removing them, `grep -rn 'active-session\|Retired by the fix' docs` should find nothing outside `docs/archive/`.
- Out-of-band check before any removal: nothing in `scripts/` matches the removed text; `scripts/tests/test-context-budget-registry.sh` tests behavior, not the doc.
