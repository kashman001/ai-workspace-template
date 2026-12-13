# Findings — harness-unhobbling (reconcile 06-reconcile-w1)

**Status:** awaiting the user's approval (node `07-approve-verdicts`). Edit any verdict in place, answer the open questions, then run `scripts/plan.sh done 07-approve-verdicts --by human --project=harness-unhobbling` (or tell the agent).

**Sources:** manual passes `findings/02`–`05` and the Claude audits `audit/{core,skills,vendored,docs,harness}.md`. The audits are Claude-only tools, so their output counts as input, not verdict. A helper drafted the merge; the orchestrator re-checked a sample on disk (F23, F25, F31, F48, F51, F86, F92, and the adapter table behind F03) and every sample held. The vendor-neutral rule (`decisions.md`) applies throughout: a rule that a hook makes redundant only in some runtimes gets keep or move-to-adapter, never cut.

**Runtime facts** (`docs/context-budget.md` "Vendor hook deployments"; `scripts/hooks/context-budget-adapters.conf`):
- **In-band WARN/STOP push:** wired for all seven runtimes. Untrusted Codex skips hooks silently, and Copilot CLI hooks don't run outside `trustedFolders`. There, agent-side `register`/`record` is the only path.
- **Hook `register`:** Claude Code, Codex, Copilot CLI, Copilot VS Code, Antigravity. Gemini and OpenCode register by hand.
- **Reading `.claude/`:** only Claude Code reads `.claude/commands/` and `.claude/agents/`. Every runtime reads `CONTEXT.md` and `skills/`.
- **Claude-only remedies:** the effort parameter exists only in Claude. The nearest equivalents are Codex `model_reasoning_effort` and Gemini's thinking budget; for Copilot and OpenCode it depends on the model. "The model thinks anyway" has been verified on Opus 5.5 only.

**Totals:** 124 rows. 59 drift-fix, 26 upstream-report, 18 soften, 13 needs-decision, 20 keep, 2 cut. 11 fix groups.

## User answers (2026-12-12, recorded one by one)

- **Q1 → keep, reword.** Keep `record` at unit boundaries in `CONTEXT.md`, reworded as "ledger label + the fallback when no hook has spoken". Cut onboard-repo and rlm to once per repo / per phase. F04 → soften (reword), F35 → soften.
- **Q2 → keep STOP until the probe reports.** Spin the budget probe out as its own work item (created at 08-reconcile-w2). F05 stays keep.
- **Q3 → move to skill.** Leave a one-line pointer in `CONTEXT.md`; the full rule stays in session-rollover step 6. F07 → soften (pointer); F06 wording fixed either way.
- **Q4 → soften.** "When the request is ambiguous or a wrong assumption would be costly, name it and ask"; drop the mandatory preamble. F08 → soften (G6 label copies follow G1).
- **Q5 → thin pointers + check.** Every `.claude/commands` wrapper becomes a 2–3 line pointer to its skill, keeping only boundary rules; add a check that flags a wrapper restating steps (feeds the recurring drift-check node). F20–F22 → drift-fix in G2.
- **Q6 → make conditional.** doc-review, why and the research-wave pass brief state when a separate agent is worth it and let the agent choose the count; shorten doc-review's gate. Keep research-wave's pipeline and its independence rule (F47). F36–F39 → soften in G3b.
- **Q7 → hands-off only + visible.** Gate the silence page/kill to hands-off mode, export the limit to the child so its prompt states it, and fix `context-budget.md` to one rule. F50 → drift-fix (G4 code, G5 doc), F51 → soften.
- **Q8 → fix the prompt.** Point `launch-next-session.sh:405` at `>>> START HERE <<<`, update the two tests, amend TADR-0003. F31 → drift-fix in G4.

All 8 questions answered. **Approved by the user (2026-12-12): the rest of the table as written.** Leftovers from the audit sessions: retire (user).

## Open questions for the user

