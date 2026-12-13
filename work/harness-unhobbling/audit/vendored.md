# Prompt audit — vendored skills

Run 2026-12-12 via `/claude-api prompt-audit`. Report and proposed diff only; no skill file was edited.

## Assumptions and coverage

- **Project root:** `/Users/kashif/DevStuff/ai-workspace-template`. **Scope:** the vendored skill directories listed in `skills/vendored-skills.md`, identified by their `Vendored from …` provenance comment: 46 directories under `skills/` (Matt Pocock, Addy Osmani and pstack sets) plus `skills/jev/typesafe-ai/`. That is 125 files: `SKILL.md`, reference files, `workspace.patch` files, scripts and `agents/openai.yaml`. Workspace-owned skills (`checkpoint`, `plans`, `rlm`, `session-rollover`, `jev/SKILL.md`, …) were left out. Files outside the scope were neither read nor searched, except the shared `references/` directory and `docs/agents/`, which were checked only to see whether links resolve.
- **Target model:** Claude Opus 5.5, the model running this audit. These are coding-agent configuration files, and no vendored skill pins a `model:` or `effort:` in its frontmatter.
- **Coverage.** Every greppable Signals pattern (Groups 1a–1g, 2 and 3) was run over all 125 files, along with a link check and a check for skill and slash-command names that don't exist here. A full read covered `ask-matt`, `grilling`, `implement`, `implement-spec`, `code-review`, `research`, `tdd`, `security-and-hardening` (boundaries and closing sections), `doubt-driven-development`, `constraint-driven-development` (when-to-use and Step 5), the four adapted tracker headers (`to-spec`, `to-tickets`, `triage`, `wayfinder`), and all eight `workspace.patch` files. **Full read complete (second pass, same day):** every remaining vendored `SKILL.md`, reference file, script and `workspace.patch` was read in full. The pass was split across five read-only sub-agents, and each candidate they returned was checked line by line on disk before it went into the report. Their results are findings 10–31 below, and the per-batch notes are in `work/vendored-prompt-audit/session2-dispatch.md`. `skills/why` is "Adapted from", not vendored; only its `references/epistemics.md` carries a `Vendored from` line. Clean on full read: `sharpen`, `unslop`, `maintain-formal-verification-skill`, `wait-what`, `wizard`, `to-questionnaire`, `grill-me`, `grill-with-docs`, `codebase-design`, `git-guardrails-claude-code` (a safety control), `prototype`, `deprecation-and-migration` (apart from finding 3), `performance-optimization`, and `jev/typesafe-ai` (no prefill, forced `tool_choice`, `budget_tokens`, sampling parameters or model IDs).
- **Git history was not used.** Vendored lines are written upstream, so local `git blame` shows only the sync commits and can't explain why a line exists. Provenance below comes from the pinned upstream commit and from the workspace's own patch notes.
- **Symlinks:** none under `skills/`.
- .env files, credential files, private keys, and a coding agent's settings and MCP files are outside this audit, so a prompt or model ID kept in one may not have been checked.

## Summary

The vendored set is in good shape for current models. It has almost no all-caps emphasis (2 hits in 125 files, both in code examples and domain rules), no reasoning scaffolds, no "think step by step", no update suppressors and no retired model names. Group 1 is essentially clean.

The findings that matter are **stale facts about this workspace** (Group 2):

1. **Spec and ticket locations upstream, not here.** `code-review` searches for a spec only under `docs/`, `specs/` and `.scratch/`, and `ask-matt` says local tickets live under `.scratch/<feature>/issues/`. This workspace's adapted `to-spec` and `to-tickets` write to `work/<effort>/spec.md` and `work/<effort>/issues/`. So a `/code-review` with no spec argument will often miss the spec and fall back to asking the user.
2. **Addy-pack skill names that don't exist here** (`code-review-and-quality`, `test-driven-development`, `interview-me`, `debugging-and-error-recovery`, `source-driven-development`, `incremental-implementation`, `/review`). `skills/vendored-skills.md` maps each one to its local equivalent, but that catalog doesn't load when the skill does, so an agent following the skill reaches for a skill that isn't there.
3. **A context-limit figure that disagrees with the workspace's.** `ask-matt` gives "~150k tokens" as the degradation limit. The workspace measures against `context-budget.env` (160K WARN / 200K STOP). This is flagged rather than fixed, because the passage is a limit.

