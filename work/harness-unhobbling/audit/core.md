# Prompt audit — `CONTEXT.md` and `.claude/`

Run: 2026-12-12 · workflow: `/claude-api prompt-audit` · edits **proposed, not applied**

## Assumptions

- **Project root:** `/Users/kashif/DevStuff/ai-workspace-template` (the working directory, which has its own `.git`). The audit read only the requested files. It also read the skill, script and env files it needed to check claims those files make.
- **Scope:** `CONTEXT.md`, `.claude/agents/repo-navigator.md`, and the 31 files in `.claude/commands/`.
  - `CLAUDE.md`, `AGENTS.md` and `GEMINI.md` are symlinks to `CONTEXT.md`, so they were covered through it and not audited a second time.
  - **Skipped, not audited:** `.claude/settings.json`, `.claude/settings.local.json` and `.claude/settings.json.example`. These are agent settings and hook definitions, which can hold secrets. For the same reason, the claim at `CONTEXT.md:245-247` that "the `SessionStart` hook already ran it" was not checked against the hook configuration.
- **Target model:** Claude Opus 5.5 (`claude-opus-5-5`). These are Claude Code configuration files, so the target is the model running the audit. `repo-navigator.md` has no `model:` field, so it uses the same target.
- **Git history:** available. Git 2.54 passed the safety checks: no symlinks under `.git`, no `commondir`, alternates, includes or mailmap. Provenance comes from `git blame` / `git log` at `HEAD`.
- **Search notes:** this shell's `grep` is ugrep, which printed a harmless `--` warning on some per-file searches but returned its matches. On some builds the shell's `grep` skips files listed in `.gitignore`. No search was skipped or narrowed.

.env files, credential files, private keys, and a coding agent's settings and MCP files are outside this audit, so a prompt or model ID kept in one may not have been checked.

## Summary

These files are in good shape. All 60+ paths named in `CONTEXT.md` and the command files exist, and every script flag they cite is defined. The command wrappers that restate a skill's "hard rules" (doc-review, research-wave, rlm, decision, design-for-testability) still match their skills. The real problems are **stale facts in the session-rollover machinery**:

1. **`/session-rollover` describes a procedure that no longer exists.** It lists seven steps, including a "counter" that the context-budget script now rejects as retired. The skill has six steps. The command was last edited 2026-08-11; the skill has changed many times since.
2. **Context thresholds are copied into prose and have already drifted once.** `CONTEXT.md` repeats the 160K/200K values held in `context-budget.env`. A copy of the earlier values already survives as the stale "STOP at 152K" example hint in the rollover command.
3. **"Think before coding"** asks for a pre-answer narration step that Opus 5.5 does not need, because its thinking is always on. Its useful core (state your assumptions, ask when unsure, surface tradeoffs) should stay.

Findings by group: Group 1 (dated prompt text): 2 · Group 2 (brittle config files): 5 · Group 3 (tool descriptions): 0 · Group 4 (request config): not applicable, since there is no request-building code in scope.

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.

## Findings

### 1. `/session-rollover` step list is stale — **High**

- **Location:** `.claude/commands/session-rollover.md:9-10`
- **Evidence:** "follow its seven steps in order (prep script → reflect → flush → handoff.md → next-session.md → counter + bootstrap prompt → record completion)."
- **Pattern:** Group 2 — Volatile specifics / Instructions that contradict each other.
- **Why obsolete:**
  - `skills/session-rollover/SKILL.md:65-194` has six numbered steps: record the start → reflect → flush → handoff block → next-session.md → run the launcher.
  - The counter was retired: `scripts/context-budget.sh:86` exits with "was retired … the session record … replaced the counter".
  - "Record completion" is no longer a step of its own. Under a supervisor it now happens inside step 6, *before* `--emit`.
  - History: the command was last changed 2026-08-11 (`23f3b9b`); the skill has had at least five commits since, the latest `7ef5271` on 2026-12-06.
  - Because the wrapper is a numbered script, the agent may look for steps that aren't there.
- **Action:** `rewrite` (proposed only — this is a stale-fact fix in a Group 2 row). Diff hunk A.

### 2. Stale threshold in the rollover argument hint — **Medium**

- **Location:** `.claude/commands/session-rollover.md:3`
- **Evidence:** `argument-hint: "[reason, e.g. 'hook STOP at 152K'] (optional)"`
- **Pattern:** Group 2 — Volatile specifics.
- **Why obsolete:** STOP is now `CONTEXT_DUMB_ZONE_TOKENS=200000` (`context-budget.env:19`, raised from 150K on 2026-12-06). 152K would not trigger STOP today. It is only an example, but it teaches the wrong number.
- **Action:** `rewrite` to a reason without a number. Diff hunk B.

