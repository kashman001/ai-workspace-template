# Upstream report drafts — harness-unhobbling (node 22-gv-upstream-drafts)

Filed 2026-12-13: the eight "File? yes" entries (URLs on each entry's **Filed:** line). The rest are unfiled. Node `25-file-upstream` covered the filing. Each entry is short enough to paste into an issue.

**Pins** (provenance comments in `skills/*/SKILL.md`) and the HEAD each row was checked against, read-only, on 2026-12-13:

| Upstream | Pinned commit | HEAD checked |
|---|---|---|
| mattpocock/skills | `70c7fbb` | `8497ce4` (2026-12-12, 37 commits later) |
| addyosmani/agent-skills | `353ae84` | `57d90c8` (2026-12-02, 151 commits later) |
| cursor/plugins, `pstack/` | `c742dd6` | `aa9d1df` (last commit touching `pstack/`; repo HEAD `67f6abc`) |

**Result:** 26 rows, none fixed upstream. Every quoted line is still present at HEAD. Where the line number moved, the entry gives both.

**How to read the fields:**
- *Lines* are in the upstream file at our pin. They are not our local line numbers, which are shifted by the provenance comment and by any patch.
- *Local patch* says whether a `workspace.patch` already covers the row. "origin/main" means it landed in PR #92 after this branch was cut.
- *File?* gives advice for the person filing. **yes**: a defect in upstream's own terms. **optional**: a judgment call upstream may decline. **no**: specific to this workspace; fix it with a local patch instead. The *no* rows are kept so that every upstream-report row has an entry.

---

## mattpocock/skills

### F94 (HIGH) — setup-matt-pocock-skills: offers to rename the master context file, and writes through symlinks
- **File:** `skills/engineering/setup-matt-pocock-skills/SKILL.md:25`, `:76-82`
- **Problem:** `:25` treats any root `CONTEXT.md` as a "legacy" glossary and offers to `git mv` it to `GLOSSARY.md`. In repos where `CONTEXT.md` is the agent context file, this offers to move the master file. `:78` says "If `CLAUDE.md` exists, edit it". When `CLAUDE.md`/`AGENTS.md` is a symlink, write tools refuse to write through it, or the agent replaces the link.
- **Fix:** before offering the rename, confirm that `CONTEXT.md` is a glossary (domain terms), and skip it if `CLAUDE.md`/`AGENTS.md` link to it. In step 4, if the chosen file is a symlink, edit its target.
- **Local patch:** yes, `skills/setup-matt-pocock-skills/workspace.patch` (origin/main, `Upstream: none filed`). Update that line once this is filed.
- **File?** yes
- **Filed:** https://github.com/mattpocock/skills/issues/1593 (2026-12-13, on the user's instruction; re-checked at mattpocock `7dd7987` / addy `57d90c8`)

### F95 — code-review, implement-spec (+ to-spec, to-tickets, triage): "tell the user to run `/setup-matt-pocock-skills`"
- **File:** `code-review/SKILL.md:13`, `implement-spec/SKILL.md:9`, `to-spec/SKILL.md:9`, `to-tickets/SKILL.md:11,60`, `triage/SKILL.md:43`
- **Problem:** the skills send the user to setup whenever the tracker config "wasn't provided". A repo that already ships `docs/agents/issue-tracker.md` gets told to re-run setup.
- **Fix:** "If no tracker config was provided, look for `docs/agents/issue-tracker.md`; only if it is missing, suggest `/setup-matt-pocock-skills`."
- **Local patch:** no. The adapted to-spec, to-tickets and triage headers already say the tracker file satisfies this; code-review and implement-spec have nothing.
- **File?** optional (small, generic improvement)

### F96 — code-review: the spec search misses specs kept elsewhere
- **File:** `code-review/SKILL.md:31`
- **Problem:** "A spec file under `docs/`, `specs/`, or `.scratch/`" is a fixed list. Repos that keep specs elsewhere (here `work/<effort>/spec.md`) get no Spec axis.
- **Fix:** take the spec location from the tracker or domain config if one exists; otherwise use the current list.
- **Local patch:** no. `code-review/workspace.patch` doesn't touch `:31`.
- **File?** optional. Generic form: "read the spec location from config".

### F97 — ask-matt: hard-coded ~150k "smart zone" and `.scratch` path
- **File:** `ask-matt/SKILL.md:40` (~150k tokens "on state-of-the-art models"), `:26` (`.scratch/<feature>/issues/`), `:77` (`/compact` as the default)
- **Problem:** `:40` pins a model-capability number that dates with each release. `:26` hard-codes the local-tracker path that the tracker config already owns.
- **Fix:** `:40` → "the window within which the model still reasons sharply (it varies by model; measure it if you can)". `:26` → "under the local tracker's issues directory (see `docs/agents/issue-tracker.md`)".
- **Local patch:** no
- **File?** `:40` optional; `:26` optional; `:77` no (only this workspace forbids `/compact`)

### F99 — to-tickets: the body writes local tickets to `.scratch/`
- **File:** `to-tickets/SKILL.md:62`
- **Problem:** upstream is self-consistent. The conflict is between our adapted header ("work/<effort>/issues/ … NOT upstream's .scratch/") and the pristine body.
- **Fix:** upstream, the same config-driven path as F97 `:26`. Locally, a `to-tickets/workspace.patch` rewriting `:62`.
- **Local patch:** no
- **File?** no (use a local patch). Mention it only as part of the F97 `:26` request.

### F103 — code-review: "Under 400 words" caps on both sub-agent briefs
- **File:** `code-review/SKILL.md:66`, `:72`
- **Problem:** the Standards brief asks for *every* violation, and a 400-word ceiling silently truncates a large diff's review.
- **Fix:** replace the cap with a format rule: "One entry per finding: location, rule or spec line, quoted hunk. No preamble or summary."
- **Local patch:** no. `code-review/workspace.patch` rewrites `:72` but keeps "Under 400 words". Its `Upstream: mattpocock/skills#1242` (blocker/suggestion grouping) was closed `not_planned` and doesn't cover the cap; the sync will print the "upstream may have landed this" hint for that patch, and the hint is wrong.
- **File?** yes
- **Filed:** https://github.com/mattpocock/skills/issues/1594 (2026-12-13, on the user's instruction; re-checked at mattpocock `7dd7987` / addy `57d90c8`)

### F104 — implement-spec: fixed implementer and merger sub-agent roles
- **File:** `implement-spec/SKILL.md:25-42` (`:29` implementer per ticket, `:34` merger per merge)
- **Problem:** a fresh merger sub-agent for every merge re-reads the same context, and the roster is fixed whatever the ticket size.
- **Fix:** "Use implementer sub-agents where tickets can run in parallel; merge directly unless the merge needs its own context."
- **Local patch:** no
- **File?** optional

### F105 — research, grilling, wayfinder: a fresh agent for every lookup
- **File:** `research/SKILL.md:6`, `productivity/grilling/SKILL.md:28`, `wayfinder/SKILL.md:115`
- **Problem:** even a one-fact check that one command would settle goes to a new background agent.
- **Fix:** "Delegate to a fresh-context agent when the lookup is wide or slow; answer a single-fact check directly."
- **Local patch:** no
- **File?** optional

### F106 — improve-codebase-architecture: always spawns a walker
- **File:** `improve-codebase-architecture/SKILL.md:27`
- **Problem:** "Then spawn a sub-agent with a fresh context window to walk the codebase" fires even when the user has named a small scope.
- **Fix:** "For a wide scan, delegate the walk to a fresh-context sub-agent; for a narrow scope, walk it directly."
- **Local patch:** no
- **File?** optional (file it together with F105)

### F107 — implement-spec: exploration notes saved outside the repo
- **File:** `implement-spec/SKILL.md:25` (the exploration sub-agent saves notes outside the repo)
- **Problem:** notes outside the repo can't be seen from a worktree and don't survive a session handoff. (The pstack half of this row is under pstack.)
- **Fix:** "Save notes where the project keeps working state (e.g. a gitignored dir in the repo), outside the source tree."
- **Local patch:** no
- **File?** no (our `work/` convention); optional in the generic worktree-visibility form

### F108 — teach, to-questionnaire: write into the current directory (low)
- **File:** `productivity/teach/SKILL.md:12`, `productivity/to-questionnaire/SKILL.md:16`
- **Problem:** at a repo root, `teach` writes `GLOSSARY.md`/`MISSION.md`/`NOTES.md`, which can collide with the project's own `GLOSSARY.md`.
- **Fix:** if the cwd is a git repo root that already has a `GLOSSARY.md`, ask for, or default to, a subdirectory.
- **Local patch:** no
- **File?** optional (low)

### F111 — improve-codebase-architecture: `/codebase-design` written as a slash command
- **File:** `improve-codebase-architecture/SKILL.md:54`; `HTML-REPORT.md:42, 108, 123`
- **Problem:** the same file says "Call the Skill tool with codebase-design" (`:13`, `:71`), but `:54` and `HTML-REPORT.md` write `/codebase-design`. It is a model-invoked skill, and runtimes without skill slash commands have no such command.
- **Fix:** "the codebase-design skill's vocabulary", to match `:13`.
- **Local patch:** no
- **File?** yes (internal inconsistency)
- **Filed:** https://github.com/mattpocock/skills/issues/1595 (2026-12-13, on the user's instruction; re-checked at mattpocock `7dd7987` / addy `57d90c8`)

### F112 — retro: suggests editing `CLAUDE.md`/`AGENTS.md`, which may be symlinks
- **File:** `retro/SKILL.md:20`, `:41`
- **Problem:** when `CLAUDE.md`/`AGENTS.md` is a symlink to a shared context file, edits through the link path fail or break the link.
- **Fix:** "If the file is a symlink, edit its target." (The same rule as F94.)
- **Local patch:** no
- **File?** optional. Bundle it with F94.

### F113 — domain-modeling, improve-codebase-architecture: ADRs written directly
- **File:** `domain-modeling/ADR-FORMAT.md:3-27` (`:30` at HEAD), `domain-modeling/SKILL.md:66-74`, `improve-codebase-architecture/SKILL.md:70`
- **Problem:** the skills write a one-paragraph ADR straight into `docs/adr/` in their own format. That bypasses a repo's existing ADR template or decision process.
- **Fix:** "If the repo already has an ADR template or decision process (e.g. `docs/adr/0000-template.md`), use it."
- **Local patch:** no
- **File?** optional in that generic form; our decision-log tiers are workspace-specific

### F115 — diagnosing-bugs: "Refuse to give up" contradicts the stop rule
- **File:** `diagnosing-bugs/SKILL.md:22` vs `:55`
- **Problem:** `:22` "**Be aggressive. Be creative. Refuse to give up.**" conflicts with `:55` "Stop and say so explicitly" when no feedback loop can be built.
- **Fix:** drop the bolded sentence and keep "Spend disproportionate effort here."
- **Local patch:** no
- **File?** yes
- **Filed:** https://github.com/mattpocock/skills/issues/1596 (2026-12-13, on the user's instruction; re-checked at mattpocock `7dd7987` / addy `57d90c8`)

### F116 — to-spec: "LONG" and "extremely extensive" boosters
- **File:** `to-spec/SKILL.md:33`, `:41`
- **Problem:** the emphasis pushes toward padding rather than coverage.
- **Fix:** "A numbered list of user stories covering every actor and behaviour of the feature."
- **Local patch:** no (to-spec is adapted, but only in its header)
- **File?** optional

### F117 — wayfinder: tickets sized to "one 100K token agent session"
- **File:** `wayfinder/SKILL.md:57`
- **Problem:** a pinned token figure that dates with each model and conflicts with repos that set their own budget.
- **Fix:** "sized to one agent session".
- **Local patch:** no
- **File?** optional

### F121 — setup-pre-commit: "Stage all … and commit" without asking
- **File:** `misc/setup-pre-commit/SKILL.md:83`
- **Problem:** the skill is model-invocable. "Stage all changed/created files and commit" sweeps in unrelated work and commits on whatever branch is checked out.
- **Fix:** "Stage the files this skill created or changed; commit only if the user asked."
- **Local patch:** no
- **File?** yes
- **Filed:** https://github.com/mattpocock/skills/issues/1597 (2026-12-13, on the user's instruction; re-checked at mattpocock `7dd7987` / addy `57d90c8`)

---

## addyosmani/agent-skills

### F100 — doubt-driven-development: the triggers fire on nearly every commit
- **File:** `skills/doubt-driven-development/SKILL.md:3`, `:16-27`
- **Problem:** "non-trivial" includes "introduces or modifies branching logic" and "About to commit non-trivial code". That asks for an adversarial review before almost every commit.
- **Fix:** scope it to high-stakes decisions (auth, data loss, irreversible migrations, public API), and leave routine branching logic to tests and review.
- **Local patch:** partial. `doubt-driven-development/workspace.patch` narrows the description (`:3`) only; the body triggers are untouched.
- **File?** optional

### F101 — doubt-driven-development: a mandatory cross-model offer every cycle
- **File:** `skills/doubt-driven-development/SKILL.md:118`, `:126` (restated at `:220`, `:243`)
- **Problem:** "always offer. Never silently skip" / "mandatory in every interactive doubt cycle" interrupts the user up to three times per decision.
- **Fix:** offer once per doubt session, and again only when a cycle surfaces a substantive finding. Keep the "no external CLI without explicit authorization" rule as it is.
- **Local patch:** no
- **File?** optional

### F102 — cross-references to skills outside a partial install (low)
- **File:** `constraint-driven-development/SKILL.md:10, 33, 59, 314-317`; `doubt-driven-development/SKILL.md:12, 202, 218, 227-230`; `observability-and-instrumentation/SKILL.md:21`; `deprecation-and-migration/SKILL.md:188`; `ci-cd-and-automation/SKILL.md:189`; `security-and-hardening/SKILL.md:152`
- **Problem:** every named skill (`interview-me`, `code-review-and-quality`, `test-driven-development`, `debugging-and-error-recovery`, `source-driven-development`, `incremental-implementation`) exists upstream, so nothing is broken there. They break only when a subset of the pack is installed.
- **Fix:** optional upstream wording, "the `X` skill, if installed". Locally, map the names to our equivalents in patches.
- **Local patch:** no
- **File?** no (a vendoring artifact; fix it locally)

### F110 — ci-cd-and-automation: "see CI Optimization below" points up
- **File:** `skills/ci-cd-and-automation/SKILL.md:367` (`:369` at HEAD); the section starts at `:312` (`:314` at HEAD)
- **Problem:** the reference says "below", but the section is above.
- **Fix:** "below" → "above".
- **Local patch:** no
- **File?** yes (trivial)
- **Filed:** https://github.com/addyosmani/agent-skills/issues/857 (2026-12-13, on the user's instruction; re-checked at mattpocock `7dd7987` / addy `57d90c8`)

### F118 — ci-cd-and-automation, shipping-and-launch: gates and watch windows conflict
- **File:** `ci-cd-and-automation/SKILL.md:43` (E2E "optional") vs `:54` ("**No gate can be skipped.**"); `ci-cd:241` (15-minute window) vs `shipping-and-launch/SKILL.md:233, 310` (`:235, 312` at HEAD; "the first hour"); canary ladders `ci-cd:216` (1/10/100%) vs `shipping:99, 127-133` (5/25/50/100%)
- **Problem:** the two skills contradict each other on whether every gate is mandatory and on how long to watch a deploy.
- **Fix:** mark E2E as configurable rather than a gate, or exempt it from "no gate can be skipped". Pick one post-deploy watch window, or have one skill defer to the other. Label the canary ladders as examples.
- **Local patch:** no
- **File?** yes
- **Filed:** https://github.com/addyosmani/agent-skills/issues/858 (2026-12-13, on the user's instruction; re-checked at mattpocock `7dd7987` / addy `57d90c8`)

### F119 — observability-and-instrumentation: runbooks in `docs/runbooks/`
- **File:** `skills/observability-and-instrumentation/SKILL.md:174`
- **Problem:** "Store in `docs/runbooks/` named after the alert" assumes that directory is free for product alert runbooks. In a workspace or monorepo it may hold other runbooks.
- **Fix:** "Store in the product repo's runbook directory (e.g. `docs/runbooks/`), named after the alert."
- **Local patch:** no
- **File?** no (a reasonable upstream default; the collision is ours)

### F122 — constraint-driven-development: real handle and expired dates in the template (low)
- **File:** `skills/constraint-driven-development/SKILL.md:100` ("Last reviewed: 2026-08-08 by @addy"), `:137` (waiver row with `@addy`, `2026-11-01`)
- **Problem:** if a user copies the template into a PR, the real handle notifies a real person. The dates have already expired.
- **Fix:** use `<owner>` and `<YYYY-MM-DD>` placeholders.
- **Local patch:** no. `constraint-driven-development/workspace.patch` has `:137` only as context.
- **File?** yes (low)
- **Filed:** https://github.com/addyosmani/agent-skills/issues/859 (2026-12-13, on the user's instruction; re-checked at mattpocock `7dd7987` / addy `57d90c8`)

---

## cursor/plugins (pstack)

### F107 (pstack half) — maintain-verification-skill: run notes "in a scratch location"
- **File:** `pstack/skills/maintain-verification-skill/SKILL.md:39`
- **Problem:** the scratch location is unspecified. Notes are lost at a session handoff and can't be seen from a worktree.
- **Fix:** "…in the project's working-state directory if it has one, else a scratch location; never in the verify skill's directory."
- **Local patch:** no. `maintain-verification-skill/workspace.patch` doesn't touch `:39`.
- **File?** no (our `work/` convention); optional in generic form

### F109 — create-verification-skill, create-formal-verification-skill: registration assumes `.cursor/skills`
- **File:** `pstack/skills/create-verification-skill/SKILL.md:25`, `pstack/skills/create-formal-verification-skill/SKILL.md:33`
- **Problem:** "without frontmatter the skill never registers" covers Cursor/Claude skill discovery only. Runtimes that need a command mirror (here, `.claude/commands/<name>.md`) never see the generated skill.
- **Fix:** add "…and wire it however this repo registers skills (e.g. a command file), if it does so."
- **Local patch:** partial. Both patches move the output to `skills/<name>/`, but neither adds the command mirror.
- **File?** no (the mirror is our convention)

---

## Rows dropped as fixed upstream

None. All 26 rows were re-checked at the HEAD commits above, and the quoted text is unchanged.