1. **Budget-check cadence (F04, F35).** Recording the budget at every unit boundary, plus after every step in onboard-repo and rlm, looks like a #7 ritual where hooks push. But it's the only signal for untrusted Codex, Gemini and OpenCode, and its labels are the budget probe's only data. *Recommend: keep it at unit boundaries, reworded as "ledger label + fallback when no hook spoke". Cut onboard-repo and rlm to once per repo / per phase.*
2. **STOP behaviour (F05).** Keep "finish the atomic step, roll over, no ask", or reword WARN/STOP now to show the room left? *Recommend: keep until the budget probe reports.*
3. **The `ROLLOVER_RELAUNCH=auto` bold block in `CONTEXT.md` (F07).** Seven bold lines load every session for a mode that ships off. *Recommend: move it to session-rollover step 6 (which already has it) and leave a one-line pointer.*
4. **"Think before coding" (F08).** The mandatory "say what you'd need to know" preamble is a #3 scaffold, and its redundancy has been verified on Claude only. *Recommend: soften it to "when the task is ambiguous". Decline if you want it as a working style for all runtimes.*
5. **Thin the `.claude/commands` wrappers (F22).** The copies have already drifted twice (F20, F21). *Recommend: make them two-line pointers to the skill, keeping only boundary rules. This affects Claude Code only.*
6. **Fixed sub-agent rosters (F36–F39).** doc-review runs 6+ reviewers behind a 7-question gate, why runs one sub-agent per source, and pass-brief says "~five". *Recommend: make all four conditional. Keep research-wave's user-invoked pipeline (F47).*
7. **The 4-hour silence kill (F50, F51).** The code kills in both modes, and the docs contradict each other. *Recommend: gate the kill to hands-off mode and tell the child the limit.*
8. **Bootstrap "First actions" (F31).** The launcher prompt sends the agent to "First actions", but 22 of 33 live launchers don't have that section. TADR-0003 pins the wording and two tests check it. *Recommend: fix the prompt to name a heading every launcher has, and amend TADR-0003.*

## Findings