### 3. Threshold numbers duplicated from `context-budget.env` — **Medium**

- **Location:** `CONTEXT.md:249`, `CONTEXT.md:251`
- **Evidence:** "`1` (WARN, ≥160K)" … "`2` (STOP, ≥200K)"
- **Pattern:** Group 2 — Time-sensitive content (keep information in one place) / Volatile specifics.
- **Why obsolete:**
  - The numbers are correct today, and no `work/*/context-budget.env` overrides them.
  - But `CONTEXT.md:243` already says "Thresholds are in `context-budget.env`".
  - `context-budget.env:14-18` tells users to set 120K/150K per item for Haiku or 200K-capped sessions. In those items this always-loaded line would be wrong.
  - Finding 2 shows the copy has already drifted once.
  - `CONTEXT.md:235` also asks that this file stay free of volatile counters.
- **Action:** `rewrite` (proposed only). Diff hunk C.

### 4. "Think before coding" asks for a pre-answer ritual — **Medium**

- **Location:** `CONTEXT.md:197-200`
- **Evidence:** "**Think before coding.** Before answering, say what you'd need to know to answer well and name any assumptions you'd otherwise make silently; ask when uncertain; surface tradeoffs instead of quietly picking. For trivial changes (a typo, an obvious one-liner), use judgement rather than full ceremony."
- **Pattern:** Group 1b — Scaffolds replaced by API features ("plan before acting" / think-first prose).
- **Why obsolete:**
  - Opus 5.5 always thinks, and depth is set by `effort`.
  - A standing instruction to narrate what it would need to know *before every answer* causes over-planning and extra output. The "trivial changes" escape hatch exists only to limit that cost.
  - The rest has a real purpose and is context only the author can give: name silent assumptions, ask when unsure, surface tradeoffs. Keep it.
  - Added 2026-07-06 (`f3516559`) as an adaptation of the Karpathy principles. If you rely on the pre-answer statement as a deliberate working style, decline this hunk.
- **Action:** `rewrite`. Diff hunk D.

### 5. `--loop-mode interactive` presented as the only way to ask — **Low / flag**

- **Location:** `CONTEXT.md:258-259`, compared with `skills/session-rollover/SKILL.md:280-281` and `scripts/launch-next-session.sh:14`
- **Evidence:**
  - `CONTEXT.md`: "Needing the user's input is expressed by rolling over with `--loop-mode interactive`, never by declining to launch."
  - Skill: "expressed by rolling over (interactive mode under a supervisor; the question verbatim in the launcher's First actions otherwise)".
- **Pattern:** Group 2 — Instructions that contradict each other.
- **Why flagged:**
  - The launcher's usage line puts `--loop-mode` under `--emit`, which is the supervised path only. Unsupervised sessions have no such flag, so the `CONTEXT.md` wording covers only half the cases.
  - By blame, `CONTEXT.md` is newer (2026-10-07, `9d79e6d1`) than the skill line (2026-09-21, `7512cf2f`), but the script contract supports the skill.
  - The sentence sits inside the `ROLLOVER_RELAUNCH=auto` approval-gate passage, so the audit flags it rather than rewriting it.
- **Suggested wording, for you to decide:** "…expressed by rolling over (`--emit --loop-mode interactive` under a supervisor; otherwise the question verbatim in the launcher's First actions), never by declining to launch."
- **Action:** `flag`.

### 6. `repo-navigator` is read-only only by prose — **Low / flag**

- **Location:** `.claude/agents/repo-navigator.md:23-27`
- **Evidence:** "Read-only by convention (Bash is available for graphify queries but must not be used for writes): never modify, create, or delete files; never run commands with side effects…"
- **Pattern:** Group 1d — Unenforced instructions (a rule that could be a permission rule written as prose).
- **Why flagged:** The agent is given `Bash`, so nothing enforces read-only. If that guarantee matters (for example, if this agent runs in parallel with a writer), enforce it with a permission rule or a `PreToolUse` hook that allows only `graphify query|path|explain` and read-only commands. Keep the prose too. This is a restriction, so the audit does not remove or rewrite it.
- **Action:** `flag`.

### 7. Status line in an always-loaded file — **Low / flag**

- **Location:** `CONTEXT.md:51`
- **Evidence:** "None are documented yet."
- **Pattern:** Group 2 — Time-sensitive content.
- **Why flagged:** This is status text, and `CONTEXT.md:235` asks this file to carry none. It is true today, since `docs/repo-context/` holds only `README.md` and `_templates/`. It goes stale at the first `/onboard-repo`, unless that skill updates it. It reads as a template placeholder, so it is left for whoever adapts the template.
- **Action:** `flag`.

