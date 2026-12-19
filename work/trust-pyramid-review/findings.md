# Findings — Trust Pyramid Review (gaps A–F)

Audit of the candidate gaps in `source-notes.md`, done in session 2
(2026-12-18). Talk claims are the speaker's, not measured facts. The user accepted all six proposed verdicts on 2026-12-18; each gap's
`Disposition:` line names where the work now lives.

## Summary

| Gap | Idea | Real? | Proposed verdict | Cost |
|---|---|---|---|---|
| A | 2 | Yes, but smaller than it looks: 26 unenforced, ~5 mechanical | **adopt** (one backlog card, 4 checks + 2 labels) | S |
| B | 1, 5 | Partly: `CONTEXT.md` is at 95% of its byte budget, few rules are checkable | **adapt** (1 hook, 1 commit-msg warn, 3 trims) | S |
| C | 2 | Partly: about half of the failure messages name the fix | **adopt** (reword ~6 messages) | XS |
| D | 6 | Yes: no PR template | **adopt** (draft below) | XS |
| E | 3, 4, 5 | Yes, out of scope for template docs | **adapt** → input note for `work/quality-gates/` | — |
| F | 7 | Yes: no checks gate before a chain | **adapt** (`run-checks --fast` start gate, overridable) | S |

Already covered by the template (don't re-recommend): `source-notes.md` →
"Already in the template" (verification skills with feature map, formal
verification, `retro`, `checkpoint` → "Promote a repeat to a check",
`Enforced by:`, `unslop`, `why`).

## A — Gotchas that are still prose

**Today.** `docs/operational-knowledge.md` has 29 `## ` entries; 3 carry
`**Enforced by:**` (context-budget wrong session, transcript re-keyed, ledger
headings). The launcher's "29 without" was wrong: it is **26 without**.

**Classification of the 26.**

- **Machine- or harness-local facts (13): judgement, can't be a repo check.**
  /context under-reports; worktree `cd` moves harness cwd; worktree guard
  refuses compound commands; Pages flaky; Gemini auth; Diff review (already
  encoded in `scripts/diff-review.sh`); Codex models; Copilot models; opencode
  rewrites config; chrome `file://`; macOS ssh agent; zsh `path` (affects the
  agent's zsh, not the bash scripts); Runtimes table.
- **Agent workflow judgement (6):** bound poll loops; worktree tracked files
  lag; session scripts drive the main checkout; `git -c credential.helper`
  appends (no script uses the recipe, only `setup-github-repo-access.sh`
  writes a helper); `die` is `exit` (only partly lintable); `TF_SESSION_LOOP`
  inherited by sub-agents.
- **Already enforced outside the doc, just unlabeled (4):** `origin/main`
  protected (GitHub ruleset); local-only work items (`scripts/link-local-work.sh`
  + `scripts/tests/test-link-local-work.sh`); `test-turn-end-exit.sh` pty
  (the suite probes and skips); VS Code wrong-case path (`scripts/remote-ide.sh`
  uses `env pwd -P`, tested by `test-remote-ide.sh`).
- **Mechanical, no check yet (3 entries → 3 checks):**
  1. **macOS-only shell idioms** (BSD idioms entry): a grep lint over
     `scripts/**/*.sh` for `sed -i ''`, `stat -f %` (with the space), and
     shell `[…]` brackets holding `—`/`├`. Today: 0 hits outside comments, so
     it only guards against recurrence. Cheapest: one `check-*.sh` with a
     fixture suite.
  2. **Sandbox suites must unset `WORKSPACE_ROOT` / `TF_SESSION_*`**
     (`plan.sh verify` entry). Evidence: 13 suites invoke hooks, 2 unset
     `WORKSPACE_ROOT`. Run with `WORKSPACE_ROOT=<scratch dir>` inherited:
     `test-vendor-budget-hooks.sh` 0 → **1**, `test-link-local-work.sh` 0 → **1**
     (`test-precompact-hook.sh`, `test-copilot-allow-hook.sh` stay 0), and
     hook stamps were written into the inherited root. So two suites carry
     the exact latent bug the gotcha describes: they'd go red under
     `plan.sh verify` and write into the real checkout. Cheapest: fix the two
     suites; then a lint that any `scripts/tests/*` that references
     `scripts/hooks` also unsets `WORKSPACE_ROOT`.
  3. **Derived counts after a merge** (clean auto-merge entry): a check that
     the backlog's "Resolved" scorecard number
     (`docs/template-workspace-backlog.html`, `<div class="num">193</div>`)
     equals the archived-card count. That is the concrete instance the
     entry records. Not counted against the archive yet: whether 193 matches
     today is for the card to find out.

**Cost.** One backlog card: fix 2 suites, add 2 lints + 1 count check, add
`Enforced by:` lines to the 4 unlabeled entries (plus the new checks). Small.

**Verdict: adopt.** The talk's lesson holds, but the honest finding is that
most prose gotchas here are environment facts, not code mistakes, so the
"turn it into a check" yield is ~5 of 26.

Disposition: **adopt → backlog M58** (user, 2026-12-18)

## B — Always-loaded guidance: rules vs checks vs stale

**Today.** `CONTEXT.md` is 276 lines / 15,202 bytes against
`CONTEXT_MAX_BYTES=16000` in `scripts/check-drift.sh` (95% used). 26 lines
carry an imperative keyword (never/must/always/before/don't).

**Classification (counts are rules, not lines).**

- **Already backed by a check or hook (6):** edit `CONTEXT.md`, not a symlink
  (the write tools refuse); no dates/status in `CONTEXT.md`
  (`check-workspace-structure.sh` warns); size budget (`check-drift.sh`);
  credentials never in tracked files (`scripts/git-hooks/pre-commit` gitleaks);
  register at session start (hooks, launcher refuses `not_owner`); WARN/STOP
  at boundaries (hooks speak).
- **Could be a check, isn't (3):**
  1. **"An agent never reads a secret value (no `secret.sh get`, no
     `security … -w`)":** no hook blocks it (`grep` of `scripts/hooks`,
     `.claude`, `.github/hooks`: 0 hits). A PreToolUse/shell-guard pattern is
     cheap and is the highest-stakes rule in the file. **Top candidate.**
  2. **Tier-1 `Decision:` trailer:** `scripts/git-hooks/` has only
     `pre-commit`; a `commit-msg` warn (not block, since "non-trivial" is
     judgement) would make it visible.
  3. **"Edit the backlog with targeted reads, never load it whole":** could
     be a Read hook, but low value. Skip.
- **Genuine judgement (~15):** coding principles 1–4, context discipline 1–6,
  open a skill's `SKILL.md` first, read `GLOSSARY.md` before naming, read
  operational knowledge before debugging, CLI-first, report the `sync:` line.
  These are where prose belongs, per the talk's own pyramid.
- **Stale / redundant / violates its own rule (3):**
  1. "Covered Repos … **None are documented yet.**" is status text in
     `CONTEXT.md`, which the file itself forbids ("free of dates, status, and
     counters"). It also goes stale on the first `/onboard-repo`.
  2. The `## graphify` section (5 lines) and the Recommended Tooling paragraph
     describe an **optional** tool in every session; one pointer line to
     `docs/recommended-tooling.md` §5 would do.
  3. `## Template Backlog` is template-only by design (it says to delete it on
     adoption), so it is fine here, but it costs downstream nothing only if the
     instantiation flow removes it. Not verified in this audit.

**Cost.** Small: one hook (secret-read guard), one warn-only commit-msg hook,
two trims of `CONTEXT.md`.

**Verdict: adapt.** The talk says "rules last". The template's always-loaded
rules are already mostly judgement; the one checkable high-stakes rule (no
secret reads) should be a guard.

Disposition: **adapt → backlog M59** (user, 2026-12-18)

## C — Do check failure messages name the fix?

**Method.** Read every `bad`/`drift`/`warn` message in `scripts/check-*.sh`
and `check-ledger.py`, then triggered failures in a throwaway `git clone`
under the scratchpad (chmod -x a script, delete the `AGENTS.md` symlink,
back-date a gotcha, shrink the skill-description budget).

**Observed output (clone):**

```
✗ broken/missing symlink AGENTS.md
✗ not executable scripts/board.sh (chmod +x)
DRIFT gotcha past review age: 2025-01-01 ## `origin/main` is protected — …
OVER BUDGET: 7078 bytes > 100; largest: security-and-hardening
```

**Name the fix already (good):** `check-service-access.sh` (`fix: gh auth
login`), `check-dependencies.sh` (runbook), `check-secrets.sh` (install
line), `check-repo-context.sh` (`/onboard-repo <name> --refresh`), most of
`check-drift.sh` (CONTEXT budget, restated skill, budget figures, slash
names), much of `check-workspace-structure.sh` (`chmod +x`, `run
scripts/setup.sh`, `git rm --cached`), `check-bookkeeping.sh` ("retire it
instead"), `check-ledger.py` ordering ("newest block goes on top").

**Say what broke but not the fix (~6):**

| Script | Message | Fix it should name |
|---|---|---|
| `check-drift.sh` | `gotcha past review age: …` | re-confirm (bump `Last confirmed`), update, or retire, per the doc header |
| `check-drift.sh` | `docs/<n> not linked from docs/README.md` | add a row to `docs/README.md` |
| `check-skill-descriptions.sh` | `OVER BUDGET: … largest: X` | shorten X's `description:` or raise `SKILL_DESC_MAX_BYTES` with a reason |
| `check-workspace-structure.sh` | `broken/missing symlink AGENTS.md` | `ln -s CONTEXT.md AGENTS.md` / `scripts/setup.sh` |
| `check-workspace-structure.sh` | `lacks an eol=lf rule in .gitattributes` | the line to add |
| `check-ledger.py` | `not a well-formed session block heading` | the expected shape (`# Session Handoff — N (YYYY-MM-DD): …`) |

Side note (not filed): appending a dead `[x](docs/nope.md)` link to
`docs/README.md` raised no DRIFT; the dead-path scan may cover backtick paths
only. Worth one look when the card is worked.

**Cost.** XS: reword ~6 strings; the existing suites keep matching if they
match on the prefix.

**Verdict: adopt** (fold into gap A's card or its own XS card).

Disposition: **adopt → backlog L152** (user, 2026-12-18)

## D — A PR template that asks for evidence

**Today.** `.github/` holds `copilot-instructions.md`, `hooks/`,
`workflows/checks.yml`; no `pull_request_template.md`. Prior art:
`docs/work-directory-conventions.md` → "Verification evidence"
(`verification.md`: a plan written before, evidence with date, command and
observed result after; gaps visible as "planned 6, ran 4").

**Draft (not committed):**

```markdown
## What and why
<!-- one paragraph; link the work item / backlog ID -->

## Verification evidence
<!-- What proves this works. One line each: command or action → what you
     observed. A skip is a skip, not a pass. Link verification.md if the
     work item has one. -->
- `scripts/run-checks.sh` → <passed/failed/skipped line>
- <command / screenshot / recording> → <observed result>

## Not verified
<!-- what you didn't check and why (needs a machine, a credential, a user) -->

## Decision
<!-- the Decision: line from the commit trailer, if any -->
```

**Cost.** XS: one file plus a pointer in `docs/workspace-structure.md`.
Downstream product repos inherit the pattern.

**Verdict: adopt.** It is the talk's "review the verification artifacts" at
the cheapest point, and it reuses wording the template already has.

Disposition: **adopt → backlog L153** (user, 2026-12-18)

## E — Product-repo guidance (garden, boundaries, banned APIs, comments)

**Today.** The template has no app code, so ideas 3–5 apply only to product
repos. `work/quality-gates/README.md` owns gate guidance (G2/G3) and already
takes routed scope under "Incoming scope" (precedent: L38).

**Output.** Input note: `quality-gates-input.md` (this directory). Not template
docs, per the launcher.

**Verdict: adapt**, routed: on approval, add one bullet under
`work/quality-gates/README.md` → "Incoming scope" pointing at the note.

Disposition: **adapt → bullet under `work/quality-gates/README.md` → "Incoming scope"** (user, 2026-12-18)

## F — Does an unattended chain start while checks are red?

**Today.** `scripts/session-loop.sh` start gates (lines 145–219, 382–399)
check: jq present, record readable, schema, live supervisor,
`ROLLOVER_RELAUNCH=off`, chain closed, plan resolvable, bootstrap staging.
Neither `session-loop.sh` nor `launch-next-session.sh` calls
`scripts/run-checks.sh` (grep: no hits). So yes, a chain starts on a red tree.

**Considerations.** A full run is minutes long and some suites skip when
detached (`test-turn-end-exit.sh`), so a hard gate on the full suite would
false-refuse. `--fast` is the pre-commit tier. A red tree is sometimes the
*point* of the chain (the plan exists to fix it).

**Proposal.** A start gate that runs `run-checks.sh --fast` and, on failure,
**refuses** with a new code (`checks_red`, remedy: fix or
`--checks-override`), consistent with how `relaunch_off` is overridden. A
warn-only variant is the cheaper alternative if refusals prove noisy.

**Cost.** S: one gate, one override flag, one `test-session-loop.sh` case.

**Verdict: adapt.** The speaker's claim ("don't automate a loop that produces
garbage") maps directly onto the supervisor.

Disposition: **adapt → backlog L154** (user, 2026-12-18)