| ID | file:line | cat | summary | runtimes | sources | verdict | group |
|---|---|---|---|---|---|---|---|
| F01 | `CONTEXT.md:248-250` (+ `context-budget.md:142-146`) vs `session-rollover:29-32` | drift | Three versions of the WARN rule; the always-loaded one always asks | all | 02#2 | drift-fix | G1 (+G5) |
| F02 | `CONTEXT.md:249,251` | 7/drift | Threshold numbers copied in; a per-item override shows the wrong limit | all | 02#13, audit/core §3 | soften (point to the env) | G1 |
| F03 | `CONTEXT.md:245-247` | drift | `register` without `--project` never binds the item: per-item thresholds are lost and the launcher fails with `not_owner`. The hook-runtime list is wrong (adapters show 5) | all | 04#5 | drift-fix | G1 |
| F04 | `CONTEXT.md:248` | 7 | `record` at every unit boundary even where a hook pushes | untrusted Codex, Gemini, OpenCode | 02#11 | needs-decision (Q1) | G1 |
| F05 | `CONTEXT.md:251-252`, `session-rollover:24-28` | 7 | STOP = finish the atomic step, roll over, no ask | all | 02#12, 03#25, 05, audit/harness F1 | keep pending the probe (Q2) | — |
| F06 | `CONTEXT.md:256-259`, `context-budget.env:39-41` | drift | "auto … starts attached", but the code treats manual and auto the same; `--loop-mode interactive` exists only under `--emit` | Claude Code, Codex, Copilot CLI | 04#6, audit/core §5 | drift-fix | G1 |
| F07 | `CONTEXT.md:256-262` | 4/9 | Bold auto-relaunch authorization in every session | all | 02#21; audit/core kept | needs-decision (Q3) | G1 |
| F08 | `CONTEXT.md:197-200` | 3 | Mandatory think-aloud preamble | all | 02#20, audit/core §4 | needs-decision (Q4) | G1 |
| F09 | `CONTEXT.md:205-206` | 1 | "loop until verified" has no bound | all | 02#18 | soften | G1 |
| F10 | `CONTEXT.md:214-215` | 1/9 | "Always re-read before asserting" | all | 02#19 | soften (after compaction / may have changed) | G1 |
| F11 | `CONTEXT.md:232` | 6/drift | "tool-heavy work goes to a narrowed child", but only the navigator exists | all | 02#16 | soften | G1 |
| F12 | `CONTEXT.md:101-102` vs `decision-log:41` | drift | Tier 1 "always" vs "non-trivial"; 17 of 40 commits comply | all | 02#8, 03#15 | drift-fix | G1 |
| F13 | `CONTEXT.md:140` vs `recommended-tooling.md:317-321` | drift | "Run setup once per repo" vs "ships configured" | all | 03#2 | drift-fix | G1 |
| F14 | `CONTEXT.md:241` | drift | "degrades regardless of window" vs the TADR-0016 probe | all | audit/docs F18 | drift-fix (with F59) | G1 |
| F15 | `CONTEXT.md:159-160` | 4 | Host-specific Remote IDE line is always loaded | all | 02#23 | cut (pointer in `docs/README.md`) | G1 |
| F16 | `CONTEXT.md:79,81` | 4 | `inbox.sh`/`board.sh` flag detail | all | 02#24 | soften | G1 |
| F17 | `CONTEXT.md:121-135` | 4 | Skill one-liners (paid twice in Claude Code) | non-Claude runtimes have no other index | 02#22 | keep | — |
| F18 | `CONTEXT.md:13-17` | — | Canary | all | 02#25 | keep | — |
| F19 | `CONTEXT.md:51` | drift | "None are documented yet" | all | audit/core §7 | keep (template placeholder) | — |
| F20 | `.claude/commands/session-rollover.md:3,9-14` | drift | Seven steps and a removed prep script vs the skill's six; stale 152K | Claude Code | 02#1, 03#5, audit/core §1-2 | drift-fix | G2 |
| F21 | `.claude/commands/decision.md:15-19` vs `decision-log:115-124` | drift | Drops two ADR-promotion rules (audit/core's "matches" is wrong) | Claude Code | 03#6 | drift-fix | G2 |
| F22 | `.claude/commands/{checkpoint,research-wave,doc-review,rlm,design-for-testability,onboard-repo,plan,triage}.md` | 4/drift | Wrappers restate skill steps and rules | Claude Code | 02#14-15, 03#7 | needs-decision (Q5) | G2 |
| F23 | `checkpoint:81-87` vs `handoff:15` | drift | checkpoint delegates to handoff, which writes to `$TMPDIR` | all | 03#3, audit/vendored §18 | drift-fix | G3a |
| F24 | `checkpoint:47-50,196` vs `CONTEXT.md:223-224` | drift | Gotchas and decisions sent to agent memory | all | 03#4 | drift-fix | G3a |
| F25 | `checkpoint:132-133` | drift | Names `superpowers:brainstorming`, a Claude-only plugin | all | 03#17, audit/skills F6 | drift-fix | G3a |
| F26 | `checkpoint:90-93` vs `session-rollover:137-140` | drift | Opposite ledger-insert anchor rules | all | 03#13 | drift-fix | G3a |
| F27 | `create-work-item:141` vs `work-directory-conventions.md:78`, `session-rollover:136` | drift | Three ledger-heading spellings | all | 03#12 | drift-fix | G3a |
| F28 | `session-rollover:35-36` vs `:330` | drift | "~20K median" vs "10-20K" | all | 03#14 | drift-fix | G3a |
| F29 | `checkpoint:39` | 4/9 | "Do these in order … do NOT" | all | 03#23 | soften | G3a |
| F30 | `checkpoint:182-193`, `create-work-item:178-187`, `session-rollover:334-343` | 1 | Completion check stated twice | all | 03#24a | soften | G3a |
| F31 | `launch-next-session.sh:405` vs `create-work-item:102` | drift | Prompt says "First actions"; 22 of 33 launchers lack it | Claude Code, Codex, Copilot CLI | 04#2 | needs-decision (Q8) | G4 |
| F32 | `rlm:29` vs `vendored-skills.md:123` | drift | "Vendored" vs "workspace-authored" | all | 03#9, audit/skills F2 | drift-fix | G3b |
| F33 | `vendored-skills.md:123-126` | drift | List omits `plans` and doesn't classify `why` | all | 03#10 | drift-fix | G3b |
| F34 | `rlm:3-16,24` | 9 | WHENEVER/ESPECIALLY | Claude Code | 03#8, audit/skills F3 | soften | G3b |
| F35 | `onboard-repo:30-34`, `rlm:270-276` | 1/7 | Mandatory budget record after every step | all (hookless runtimes depend on it) | 03#21-22 | needs-decision (Q1) | G3b |
| F36 | `doc-review:58-62,74-77` | 6 | Fixed roster of 6+ reviewers | sub-agent runtimes | 03#18 | needs-decision (Q6) | G3b |
| F37 | `doc-review:25-29` | 4 | Seven-question gate plus a confirmation round | all | 03#19 | needs-decision (Q6) | G3b |
| F38 | `why:71-73` | 6 | One sub-agent per source | sub-agent runtimes | 03#20 | needs-decision (Q6) | G3b |
| F39 | `research-wave/references/pass-brief.md:51-53` | 6 | "~five sub-agents" | sub-agent runtimes | audit/skills F1 | needs-decision (Q6) | G3b |
| F40 | `research-wave:32-33` vs `pass-brief.md:80` | drift | Return limit 12 vs 15 lines | all | audit/skills F5 | drift-fix | G3b |
| F41 | `research-wave/references/fact-check-brief.md:10-12` | 9 | "assume at least one claim is wrong" | all | audit/skills F7 | soften | G3b |
| F42 | `plans:131-132` | drift | Stale "L48 verdict" pointer | all | audit/skills F4 | drift-fix (cut the reference) | G3b |
| F43 | `rlm/scripts/rlm_repl.py:82-83` | drift | Stale "haiku 200K" comment | Claude Code | audit/skills F8 | drift-fix | G3b |
| F44 | `design-for-testability:73-82` vs `:88` | drift | Five answers vs a check for six | all | 03#16 | drift-fix | G3b |
| F45 | `decision-log:156-162`, `plans:231-240`, `design-for-testability:86-91` | 1 | Completion check stated twice | all | 03#24b | soften | G3b |
| F46 | `plans:59-68,101-104` | 2 | One reconcile per wave plus one final review | all | 03#26 | keep | — |
| F47 | `research-wave:17-20,126-130` | 6 | User-invoked, cost stated | all | 03#27 | keep | — |
| F48 | `hooks/context-budget-hook-lib.sh:100-102` vs `session-rollover:226-228` | drift | STOP text says "BARE --emit" for every session | all 7 | 04#1, audit/harness F6 | drift-fix (make it conditional) | G4 |
| F49 | same lines | 9 | "BARE" and "never" casing | all 7 | 04#8 | soften (with F48) | G4 |
| F50 | `session-loop.sh:398,257-286` vs `context-budget.md:582` vs `:589` | drift | Kill/page has no mode gate; the doc contradicts itself | supervised runtimes | 04#3 | needs-decision (Q7) | G4 (+G5) |
| F51 | `context-budget.env:108` → `session-loop.sh:280-281` | 8 | Invisible 4 h silence kill | supervised runtimes | 02#10, 04#4, audit/harness F3 | soften (show it to the child) | G4 |
| F52 | `context-budget.sh:1035-1052`, `hooks/context-budget-claude-session-hook.sh:14` | drift | Re-register on resume/compact drops the manual binding (matcher `*`) | Claude Code | audit/harness F8 | drift-fix (+ test) | G4 |
| F53 | `launch-next-session.sh:14` vs `:76` | drift | Header shows `--emit [<abs-path>]`, which the parser refuses | launcher users | 04#7 | drift-fix | G4 |
| F54 | `launch-next-session.sh:405`, `session-loop.sh:90-92` | 7/8 | Chain cap and stall limit are invisible | supervised runtimes | audit/harness F2, 04#9 | keep (a countdown is itself a #7 cue) | — |
| F55 | `hooks/context-budget-hook.sh:162` | 7 | WARN/STOP arrives inside a tool result | Claude Code | audit/harness F4 | keep (test later) | — |
| F56 | `fleet.sh:160-186,194-238` | 6/7 | Children restart cold | Claude Code | audit/harness F5 | keep (measure first) | — |
| F57 | `context-budget.sh:292-303,1066-1090` | 7 | No usage by billing class | all | audit/harness F7 | keep (input to the budget item) | — |
| F58 | `session-loop.sh:450,493-501` | 8 | Min-lifetime and stall backstops | supervised runtimes | 04#9 | keep | — |
| F59 | `context-budget.md:8-9` vs `:220-228` | drift | Blanket degradation claim | all | audit/docs F10 | drift-fix | G5 |
| F60 | `context-budget.md:258,795,1044` | drift | `repos/ai-workspace-template/` prefix | all | 02#3, audit/docs F3 | drift-fix | G5 |
| F61 | `context-budget.md:110,1037` | drift | Evidence files are gone | all | 02#4, audit/docs F7 | drift-fix | G5 |
| F62 | `context-budget.md:815-816` | drift | Links to a missing section | all | audit/docs F4 | drift-fix | G5 |
| F63 | `context-budget.md:40` | drift | Says ~9K; it's ~19K | all | audit/docs F5 | drift-fix | G5 |
| F64 | `context-budget.md:1020` | drift | Example threshold 150000 | all | audit/docs F9 | drift-fix | G5 |
| F65 | `context-budget.md:99-110` | 9 | "CONFIRMED" narrative | Copilot VS Code | audit/docs F11 | soften | G5 |
| F66 | `context-budget.md:120-131` | 9 | Caps around the under-count warning | Copilot VS Code | audit/docs F12 | soften | G5 |
| F67 | `context-budget.md:565-572` vs `session-loop.sh:95` | drift | "Default" column shows env values, not code defaults | supervised runtimes | 02#9, 04#10 | drift-fix | G5 |
| F68 | `workspace-structure.md:131` | drift | `.claude/` described wrongly | Claude Code | 02#5, audit/docs F21 | drift-fix | G6 |
| F69 | `workspace-structure.md:909-939,1034-1039` | drift | "Verbatim" principles copy has drifted | all | 02#6, audit/docs F25 | drift-fix (pointer) | G6 |
| F70 | `workspace-structure.md:366-369` | drift | Counts 9/7; actual 8/10 | all | audit/docs F19 | drift-fix | G6 |
| F71 | `workspace-structure.md:627` | drift | Sync script described as Matt-only | all | audit/docs F20 | drift-fix | G6 |
| F72 | `workspace-structure.md:108-109,166-170,1049-1050,1076-1077` | drift | GEMINI.md missing | Gemini | audit/docs F22, F26 | drift-fix | G6 |
| F73 | `recommended-tooling.md:19-29` | drift | Required table missing gitleaks, `ps`, hooksPath | all | audit/docs F28 | drift-fix | G6 |
| F74 | `agents/issue-tracker.md:126-130` | drift | Vendored skills called "optional" | all | audit/docs F27 | drift-fix | G6 |
| F75 | `template-usage.md:170-173` | drift | Prune leaves `session-state.json` | all | audit/docs F29 | drift-fix | G6 |
| F76 | `template-usage.md:4,232-234` | drift | Points to the degraded bootstrap path | all | audit/docs F30 | drift-fix | G6 |
| F77 | `workspace-setup.md:96` | drift | `--clone-repos` doesn't populate `references/` | all | audit/docs F31 | drift-fix | G6 |
| F78 | `for-non-engineers.md:68` | drift | Says six terms; there are seven | humans | audit/docs F33 | drift-fix | G6 |
| F79 | `remote-ide.md:39`; `runbooks/remote-ide.md:186` | drift | Layer and section miscounts | humans | audit/docs F34, F36 | drift-fix | G6 |
| F80 | `workspace-structure.md:79,95-96` | drift? | "Local lock" is ambiguous | all | audit/docs F23 | keep | — |
| F81 | `for-non-engineers.md:60-62` | drift? | Fallback for "not installed" | humans | audit/docs F37 | keep | — |
| F82 | `operational-knowledge.md:26-42` | drift | Old per-runtime registry | all | audit/docs F1 | drift-fix | G7 |
| F83 | `operational-knowledge.md:425-463` | drift | Retired lock entry still gives instructions | all | audit/docs F2 | cut | G7 |
| F84 | `operational-knowledge.md:253-272` | drift | Retired "Never" bullet | all | audit/docs F13 | drift-fix | G7 |
| F85 | `operational-knowledge.md:66-69` | drift | Another machine's slug | Claude Code | audit/docs F14 | drift-fix | G7 |
| F86 | `plans.md:48-51` | drift | Says ~60K below WARN; now ~100K. Feeds early rollovers | all | 05, audit/docs F6 | drift-fix | G8 |
| F87 | `plans.md:50`, `operational-knowledge.md:55`, `context-budget.md:222` | drift | Three session-floor figures | all | audit/docs F15 | drift-fix (canonical in G5) | G8 (+G5, G7) |
| F88 | `stakes-to-ceremony.md:27` | 2 | "code-review at every join and reconcile" | all | 02#17 | soften | G8 |
| F89 | `zoom-model.md:17` | drift | 200K called the "usable window" | all | audit/docs F8 | drift-fix | G8 |
| F90 | `zoom-model.md:101` | drift | Missing `.md` | all | 02#26 | drift-fix | G8 |
| F91 | `template-workspace-backlog.html:133-134` | drift | Names a `to-issues` skill that doesn't exist | all | audit/docs F32 | drift-fix | G8 |
| F92 | `.mcp.json.example` + `mcp-setup.md:12,158`, `CONTEXT.md:230,270` | drift | graphify in core MCP, against CLI-first and "optional" (ENOENT this session) | MCP-reading runtimes | 02#7 | drift-fix (move to `mcp-fragments/`) | G9 |
| F93 | `.claude/agents/repo-navigator.md:23-27` | 5 | Read-only by prose only | Claude Code | audit/core §6 | keep | — |
| F94 | `setup-matt-pocock-skills:32,85-89` | drift | Offers to `git mv` CONTEXT.md; writes through the symlink | all | 03#1, audit/vendored §24 | upstream-report (high; local patch first) | GV |
| F95 | `code-review:21`, `implement-spec:16` (+ to-spec, to-tickets, triage) | drift | "Run setup-matt-pocock-skills" | all | 03#2 | upstream-report | GV |
| F96 | `code-review:39` | drift | Spec search skips `work/<effort>/spec.md` | all | 03#31, audit/vendored §1 | upstream-report | GV |
| F97 | `ask-matt:33,47` | drift | `.scratch`, ~150k, `/compact` | all | 03#32, audit/vendored §2, §5 | upstream-report | GV |
| F98 | `triage:15-17` (our adapted header) | drift | "optional global … skip" | all | 02#15, 03#11, audit/vendored §12 | drift-fix (ours) | GV |
| F99 | `to-tickets:75` vs `:15` | drift | `.scratch` in the body | all | audit/vendored §13 | upstream-report | GV |
| F100 | `doubt-driven:18,24-35` | 2 | Body still fires on nearly every commit | all | 03#28 | upstream-report | GV |
| F101 | `doubt-driven:124,132` | 2/9 | Mandatory offer every cycle | all | audit/vendored §6 | upstream-report | GV |
| F102 | Addy skills (§3/§10 lines) | drift | Skill names that don't resolve | all | audit/vendored §3, §10 | upstream-report | GV |
| F103 | `code-review:74,80` | 4 | "Under 400 words" | all | audit/vendored §4 | upstream-report | GV |
| F104 | `implement-spec:26,32-43` | 6 | Fixed implementer/merger roles | sub-agent runtimes | 03#29 | upstream-report | GV |
| F105 | `research:15`, `grilling:35`, `wayfinder:126` | 6 | Fresh agent for every lookup | sub-agent runtimes | 03#30 | upstream-report | GV |
| F106 | `improve-codebase-architecture:34` | 6 | Always spawns a walker | sub-agent runtimes | audit/vendored §22 | upstream-report | GV |
| F107 | `implement-spec:32`, `maintain-verification-skill:50` | drift | Notes kept outside `work/` | all | 03#33, audit/vendored §19 | upstream-report | GV |
| F108 | `teach:19`, `to-questionnaire:23` | drift | Writes to cwd | all | 03#34, audit/vendored §31 | upstream-report (low) | GV |
| F109 | `create-verification-skill:36`, `create-formal-verification-skill:44` | drift | No `.claude/commands` mirror | Claude Code | audit/vendored §11 | upstream-report | GV |
| F110 | `ci-cd:374` | drift | "below" should be "above" | all | audit/vendored §14 | upstream-report | GV |
| F111 | `improve-codebase-architecture:61`, `HTML-REPORT.md:42,108,123` | drift | `/codebase-design` doesn't exist | all | audit/vendored §15 | upstream-report | GV |
| F112 | `retro:27,48` | drift | Edits CLAUDE.md/AGENTS.md (symlinks) | all | audit/vendored §16 | upstream-report | GV |
| F113 | `domain-modeling/ADR-FORMAT.md:9-27`, `SKILL.md:73-81`, `improve-codebase-architecture:77` | drift | ADRs bypass decision-log | all | audit/vendored §17 | upstream-report | GV |
| F114 | `constraint-driven:148,316` (our patch) | drift | Single-repo assumption | all | audit/vendored §20 | drift-fix (ours) | GV |
| F115 | `diagnosing-bugs:29` | 9 | "Refuse to give up" | all | audit/vendored §21 | upstream-report | GV |
| F116 | `to-spec:47,55` | 9 | "LONG", "extremely extensive" | all | audit/vendored §23 | upstream-report | GV |
| F117 | `wayfinder:68` | 7/drift | "100K token session" | all | audit/vendored §25 | upstream-report | GV |
| F118 | `ci-cd:50,61,223,248`; `shipping:106,240,317` | drift | Gate and watch-window conflicts | all | audit/vendored §26 | upstream-report | GV |
| F119 | `observability:181` | drift | Uses `docs/runbooks/` | all | audit/vendored §27 | upstream-report | GV |
| F120 | `blast-radius:48` (our patch) | drift | Second-CLI path without the gate | all | audit/vendored §28 | drift-fix (ours) | GV |
| F121 | `setup-pre-commit:90` | 4 | "Stage all … commit" | all | audit/vendored §29 | upstream-report | GV |
| F122 | `constraint-driven:108,145` | drift | Real handle, expired dates | all | audit/vendored §31 | upstream-report (low) | GV |
| F123 | `security-and-hardening:51-80` | 4/9 | Security boundary rules | all | 03#35, audit/vendored §7 | keep | — |
| F124 | `doubt-driven:55` | drift? | Nested-subagent claim can't be checked | Claude Code | audit/vendored §9 | keep (recheck on sync) | — |

## Fix groups (become wave-3 nodes; no two groups edit the same file)

| Group | Files | Rows | Size | Depends on |
|---|---|---|---|---|
| G1 CONTEXT.md | `CONTEXT.md`, `context-budget.env` comment | F01–F04, F06–F16 | M | Q1, Q3, Q4. Byte cap 16000 (now 14954) |
| G2 wrappers | `.claude/commands/*.md` (10 files) | F20–F22 | S | Q5 |
| G3a lifecycle skills | `skills/{checkpoint,session-rollover,create-work-item}`, `work-directory-conventions.md` | F23–F30 | M | `writing-for-agents`; step-6 wording matches F48 |
| G3b other workspace skills | `skills/{rlm,onboard-repo,doc-review,why,research-wave,plans,design-for-testability,decision-log}`, `vendored-skills.md` | F32–F45 | M–L | Q1, Q6 |
| G4 scripts | hook-lib, launcher, session-loop, context-budget.sh, tests | F31, F48–F53 | M | Q7, Q8 (TADR-0003 amendment + 2 tests) |
| G5 context-budget doc | `docs/context-budget.md` | F59–F67 + doc sides of F01, F50, F87 | M | Q7; run `test-doc-consistency.sh` |
| G6 structure docs | 8 docs (see rows) | F68–F79 | M | after G1 if Q4 is taken |
| G7 ops knowledge | `operational-knowledge.md` | F82–F85 (+F87 :55) | S | G5's canonical figure |
| G8 plans/ceremony/zoom | `plans.md`, `stakes-to-ceremony.md`, `zoom-model.md`, backlog tip line | F86–F91 | S | G5 |
| G9 MCP config | `.mcp.json.example`, `mcp-setup.md`, `mcp-fragments/` | F92 | S | — |
| GV vendored | `workspace.patch` files and adapted headers | F94–F122 | L | F94 first; generic fixes filed upstream |

Backlog-card updates touch one HTML file, so they are applied one at a time at each reconcile, not inside the parallel nodes.

## Budget-ledger outcome

- **Verdict:** can't tell. WARN left work partly done in 1 of 44 cases, STOP in 4 of 11. The baseline ledger (774 rows) is lost: it was gitignored with no copy, and that loss is a finding too.
- **Probe:** log the signal, the unit's state and the forecast for about 20 rollovers, then compare with the successor's actual spend. If it shows an effect, test a WARN message that states the room left.
- **Recommendation:** make it its own work item (it spans many sessions and touches core hook text). It doesn't block this plan. Until it reports, F04 and F05 stay as they are.

## Dropped (not lost)

audit/vendored §8, §30, §31 ("tabs") and audit/docs F16, F24, F35 are style or history nits. audit/docs F17 and F36 (hostnames/IP) go to a backlog hygiene card. The audits' "kept" lists appear as dissenting sources. audit/harness F1 is folded into F05. Duplicates are merged into F23 and F107.