### Checked and kept (not findings)

- **`CONTEXT.md:256-258`, the bold "`ROLLOVER_RELAUNCH=auto` … is standing authorization … do not ask".** One scoped emphasis that overrides a default ask-first habit and gives its reason. It matches `skills/session-rollover/SKILL.md` step 6 and the config knob (`context-budget.env:31-46`). Kept under keep-list items 5 and 12.
- **"Hard rules from the skill" blocks** in `doc-review.md`, `research-wave.md` and `rlm.md`. They duplicate the skills but agree with them (checked against `skills/doc-review/SKILL.md` Rules, `skills/research-wave/SKILL.md:33`, `skills/rlm/SKILL.md:107,278`). This is working redundancy (keep-list item 8).
- **"Keep the whole response tight — this is a transition, not a status essay"** (checkpoint, session-rollover, decision). Stated positively, with a reason. Not a 1a verbosity booster.
- **Step and phase lists** in `checkpoint.md` (5), `onboard-repo.md` (8), `research-wave.md` (phases 0-4), `rlm.md` (4), `design-for-testability.md` (6 questions), `decision.md` (note fields, promotion steps) and `plan.md` (procedure names). All match their skills.
- **`to-tickets.md:13` "(not `.scratch/`)".** A deliberate override of the vendored skill's `.scratch/` default (`skills/to-tickets/SKILL.md:15,75`), and it names what it overrides. Not migration-relative phrasing.
- **Agent Context Discipline, Goal-driven execution, Service Access and Jev rules.** These are environment facts or specific checks with reasons (keep-list item 1).

## Proposed diff

One finding per hunk. Nothing has been applied. Hunks A–C are Group 2 stale-fact edits: confirm them yourself before applying.

```diff
# Hunk A — finding 1
--- a/.claude/commands/session-rollover.md
+++ b/.claude/commands/session-rollover.md
@@ -8,3 +8,3 @@
 Execute the **session-rollover** workflow defined in `skills/session-rollover/SKILL.md` —
-follow its seven steps in order (prep script → reflect → flush → handoff.md →
-next-session.md → counter + bootstrap prompt → record completion).
+follow its steps in order (record the start → reflect → flush → handoff.md →
+next-session.md → run the launcher).
```

```diff
# Hunk B — finding 2
--- a/.claude/commands/session-rollover.md
+++ b/.claude/commands/session-rollover.md
@@ -3,1 +3,1 @@
-argument-hint: "[reason, e.g. 'hook STOP at 152K'] (optional)"
+argument-hint: "[reason, e.g. 'hook STOP'] (optional)"
```

```diff
# Hunk C — finding 3
--- a/CONTEXT.md
+++ b/CONTEXT.md
@@ -248,5 +248,5 @@
 - Every work-unit boundary: `scripts/context-budget.sh record --label "<what just finished>"`,
-  then act on the exit code. `1` (WARN, ≥160K) — wrap up the unit, then ask the
+  then act on the exit code. `1` (WARN) — wrap up the unit, then ask the
   user whether to roll over (`session-rollover`; declined = write ahead to disk).
-  `2` (STOP, ≥200K) — finish only the current atomic step and roll over
+  `2` (STOP) — finish only the current atomic step and roll over
   immediately, no ask.
```

```diff
# Hunk D — finding 4
--- a/CONTEXT.md
+++ b/CONTEXT.md
@@ -197,4 +197,3 @@
-1. **Think before coding.** Before answering, say what you'd need to know to
-   answer well and name any assumptions you'd otherwise make silently; ask when
-   uncertain; surface tradeoffs instead of quietly picking. For trivial changes
-   (a typo, an obvious one-liner), use judgement rather than full ceremony.
+1. **Surface assumptions.** Name any assumption you'd otherwise make silently;
+   ask when uncertain; surface tradeoffs instead of quietly picking.
```

**Search before applying.**
- *Hunk A:* "seven steps" also appears in `docs/context-budget-explainer.html`. Check whether it describes the same rollover procedure, and update it to match.
- *Hunk D:* "Think before coding" also appears in `docs/recommended-tooling.md`, `docs/workspace-structure.md` and `docs/workspace-structure.html`, where it is a Karpathy-principle label. Update them, or keep the old label there on purpose. The mention in the backlog archive is history; leave it.
- *If you apply A–C:* this is a template-repo change, so `CONTEXT.md` → Template Backlog asks for a backlog card update.