The second pass adds two more patterns of the same kind. **Upstream text breaks against this workspace's own layout**: `CLAUDE.md`/`AGENTS.md` are symlinks to `CONTEXT.md`, skills need a `.claude/commands/` mirror before they register, ADRs are promoted from `decision-log` notes, and handoffs go to `work/<item>/`. And **the workspace's own adaptation text has gone stale**: the `triage` header calls skills "optional global" that are vendored in-repo, and the `to-tickets` body still says `.scratch/` under a header that says not to. The second pass also turned up one booster ("Refuse to give up", `diagnosing-bugs`) and one delegation mandate (`improve-codebase-architecture`).

Counts (both passes): Group 1: 4 medium. Group 2: 9 high, 6 medium. Flags across both groups: 13. Findings 1–9 are from pass 1 and 10–31 from pass 2; each pass is ordered by confidence. Group 3 (tool descriptions): not applicable. Group 4 (request config): not applicable, since there is no request-building code in scope.

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.

**How to land any of this:** these directories are vendored, so per `skills/vendored-skills.md` → "Patched", don't edit `SKILL.md` directly. Add each hunk to that skill's `workspace.patch`, or create one with an `Upstream:` line. `scripts/sync-vendored-skills.sh` then re-applies it on every refresh. Where a fix is generic (finding 4), filing it upstream is the better route.

## Findings

### 1. `code-review` spec search skips this workspace's spec location — High
- **Location:** `skills/code-review/SKILL.md:39`
- **Evidence:** "3. A spec file under `docs/`, `specs/`, or `.scratch/` matching the branch name or feature."
- **Pattern:** Group 2, Volatile specifics.
- **Why obsolete:** the repository contradicts it. The adapted `skills/to-spec/SKILL.md` (provenance comment) and `docs/agents/issue-tracker.md` put specs at `work/<effort>/spec.md`, and none of the three listed directories holds them.
- **Action:** `rewrite`. Add `work/<effort>/spec.md` to the search list, through the existing `skills/code-review/workspace.patch`.

### 2. `ask-matt` gives the upstream local-ticket path — High
- **Location:** `skills/ask-matt/SKILL.md:33`
- **Evidence:** "On a local tracker that's one file per ticket under `.scratch/<feature>/issues/`"
- **Pattern:** Group 2, Volatile specifics, plus a conflict with another skill.
- **Why obsolete:** the adapted `skills/to-tickets/SKILL.md` comment says local tickets go to "work/<effort>/issues/NN-<slug>.md (NOT upstream's .scratch/)".
- **Action:** `rewrite` to `work/<effort>/issues/` through a new `skills/ask-matt/workspace.patch` (`Upstream: none filed`, since the path is workspace-specific).

