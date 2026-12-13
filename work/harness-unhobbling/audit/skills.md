# Prompt audit — `skills/` (workspace-authored skills only)

## Assumptions

- **Project root:** `/Users/kashif/DevStuff/ai-workspace-template`. The scope is narrower than the root: only `skills/` was audited, and no files outside it were read or searched, apart from checking that the paths the skills name exist (see the Volatile-specifics check below).
- **Scope:** the skills `skills/vendored-skills.md` lists as workspace-authored: `checkpoint`, `session-rollover`, `create-work-item`, `decision-log`, `design-for-testability`, `doc-review`, `onboard-repo`, `research-wave` (with `references/*.md`), `rlm` (with the prompt strings in `scripts/rlm_repl.py`), `jev` (its `SKILL.md` only). `plans` is included too: `CONTEXT.md` indexes it as a workspace skill, and no upstream lists it. I also audited `skills/vendored-skills.md`, the catalog itself.
- **Left out as vendored:** every skill the catalog attributes to Matt Pocock, Addy Osmani or pstack, plus `skills/jev/typesafe-ai/` (vendored from TypeSafe). **`rlm` is a borderline case.** Its own header says "Vendored" from `brainqub3/claude_code_rlm`, but the catalog calls it workspace-authored, and its Jev and context-budget sections are clearly the workspace's own. I audited it (see finding 2).
- **Target model:** Claude Opus 5.5 for every `SKILL.md`. These are coding-agent configuration files, so they are checked against the model running the audit, and none of them pins its own model. The rlm leaf system prompt (`rlm_repl.py`) goes to whatever the `haiku` alias resolves to in the installed Claude Code, which is presumably the current Haiku.
- **Git history not consulted.** Step 2 (git blame for provenance) was skipped because this session hit its context-budget WARN threshold. So no finding is dated by blame, and conflicts are not ordered by history.
- **No symbolic links** inside `skills/`; the project-wide listing shows links only at the root (`CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, …) and under `work/`.
- .env files, credential files, private keys, and a coding agent's settings and MCP files are outside this audit, so a prompt or model ID kept in one may not have been checked.
- **No non-Anthropic provider markers** in scope. Jev (TypeSafe) is reached only through `scripts/jev.sh`, a typed-classification CLI, not an LLM prompt surface.

## Summary

**The surface is in good shape.** These skills already follow most of what the audit looks for. They state goals with "Done when" criteria rather than scripted choreography, give reasons next to their constraints, use emphasis sparingly, and point to files instead of copying them. Every one of the 49 repository paths the skills name exists, and every script flag spot-checked is defined (`launch-next-session.sh --emit/--clear/--dry-run/--skip-freshness`, `context-budget.sh supervised`, `onboard-repo.sh --refresh`, `fleet.sh dispatch-open`, `CONTEXT_DUMB_ZONE_TOKENS=200000`).

The three findings most worth acting on:

1. **The research-wave pass brief makes fan-out mandatory.** "Fan out roughly five sub-agents" runs on every subject, whether or not its clusters are big enough to pay back a sub-agent's start-up reading.
2. **The `rlm` description shouts trigger text at a skill the model can't invoke.** It uses `WHENEVER`/`ESPECIALLY` and a list of example phrases, but the frontmatter sets `disable-model-invocation: true`, so the routing text does nothing.
3. **research-wave disagrees with itself on the sub-agent return limit.** `SKILL.md` says ~12 lines and `pass-brief.md` says 15. This is flagged only: it is a limit, so the user picks the number.

**Counts:** Group 1: 2 findings (1 medium, 1 low). Group 2: 5 findings (3 medium, 2 low). Group 3: 0. Group 4: 1 (low). In total, 4 edits are proposed and 4 items are flagged.

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.

`skills/rlm/scripts/rlm_repl.py` holds agent-loop code (`rlm_query` starts nested `claude -p` agents). A `harness-audit` pass over it is the next step if you want that loop reviewed.

## Findings

### F1 — Mandatory fan-out in the pass brief (medium)

- **Location:** `skills/research-wave/references/pass-brief.md:51-53`
- **Evidence:** "Fan out roughly five sub-agents across `<clusters>`, launched in one message so they run concurrently."
- **Pattern:** Group 1d, standing delegation mandates. Also tagged Mis-calibrated sub-agents.
- **Why obsolete:** A mandate fires whether or not the work splits. Each blocking sub-agent re-reads what it needs, so cost multiplies. Opus-tier models already delegate readily. `SKILL.md:20` puts the cost at "five to eight agents per subject", and most of that comes from this line. Keep the leaning toward parallel work, but tie it to clusters that are actually independent and big enough to pay back the start-up reading.
- **Action:** `rewrite`. The replacement text is in the diff. Re-test on a real wave afterward.

### F2 — `rlm` calls itself vendored; the catalog calls it workspace-authored (medium)

- **Location:** `skills/rlm/SKILL.md:29` vs `skills/vendored-skills.md:91-94`
- **Evidence:** "> **Vendored, runtime-neutral skill.**" vs "Workspace-authored skills (`checkpoint`, … `rlm`, `jev`) live alongside these".
- **Pattern:** Group 2, instructions that contradict each other.
- **Why obsolete:** An agent that applies the vendoring rules to this file ("keep it pristine", "edit the patch, not `SKILL.md`") would refuse or reroute edits to a skill this workspace owns. The Jev and context-budget sections show it is adapted, and the sync script does not cover it. History could not order the two lines. I propose changing `rlm/SKILL.md` because the code supports the catalog: `sync-vendored-skills.sh` knows only three upstreams.
- **Action:** `rewrite` to "Adapted" and keep the source and license line. Proposed only; confirm before applying.

### F3 — `rlm` description: shouted trigger text on a skill the model can't invoke (medium)

- **Location:** `skills/rlm/SKILL.md:3-16` (frontmatter `description`), with `disable-model-invocation: true` at line 24
- **Evidence:** "Use this WHENEVER the user points you at a big context … ESPECIALLY when … Trigger it even if the user doesn't say "RLM": phrases like "this file is huge", "go through the whole log", … are all signals to use this skill. Prefer it over dumping the file into chat."
- **Pattern:** Group 2, trigger-case enumeration, plus Group 1a pressure language (Boosters).
- **Why obsolete:** Keep-list item 6 allows calibrated urgency only in text whose job is routing. With model invocation disabled, this description routes nothing; only a person reads it in the skill list. So the caps and the list of example phrases are pure cost. The upstream wording came from a model-invoked version.
- **Action:** `rewrite` to a plain statement of what the skill does and when it fits (see diff). If you ever make `rlm` model-invoked again, write the trigger as intent categories and test it with a trigger eval.

### F4 — Worked-example archaeology in `plans` (medium)

- **Location:** `skills/plans/SKILL.md:131-132`
- **Evidence:** "Ran end to end in `jev-integration/plans/01-gated-integration` (decisions.md, L48 verdict)."
- **Pattern:** Group 2, history narratives (incident IDs, PR numbers).
- **Why obsolete:** The recipe's authority is the three steps that follow, not the run that proved them. The backlog ID `L48` means nothing to a reader without that context, and the pointer goes stale when that work item is archived. The path exists today.
- **Action:** `remove`. Decline this hunk if you want the worked example kept as a pointer; in that case drop only the `L48` reference.

### F5 — Conflicting return limits for research-wave agents (flag)

- **Location:** `skills/research-wave/SKILL.md:32-33` vs `skills/research-wave/references/pass-brief.md:80`
- **Evidence:** "Every agent reports to a **file** and returns **at most ~12 lines**" vs "**Return at most 15 lines.**". `fact-check-brief.md:83` says 12.
- **Pattern:** Group 2, instructions that contradict each other.
- **Why flagged:** This passage is a limit, so the rules say flag it rather than rewrite it. The pass lead hands back more fields than a fact-checker does (status, counts, contradictions, findings, open items), so 15 may well be deliberate. In that case, `SKILL.md` should say "≤12 lines (15 for a pass lead)". You decide which number holds. The cap itself is an inter-agent hand-off contract with a stated reason (the orchestrator's context), not a reader-facing word cap, so 1f does not apply.

### F6 — `superpowers:brainstorming` named as the usual starting skill (low, flag)

- **Location:** `skills/checkpoint/SKILL.md:132-133`
- **Evidence:** "continue with the right starting skill (often `superpowers:brainstorming`)"
- **Pattern:** Group 2, volatile specifics, plus Group 1c strategy coaching.
- **Why flagged:** The superpowers plugin is optional (`docs/recommended-tooling.md:41`). Without it, the catch-up prompt names a skill that doesn't exist. A missing installed tool doesn't contradict the repo, so this isn't high confidence. A possible rewrite: "(the governing skill from the work item's README, or `superpowers:brainstorming` where that plugin is installed)".

### F7 — Fact-checker told to presume an error (low, flag)

- **Location:** `skills/research-wave/references/fact-check-brief.md:10-12`
- **Evidence:** "read adversarially: assume at least one claim is wrong until you prove otherwise."
- **Pattern:** Group 1a, register pressure. No row documents this exact case, hence low.
- **Why flagged:** A presumed-guilty framing pushes toward manufactured findings. The same brief defines a `CLEAN` return, and `method-rules.md:71-75` warns that errors run both ways. A test of a softer wording: "Your value is finding what they got wrong, in either direction; `CLEAN` is a valid result when the checks hold."

### F8 — Stale context-window comment for the leaf model (low, flag)

- **Location:** `skills/rlm/scripts/rlm_repl.py:82-83`
- **Evidence:** "default: haiku -- cheap, 200K-token window, strong at extraction/classification"
- **Pattern:** Group 2, volatile specifics, and Group 4 (request-building code).
- **Why flagged:** 200K was Claude Haiku 4.5's window. Claude Haiku 5.5 has 1M. The `haiku` alias resolves in the installed Claude Code, not in this repository, so the audit can't confirm which model it reaches. Batch sizing (`JEV_BATCH = 50`, "keep the chunks fat") doesn't depend on the number, so the comment is the only thing that drifts. A possible rewrite: "default: haiku -- the installed Claude Code's current Haiku alias; cheap, strong at extraction/classification".

### Looked at and kept (not findings)

- **"Common rationalizations" tables in every skill.** Each pairs an incident with a current rule ("Reality" opens with what to do). That is the reason behind a constraint (keep-list item 1), not archaeology.
- **`session-rollover:276-282`.** "A committed `ROLLOVER_RELAUNCH=auto` IS your authorization … Do not ask for permission." This is single, scoped emphasis against a failure the workspace records (`CONTEXT.md` repeats it). Keep-list item 5. The copies agree, so the duplication is keep-list item 8.
- **The "Measured checkpoint (mandatory …)" blocks in `onboard-repo` and `rlm`.** Exact commands for a fragile operation, and the copies agree (keep-list items 3 and 8).
- **`doc-review` PHASE 0 gate and `research-wave` PHASE 0 gate.** Deliberate, named gates on user input in user-invoked skills. Not blanket approval rules.
- **`rlm_repl.py` `DEFAULT_LEAF_SYSTEM`.** A minimal format contract whose `N: label` output a parser depends on, and the comment says so. Format-sensitive output, so it stays.
- **`session-rollover:265-266` "(probed 2026-10-15, claude 2.1.300)".** A behavior claim about the installed tool with its verification date. That date is exactly what the Volatile-specifics row asks for.
- **Group 3 (tool descriptions):** zero findings. These skills define no tools.

## Proposed diff

One finding per hunk. Nothing has been applied.

```diff
--- a/skills/research-wave/references/pass-brief.md
+++ b/skills/research-wave/references/pass-brief.md
@@ F1 @@
 ## Your agent graph
 
-Fan out roughly five sub-agents across `<clusters>`, launched in one
-message so they run concurrently. Each writes its raw findings with
-verbatim evidence quotes into `<item directory>/pass/<cluster>.md`.
+Give a sub-agent each cluster in `<clusters>` that is independent of the
+others and large enough to repay a sub-agent's start-up reading; launch
+them in one message so they run concurrently, and work a small cluster
+yourself. Each cluster's raw findings, with verbatim evidence quotes, go
+into `<item directory>/pass/<cluster>.md`.
```

```diff
--- a/skills/rlm/SKILL.md
+++ b/skills/rlm/SKILL.md
@@ F2 @@
-> **Vendored, runtime-neutral skill.** This `SKILL.md` is plain markdown any agent
+> **Adapted, runtime-neutral skill** (workspace-owned; not covered by
+> `scripts/sync-vendored-skills.sh`). This `SKILL.md` is plain markdown any agent
```

```diff
--- a/skills/rlm/SKILL.md
+++ b/skills/rlm/SKILL.md
@@ F3 @@
 description: >-
-  Recursive Language Model (RLM) loop for processing a context that is too large
-  to read into the conversation directly. Loads the context as a variable in a
-  persistent Python REPL and answers the query by writing code that probes,
-  chunks, and programmatically sub-queries a cheap LLM (`llm_query`) over slices
-  of it, then aggregates. Use this WHENEVER the user points you at a big context
-  file/log/transcript/codebase/scraped corpus (anything from ~50K chars up to
-  millions) and asks a question that needs most of the content -- counting,
-  aggregating, classifying every item, multi-hop lookup, or summarising the whole
-  thing -- ESPECIALLY when the answer "depends on almost every line" and a single
-  retrieval/grep won't do. Trigger it even if the user doesn't say "RLM": phrases
-  like "this file is huge", "go through the whole log", "how many X across all of
-  these", "label every row", or "it won't fit in context" are all signals to use
-  this skill. Prefer it over dumping the file into chat.
+  Answer a query over a context too large to read into the conversation (from
+  ~50K chars to millions) by loading it into a persistent Python REPL and
+  sub-querying a cheap LLM over chunks of it. For questions that need most of
+  the content: counting, classifying every item, multi-hop lookup, or
+  summarising the whole thing, where a single grep won't do.
```

```diff
--- a/skills/plans/SKILL.md
+++ b/skills/plans/SKILL.md
@@ F4 @@
 For an effort that starts with an open decision (the wayfinder shape) and
-should run to delivery on one board. Ran end to end in
-`jev-integration/plans/01-gated-integration` (decisions.md, L48 verdict).
+should run to delivery on one board.
```

**Out-of-band check for the diff:** neither `scripts/check-skill-descriptions.sh` nor any test was read for assertions on the exact `rlm` description text. It bounds model-invoked descriptions only, and `rlm` is user-invoked, but grep `scripts/tests/` for the old wording before applying F3.

## Verifying the changes

- **F1:** run one real wave before and after with the same subjects. Compare agent count, cost per subject, and the fact-check verdict counts (`CONFIRMED`/`OVERSTATED`/`WRONG`).
- **F2, F4:** these are fact fixes. Re-read the edited lines against `vendored-skills.md` and `docs/plans.md`.
- **F3:** a description change on a user-invoked skill affects only the skill list. Confirm `/rlm` still appears and launches.
