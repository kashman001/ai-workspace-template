# Session 2 dispatch (2026-12-12)

Context was 126K at start of reading (claude-api skill load is large), so the full read
was fanned out to 5 read-only general-purpose sub-agents (findings = hints; verify on disk
with targeted grep before merging into audit/vendored.md):

1. Addy A1: ci-cd-and-automation, deprecation-and-migration, observability-and-instrumentation, performance-optimization, shipping-and-launch
2. Addy A2: security-and-hardening, constraint-driven-development, jev/typesafe-ai
3. pstack: benchmark-checklist, blast-radius, create-/maintain-verification-skill, create-/maintain-formal-verification-skill, sharpen, technical-writing, unslop, why
4. Matt M1: codebase-design, diagnosing-bugs, domain-modeling, git-guardrails-claude-code, grill-me, grill-with-docs, handoff, improve-codebase-architecture, pr, prototype, retro
5. Matt M2: setup-matt-pocock-skills, setup-pre-commit, teach, to-questionnaire, to-spec, to-tickets, triage, wait-what, wayfinder, wizard, writing-for-agents

If this session dies before merge: re-dispatch only the batches whose results are not recorded below.

## Results received

### A1 (verified on disk)
- HIGH add to F3: ci-cd-and-automation:196 `debugging-and-error-recovery` → `diagnosing-bugs`.
- HIGH (trivial): ci-cd:374 "see CI Optimization below" — section is at :319 (above). rewrite "below"→"above".
- FLAG: ci-cd:61 "No gate can be skipped" vs :50 "E2E (optional)" — conflict on a prohibition → flag.
- FLAG: ci-cd:248 "15-minute window" vs shipping-and-launch:240/317 "first hour" — conflicting monitor windows.
- FLAG low: ci-cd:223 canary 1/10/100 vs shipping:106 5/25/50/100 (examples).
- FLAG low: shipping:62 + references/accessibility-checklist.md:9 pin WCAG 2.1 (2.2 current; not repo-contradicted).
- FLAG: observability:181 "Store in docs/runbooks/" collides with workspace's own docs/runbooks/ (setup runbooks).
- Dropped: perf:58 Chrome DevTools MCP (installed tool, absence not a contradiction); action @v4 pins in code examples.
- Clean: deprecation (besides known :195), performance refs, no G1 patterns in batch.

### A2 (verified on disk)
- HIGH add to F3: security-and-hardening:159 `debugging-and-error-recovery` → `diagnosing-bugs` (pristine skill → new patch).
- HIGH add to F3: constraint-driven:35 "`/build auto`" — no such command; catalog (vendored-skills.md:146) maps it to `implement-spec`. (Phase table :205-210 already documented as phases — leave.)
- MEDIUM rewrite: constraint-driven:148 + :316 (our own workspace.patch text) "add one line to `CONTEXT.md`" — CONSTRAINTS.md lives at the target repo root (:103); a repo under repos/ reads its own AGENTS.md/CLAUDE.md, not workspace CONTEXT.md.
- FLAG low: security:47 "A04: Insecure Design", :145 "A06" use OWASP 2021 numbering (hardening-patterns.md:9 says so); not repo-contradicted.
- FLAG low: constraint-driven:108/:145 example carries real handle `@addy` + dates; copied into a PR it would notify a real user.
- Dropped: duplicated stryker sentence (keep-list 8); typesafe-ai:161 "As of Jev 1.14" (vendor's own versioned note). typesafe-ai otherwise clean (no API fossils); its permission gate has reasons (keep).

### pstack (verified on disk)
- HIGH rewrite: create-verification-skill:36 and create-formal-verification-skill:44 "without frontmatter the skill never registers" — here registration also needs `.claude/commands/<name>.md` mirror (docs/workspace-structure.md:428 "or agents won't find it"; no .claude/skills/). Add the wiring step (via their existing patches).
- MEDIUM rewrite: maintain-verification-skill:50 run notes "in a scratch location" vs CONTEXT.md persist-in-work/ rule → "in the active work/<item>/ dir if one exists, else scratch; never commit them into the verify skill".
- FLAG: blast-radius:48 (our patch) points at doubt-driven second-CLI path unconditionally; doubt-driven:172 gates external CLI on explicit user authorization. Suggest "with the user's go-ahead".
- FLAG low: technical-writing:107 "Indent code snippets with tabs" upstream house rule.
- Dropped: benchmark nproc/pidstat (installed tools, not repo facts); blast-radius Solid/React example; why/epistemics "synthesizer" (skills/why is "Adapted from", body local); maintain-verification subagent fan-out (has fallback, skill design).
- Clean: sharpen, unslop, maintain-formal-verification-skill. skills/why is not vendored (only references/epistemics.md).

### M1 + M2 (verified on disk) — all merged into audit/vendored.md as findings 10+
See audit/vendored.md "Second pass" findings. Dropped: retro CODING_STANDARDS.md (skill creates it), pr S-tier wording, pr show-me leftover, improve:67 caps, HTML-REPORT CDN pins, teach "never trust parametric", writing-for-agents "relentless", gh/husky version pins, to-tickets:44/:80 caps, to-spec :21 vs :31.