### 3. Addy-pack skill names that don't resolve — High (repository contradicts), fix proposed at medium priority
- **Locations:** `skills/constraint-driven-development/SKILL.md:18, 41, 67, 322, 323, 325`; `skills/doubt-driven-development/SKILL.md:20, 208, 224, 233–236` (`/review`, `code-review-and-quality`, `source-driven-development`, `test-driven-development`, `debugging-and-error-recovery`); `skills/observability-and-instrumentation/SKILL.md:28`; `skills/deprecation-and-migration/SKILL.md:195` (`incremental-implementation`).
- **Evidence:** for example, "Follow the one-question-at-a-time discipline from `interview-me`" (constraint-driven:67), or "drop into the debugging skill" naming `debugging-and-error-recovery` (doubt-driven:236).
- **Pattern:** Group 2, Volatile specifics (named skills that don't exist in `skills/` or `.claude/commands/`).
- **Why obsolete:** the catalog's mapping (`interview-me` → `grill-me`, `test-driven-development` → `tdd`, `code-review-and-quality`/`/review` → `code-review`, `debugging-and-error-recovery` → `diagnosing-bugs`, `source-driven-development` → `research`, `incremental-implementation` → `implement`) lives only in `skills/vendored-skills.md`. An agent running one of these skills never sees it.
- **Action:** `rewrite` the names to the local equivalents. `constraint-driven-development` and `doubt-driven-development` already carry patches, so add hunks there. The two single-line hits in pristine skills would each need a new patch; that may not be worth turning them into "patched" skills, so take or skip those hunks separately. The catalog already says constraint-driven's `/build /test /review /ship` table names phases rather than commands; leave it.

### 4. Numeric word cap on sub-agent briefs — Medium
- **Location:** `skills/code-review/SKILL.md:74, 80`
- **Evidence:** "… Under 400 words."
- **Pattern:** Group 1b/1f, hard word caps (output-shaping choreography).
- **Why obsolete:** numeric caps tuned against older models' verbosity can starve a large diff's review. The Standards brief asks for *every* violation, which a 400-word ceiling can silently truncate. Current models size reports to what they find when told what the report is for.
- **Action:** `rewrite` both caps as a format instruction: "One entry per finding: the location, the rule or spec line, and the quoted hunk. No preamble or summary." Line 80 is already in `code-review/workspace.patch`, and upstream is tracked at mattpocock/skills#1242.

### 5. Context-limit figure conflicts with the workspace's thresholds — Flag
- **Location:** `skills/ask-matt/SKILL.md:47` against `CONTEXT.md` → "Context Budget" and `context-budget.env`.
- **Evidence:** "the window (~150k tokens on state-of-the-art models) within which the model still reasons sharply."
- **Pattern:** Group 2, conflicting instructions, plus a pinned model-capability claim (History narratives).
- **Why flagged, not fixed:** the passage is a limit, so the conflict row says to flag it. The pinned "state-of-the-art" number will rot with each release, and the workspace already measures with `scripts/context-budget.sh` against 160K/200K. Suggested rewrite, if you want one: "…the window within which the model still reasons sharply (this workspace measures it: `scripts/context-budget.sh`, thresholds in `context-budget.env`)."

### 6. Mandatory cross-model offer on every doubt cycle — Flag
- **Location:** `skills/doubt-driven-development/SKILL.md:124, 132` (also the Red Flags and Verification items that restate it).
- **Evidence:** "**Interactive sessions: always offer. Never silently skip.**" / "This question is mandatory in every interactive doubt cycle — even on artifacts that feel low-stakes."
- **Pattern:** Group 2, ask-first rule scoped to a category (every cycle), plus Group 1a emphasis.
- **Why flagged:** it's an upstream author's deliberate gate, so the row says flag. It stops the user up to three times per decision. A narrower form: offer once per doubt session, and again only when a cycle surfaces a substantive finding. The adjacent "Never invoke an external CLI without explicit user authorization" is a real safety control (keep-list 12): leave it as it is.

### 7. Category-scoped "Ask First" list — Flag
- **Location:** `skills/security-and-hardening/SKILL.md:62–70`
- **Evidence:** "### Ask First (Requires Human Approval)" — "Adding new external service integrations", "Modifying rate limiting or throttling", …
- **Pattern:** Group 2, approval rules scoped to a category, with no recorded requester.
- **Why flagged:** it's a security control, which the approval row says to flag, not rewrite. Current models apply it literally, so routine work in these areas (for example, a test-only CORS tweak) will stop for approval. If any item must never happen without a person, it needs enforcing in code (a hook or permission rule), with the prompt gate kept as well.

### 8. "Common Rationalizations" anti-skip tables (all eight Addy skills) — Flag, low
- **Location:** for example `skills/doubt-driven-development/SKILL.md:201–213` and `skills/security-and-hardening/SKILL.md:175–189`.
- **Pattern:** dated by idiom, close to Group 1a's "do not be lazy" boosters. The tables pre-empt excuses an agent might make to skip a step.
- **Why low:** many rows carry real domain reasons (security, privacy), which is context and stays. Only rows that just urge effort ("I'm confident, skip the doubt step") are booster-like. No edit proposed. Re-test removal only if these skills start firing too eagerly.

### 9. Harness claim about nested sub-agents — Flag, low
- **Location:** `skills/doubt-driven-development/SKILL.md:55`
- **Evidence:** "(where Claude Code prevents nested subagent spawn)"
- **Pattern:** Group 2, Volatile specifics (a claim about the harness). The harness code isn't in this repository, so the claim couldn't be checked; it may drift between Claude Code releases.

## Proposed diff

Hunks are written against the current `SKILL.md`. One finding per hunk; to land one, put it in that skill's `workspace.patch`.

### Finding 1 — `skills/code-review/SKILL.md`
```diff
@@ -39 +39 @@
-3. A spec file under `docs/`, `specs/`, or `.scratch/` matching the branch name or feature.
+3. A spec file at `work/<effort>/spec.md`, or under `docs/`, `specs/`, or `.scratch/`, matching the branch name or feature.
```

### Finding 2 — `skills/ask-matt/SKILL.md`
```diff
@@ -33 +33 @@
-     - **`/implement`** per ticket, **`/clear`ing context between each one**. On a local tracker that's one file per ticket under `.scratch/<feature>/issues/`, worked blockers-first by hand; …
+     - **`/implement`** per ticket, **`/clear`ing context between each one**. On a local tracker that's one file per ticket under `work/<effort>/issues/`, worked blockers-first by hand; …
```
(`…` = the rest of the line, unchanged.)

### Finding 3 — `skills/constraint-driven-development/SKILL.md`
```diff
@@ -41 +41 @@
-- The user wants a code review right now (`code-review-and-quality`) or a CI pipeline built (`ci-cd-and-automation`)
+- The user wants a code review right now (`code-review`) or a CI pipeline built (`ci-cd-and-automation`)
@@ -67 @@
-Follow the one-question-at-a-time discipline from `interview-me`, …
+Follow the one-question-at-a-time discipline from `grill-me`, …
@@ -322,325 @@
-- `interview-me` — the one-question-at-a-time discipline this skill's intake borrows
-- `code-review-and-quality` — how to review; this skill decides what the review enforces
+- `grill-me` — the one-question-at-a-time discipline this skill's intake borrows
+- `code-review` — how to review; this skill decides what the review enforces
@@
-- `test-driven-development` — the suite that coverage and mutation constraints measure
+- `tdd` — the suite that coverage and mutation constraints measure
```
Line 18 names the same skills as upstream's own pack ("Other skills in this pack…"). Rewrite it the same way: `code-review-and-quality` → `code-review`, `test-driven-development` → `tdd`.

### Finding 3 — `skills/doubt-driven-development/SKILL.md`
```diff
@@ -233,236 @@
-- **`code-review-and-quality` / `/review`**: complementary. `/review` is post-hoc PR verdict; doubt-driven is in-flight per-decision. Use both.
-- **`source-driven-development`**: SDD verifies *facts about frameworks* against official docs. …
-- **`test-driven-development`**: TDD's RED step is doubt made concrete — …
-- **`debugging-and-error-recovery`**: when the reviewer surfaces a real failure mode, drop into the debugging skill to localize and fix.
+- **`code-review`**: complementary. `code-review` is a post-hoc verdict on the diff; doubt-driven is in-flight per-decision. Use both.
+- **`research`**: verifies *facts about frameworks* against primary sources. …
+- **`tdd`**: TDD's RED step is doubt made concrete — …
+- **`diagnosing-bugs`**: when the reviewer surfaces a real failure mode, drop into it to localize and fix.
```
Lines 20, 208 and 224 say `/review`; change each to `code-review`.

### Finding 3 — single-line hits in pristine skills (optional: each makes the skill "patched")
```diff
--- skills/observability-and-instrumentation/SKILL.md
@@ -28 +28 @@
-- Diagnosing a failure happening right now — use the `debugging-and-error-recovery` skill …
+- Diagnosing a failure happening right now — use the `diagnosing-bugs` skill …
--- skills/deprecation-and-migration/SKILL.md
@@ -195 @@  `incremental-implementation` → `implement`
```

### Finding 4 — `skills/code-review/SKILL.md`
```diff
@@ -74 @@
-… a documented repo standard overrides t[…] Under 400 words."
+… a documented repo standard overrides t[…] One entry per finding: location, the rule, the quoted hunk. No preamble or summary."
@@ -80 @@
-… Mark each finding a blocker […] Under 400 words."
+… Mark each finding a blocker […] One entry per finding: the spec line, the quoted hunk, blocker or suggestion. No preamble or summary."
```

Findings 5–9 are flags: no hunk is proposed.

## Second-pass findings (full read)

Each line was checked on disk. Fixes land as `workspace.patch` hunks, as for findings 1–4.

### 10. More skill and command names that don't resolve: High (extends finding 3)
- **Locations:** `ci-cd-and-automation/SKILL.md:196` and `security-and-hardening/SKILL.md:159` (`debugging-and-error-recovery`); `constraint-driven-development/SKILL.md:35` ("You're about to run `/build auto`"; no such command, and the catalog at `skills/vendored-skills.md:146` maps it to `implement-spec`).
- **Action:** `rewrite`, using the same mapping as finding 3. For the first two, `debugging-and-error-recovery` → `diagnosing-bugs`. For line 35, `` `/build auto` or any autonomous loop`` → `` `implement-spec` or any autonomous loop``.

### 11. "Without frontmatter the skill never registers" leaves out this workspace's wiring: High
- **Locations:** `create-verification-skill/SKILL.md:36`, `create-formal-verification-skill/SKILL.md:44`.
- **Why:** there is no `.claude/skills/` here. `docs/workspace-structure.md` ("Authoring a Team Capability") requires a `.claude/commands/<name>.md` mirror "or agents won't find it". As written, a generated `verify-<app>` or `formal-verify-<area>` skill has no slash command.
- **Action:** `rewrite` through each skill's existing patch. Append: "…never registers; then wire it per `docs/workspace-structure.md` → 'Authoring a Team Capability' (add `.claude/commands/<name>.md`)."

### 12. The `triage` adaptation header calls vendored skills "optional global": High
- **Location:** `triage/SKILL.md:16–18`: "Step 4's /grilling and /domain-modeling are optional global toolchain skills … skip that step if they're absent."
- **Why:** both are vendored in `skills/grilling/` and `skills/domain-modeling/`. This is workspace-authored text that has gone stale.
- **Action:** `rewrite` to "Step 4's grilling and domain-modeling skills are vendored in `skills/`."

### 13. `to-tickets` body contradicts its own header: High
- **Location:** `to-tickets/SKILL.md:75` ("under `.scratch/<feature-slug>/issues/<NN>-<slug>.md`") against `:15` ("work/<effort>/issues/NN-<slug>.md (NOT upstream's .scratch/)").
- **Why:** the body is the concrete step the model follows, and the header is the intended local rule.
- **Action:** `rewrite` line 75's path to `work/<effort>/issues/<NN>-<slug>.md` in a new `to-tickets/workspace.patch` (`Upstream: none filed`).

### 14. `ci-cd-and-automation` points at a section "below" that is above: High (trivial)
- **Location:** `ci-cd-and-automation/SKILL.md:374` "(see CI Optimization below)". The section starts at `:319`.
- **Action:** `rewrite` "below" → "above". This is generic, so file it upstream.

### 15. `/codebase-design` is written as a slash command: High
- **Locations:** `improve-codebase-architecture/SKILL.md:61`; `HTML-REPORT.md:42, 108, 123`.
- **Why:** there is no `.claude/commands/codebase-design.md`. It is a model-invoked skill.
- **Action:** `rewrite` `` the `/codebase-design` vocabulary`` → "the codebase-design skill's vocabulary".

### 16. `retro` tells the agent to edit `CLAUDE.md`/`AGENTS.md`: Medium
- **Location:** `retro/SKILL.md:27, 48`.
- **Why:** here both are symlinks to `CONTEXT.md`, and `CONTEXT.md` says to edit it directly and never through a symlink path, because write tools refuse to.
- **Action:** `rewrite` line 48's lead to "`CONTEXT.md` (symlinked as `CLAUDE.md`/`AGENTS.md`/`GEMINI.md`; edit `CONTEXT.md` itself)", in a new patch.

### 17. ADRs written directly, in a format that skips the workspace's decision tiers: Medium
- **Locations:** `domain-modeling/ADR-FORMAT.md:9–27` and `SKILL.md:73–81`; `improve-codebase-architecture/SKILL.md:77` ("Offer an ADR").
- **Why:** this workspace promotes ADRs from Tier-2 notes in `work/<item>/decisions.md` (the `decision-log` skill), using `docs/adr/0000-template.md`. The vendored one-paragraph ADR written straight into `docs/adr/` bypasses both.
- **Action:** `rewrite`. Add to `domain-modeling/SKILL.md`, and say the same in improve-codebase-architecture:77: "In this workspace, record it with `decision-log` (a Tier-2 note); promote to an ADR using `docs/adr/0000-template.md` only when it carries lasting weight."

### 18. `handoff` writes to `$TMPDIR`, outside the workspace's handoff flow: Medium
- **Location:** `handoff/SKILL.md:15`.
- **Why:** `CONTEXT.md` requires state that must survive to be written under `work/<item>/`, through `session-rollover` or `checkpoint`. Both slash commands exist, so a user can pick the wrong one.
- **Action:** `rewrite`. Add: "If this task has a `work/<item>/` directory, use `session-rollover` (continue) or `checkpoint` (stop) instead; this skill is for ad-hoc handoffs with no work item."

### 19. `maintain-verification-skill` keeps run notes "in a scratch location": Medium
- **Location:** `maintain-verification-skill/SKILL.md:50`.
- **Why:** it conflicts with the `CONTEXT.md` rule that state which must survive compaction goes under `work/<item>/`.
- **Action:** `rewrite` through the existing patch: "…in the active `work/<item>/` directory if one exists, else a scratch location; never commit them into the verify skill's directory."

### 20. `constraint-driven-development` patch assumes a single-repo workspace: Medium
- **Location:** `constraint-driven-development/SKILL.md:148, 316` (text added by our own `workspace.patch`): "add one line to `CONTEXT.md`".
- **Why:** `CONSTRAINTS.md` goes at the target repo's root (`:103`). A product repo under `repos/` loads its own `AGENTS.md`/`CLAUDE.md`, not the workspace's `CONTEXT.md`.
- **Action:** `rewrite` to "add one line to the project's agent context file (`CONTEXT.md` in a single-repo workspace; the repo's own `AGENTS.md`/`CLAUDE.md` under `repos/`)".

### 21. Booster in `diagnosing-bugs`: Medium
- **Location:** `diagnosing-bugs/SKILL.md:29`: "Spend disproportionate effort here. **Be aggressive. Be creative. Refuse to give up.**"
- **Pattern:** Group 1a, generic boosters. "Refuse to give up" also contradicts `:60–62` ("When you genuinely cannot build a loop … Stop and say so explicitly").
- **Action:** `remove` the bolded sentence and keep "Spend disproportionate effort here." If reasoning looks shallow afterwards, raise effort rather than re-adding the line.

### 22. Standing delegation mandate in `improve-codebase-architecture`: Medium
- **Location:** `improve-codebase-architecture/SKILL.md:34`: "Then spawn a sub-agent with a fresh context window to walk the codebase."
- **Pattern:** Group 1d, standing delegation mandates. It fires even when the user has named a small scope.
- **Action:** `rewrite` to "For a wide scan, delegate the walk to a sub-agent with a fresh context so file dumps stay out of the main thread; for a narrow scope, walk it directly."

### 23. Caps and booster in `to-spec`: Medium
- **Location:** `to-spec/SKILL.md:47` "A LONG, numbered list of user stories"; `:55` "should be extremely extensive and cover all aspects".
- **Pattern:** Group 1a.
- **Action:** `rewrite` to "A numbered list of user stories covering every actor and behaviour of the feature." This is upstream body text, so file it upstream or add it to the to-spec patch.

### 24. `setup-matt-pocock-skills` re-run hazards here: Flag
- **Locations:** `setup-matt-pocock-skills/SKILL.md:32` treats `CONTEXT.md` as a "legacy" glossary and offers to `git mv` it to `GLOSSARY.md`; `:85–89` "If `CLAUDE.md` exists, edit it" (a symlink here); `issue-tracker-local.md` proposes `.scratch/` and could overwrite `docs/agents/issue-tracker.md`.
- **Why flagged:** the skill is user-invoked (`disable-model-invocation: true`) and its renames are offers, but the rename would move the master context file. A workspace note in the catalog, or a patch, should say that `CONTEXT.md` here is not a legacy glossary and that the existing tracker file wins.

### 25. `wayfinder` sizes tickets to "one 100K token agent session": Flag
- **Location:** `wayfinder/SKILL.md:68`, against `context-budget.env` (160K WARN / 200K STOP).
- **Why flagged:** it is a limit, and the conflict row says to flag limits. Suggested: "sized to one agent session".

### 26. Conflicts within and across the Addy deploy skills: Flag
- `ci-cd-and-automation:61` says "**No gate can be skipped.**", but `:50` marks E2E "(optional)".
- Post-deploy watch: `ci-cd:248` says a "15-minute window"; `shipping-and-launch:240, 317` say "the first hour".
- Canary ladders: `ci-cd:223` uses 1/10/100%; `shipping:106` uses 5/25/50/100% (examples, low).
- **Why flagged:** each passage is a prohibition or a limit. The owner picks one version, or upstream does.

### 27. `observability-and-instrumentation` stores runbooks in `docs/runbooks/`: Flag
- **Location:** `:181`. In this workspace `docs/runbooks/` holds the workspace's own setup runbooks, so product alert runbooks written at the workspace root would land among them. Suggested: "the product repo's runbook directory".

### 28. `blast-radius` points at a gated path without the gate: Flag
- **Location:** `blast-radius/SKILL.md:48` (our patch): "ask a second model … (the second-CLI path in `doubt-driven-development` works)". `doubt-driven-development:172` forbids invoking an external CLI without the user's explicit authorization.
- **Why flagged:** the fix involves an external command, so the conflict row says to flag it. Suggested: "…a fresh agent, or with the user's go-ahead a second model via the second-CLI path…".

### 29. `setup-pre-commit` stages everything and commits unasked: Flag
- **Location:** `setup-pre-commit/SKILL.md:90`: "Stage all changed/created files and commit".
- **Why flagged:** the skill is model-invocable. "Stage all" sweeps in unrelated changes, and it commits on whatever branch is checked out. Suggested: "Stage the files this skill created or changed; commit only if the user asked (branch first if on the default branch)."

### 30. Pinned external taxonomies and versions: Flag, low
- `shipping-and-launch:62` and `references/accessibility-checklist.md:9` say WCAG 2.1. WCAG 2.2 is the current W3C Recommendation, and the 4.5:1 ratio is unchanged.
- `security-and-hardening:47` ("A04: Insecure Design") and `:145` ("A06") use the OWASP 2021 numbering. `hardening-patterns.md:9` says it uses the 2021 ordering.
- The repository doesn't contradict either, so no edit is proposed. Recheck both on the next sync.

### 31. Other low flags
- `constraint-driven-development:108, 145`: the example template carries a real upstream handle (`@addy`) and dates that have already expired. Copied into a PR, the handle would notify a real person. Suggest `<owner>`/`<date>` placeholders.
- `technical-writing:107`: "Indent code snippets with tabs" is an upstream house rule presented as universal.
- `teach`: writes `GLOSSARY.md`/`MISSION.md`/`NOTES.md` into the current directory. Run at the workspace root, it would collide with the workspace `GLOSSARY.md`. Run it from a subdirectory.

Findings 24–31 are flags: no hunk is proposed. The rewrites for findings 10–23 are given inline above, one per finding.
