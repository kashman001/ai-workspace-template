<!--
File: docs/work-directory-conventions.md
Purpose: The standard files in a `work/<project>/` directory and the write discipline that keeps them useful across sessions.
-->

# Work Directory Conventions

Every project under `work/<project-name>/` is developer-scoped and made of plain
Markdown / JSON / scripts, so any agent runtime (Claude Code, Codex, Gemini,
OpenCode, …) or a human can pick it up. This doc defines the **standard files**
each work directory should have and the **write discipline** that keeps them
useful over long, multi-session, compaction-prone work.

To scaffold a new work directory that follows these conventions, use
`skills/create-work-item/SKILL.md`.

## The two-file backbone: launcher + ledger

The single most important convention is the split between the **launcher** and
the **ledger**. They answer different questions and have opposite write
disciplines. Conflating them is the main cause of context-token accretion across
sessions. The `session-rollover` skill already emits these two files; this doc
formalizes their roles.

| | **Launcher** (`next-session.md`) | **Ledger** (`handoff.md`) |
|---|---|---|
| **Question it answers** | "What do I do next, and the minimum I must know to start?" | "What happened, in what order, and why?" |
| **Direction** | Forward (imperative) | Backward (provenance) |
| **Write pattern** | **Replace** — rewritten each rollover to describe only the current front | **Append** — one dated block per session, newest on **top** |
| **Growth** | Bounded (~1 screen); should not accumulate history | Bounded by archival, not by size (see below) |
| **Read pattern** | Read in **full** | Read the **top block only**; older blocks are archive |
| **Never contains** | Session history / past-tense narrative | Forward "what to do next" plans |

**The rule that keeps them separate:** past-tense → ledger; future-tense →
launcher; a still-binding constraint → a one-line summary + pointer in the
launcher, with the full record in the ledger. Because the bootstrap ritual reads
**both** files, the launcher never needs to inline history to be self-sufficient
— it points into the ledger and the state files instead.

**One owner per work item.** The launcher/ledger REPLACE/APPEND semantics
assume a single writer. That writer is the session the item's record
(`work/<proj>/session-state.json`) names as its `session`, bound at
`scripts/context-budget.sh register --project <proj>` and alive while its
process is. Any other session registering while the owner is alive is
measured but must not write the launcher/ledger or roll the item over (the
launcher refuses `owner_live`); a human hands the item over with
`register --project <proj> --takeover`. At rollover the launcher records the
predecessor and the successor binds to the open launch. Full model:
`docs/context-budget.md` → "Who owns a work item".

### Launcher (`next-session.md`)

The catch-up prompt you paste into a fresh session. Top of file states its
purpose (see header block below). Contents, in order:

1. One-line "resuming `<project>`; works in any runtime" preamble.
2. A **START HERE** block: the current objective and the concrete next actions
   (ideally a short numbered todo).
3. Still-binding **constraints / decisions** as one-liners + pointers ("do not
   re-litigate X — see `<file>`").
4. A **read-these-first** list of the project's durable files, in order.

Rewrite it at every rollover. Anything that has become history moves to the
ledger; anything superseded is deleted, not annotated as "superseded".

**Mandatory work belongs in the START HERE block, never only in a
preamble.** The bootstrap prompt sends the successor to *continue from START
HERE*, so anything stated only in a "Mission"/overview
section is advisory and does not bind — a successor that follows the prompt
literally is behaving correctly when it skips it. This has already cost a
live work item a near-miss: a mandatory sub-batch sat in the Mission section
alone, and the successor would have gone straight past it had a cross-session
message not caught it.

### Ledger (`handoff.md`)

The append-only provenance log. Each session prepends one
`# Session Handoff — <n> (<YYYY-MM-DD>): <one-line summary>` block containing:
what got done, repo/state at rollover, and the immediate next step. Read only
the top block; the rest is history. Every **new** block uses that title form
(the `create-work-item` scaffold, `session-rollover` and `checkpoint` all
write it); older forms found in live ledgers (legacy date-first
`— <date> (session N: …)`, `session #N`, dateless `sNNN`, date-only) are
grandfathered — the checker accepts them, so don't rewrite history to
"modernize" headings.

**Writing a ledger block — one rule for every writer.** Insert the new block
on the line after the purpose comment's closing `-->`, above every block
already there, and anchor the edit on that `-->` line. A block heading is the
wrong anchor: the comment itself quotes `# Session Handoff`, and a
replacement anchored on the previous block's heading merges that block into
yours when it drops the heading. Before inserting, check the order with
`grep -n '^-->\|^# Session Handoff' handoff.md`: `-->` comes first, and a
block found above it (left inside the comment by an earlier write) moves
below it. A ledger with no purpose comment takes the block above its first
heading. Redoing your own write replaces your earlier block. Done when
`scripts/check-ledger.py work/<project>` exits 0.

**Readable without the transcript.** A block outlives the session that wrote
it; its reader has the files, not the conversation. Before writing, ask: would
someone who never saw this session understand every line? Tell-tale phrases
that fail it: "as decided above", "no longer", "this session", "per review",
"the earlier approach" — replace each with the fact it points at (the
decision, what changed from what, the session number, who reviewed what). The
same test applies to decision notes (`skills/decision-log/SKILL.md`) and the
launcher.

**One heading rule, two parsers.** A block heading opens with exactly
`# Session Handoff` (or `# Session Handoff addendum`, a grandfathered form
some downstream histories carry — never write a new one) followed by a dash,
and must yield a session number, a date, or both. With ISO dates stripped
first (so a year is never a number), the number is the one right after the
dash (`76`, `74b`, `s201`) or else the first `session N` / `session #N` in
the title. `scripts/check-ledger.py` and the launcher's `top_ledger_session`
(`scripts/launch-next-session.sh`) both implement this paragraph and nothing
more; `scripts/tests/test-check-ledger.py` runs a fixture set of headings
through both and fails when they disagree. Change the rule here first, then
both parsers.

**Session numbering — one source of truth (TADR-0010, keeping TADR-0007's
ruling):** N is the number from your own bootstrap prompt, **verbatim**. The
canonical source is the record's `seq` (the launcher advances it and derives
the prompt number from it); ledger block titles and worktree/branch names copy
the prompt number — never re-derive N from ledger prose. If the ledger
disagrees with your prompt number, repair the ledger note; `seq` wins, and the
launcher refuses `ledger_seq_mismatch` until they agree. Numbers are never
reused. If your prompt carries no number (ad-hoc start),
`scripts/context-budget.sh register --project <project>` binds you: to the open
launch if one is waiting (its number is yours), else it opens `seq` at the
ledger's top block + 1.

**Archival (prevents unbounded growth):** keep only the two most recent session
blocks live in `handoff.md`; move older blocks to `handoff-archive.md` (read on
demand only). The archive uses the same newest-on-top ordering and holds
session blocks only: its first line is a `# Session Handoff` heading — no title
or intro (the pre-commit hook refuses one).

**Gate (`scripts/check-ledger.py`):** the ledger is a provenance record written
unattended by rollover tooling, so its shape is machine-checked rather than
trusted. The check validates that every `# Session Handoff` heading parses
(yields a session number, a date, or both — all the grandfathered title forms
above are accepted), that none is buried inside the purpose comment by an
unclosed `<!-- -->`, that blocks run newest-first by session number *and* date
(each checked against the nearest block above carrying that key), and that
`handoff-archive.md` holds nothing newer than `handoff.md`. Run it after any
rotation — `scripts/check-ledger.py [work/<project>]`, exit 0 when clean; the
pre-commit hook (`scripts/git-hooks/pre-commit`) runs it on every item whose
ledger is staged, so a bad rotation cannot be committed. Two
misfiled blocks reached a live ledger before this existed, in exactly the first
two of those ways.

**Lineage restart (rare):** if a project genuinely restarted its session
numbering mid-history, declare it with a
`<!-- ledger-lineage-restart: <why> -->` comment placed between the lineages
(newer lineage above, older below). The checker restarts its session-number
chain at the block below the marker; dates must still run newest-first across
the seam. Never use the marker to paper over an ordinary misfiling — re-file
the block instead.

**Alternative pattern — dated handoff files.** Some projects use one file per
session, `handoff-YYYY-MM-DD-topic.md`, instead of a single append-only file.
This is naturally bounded (no archival step) but needs the launcher to point at
the latest. Either pattern is acceptable; pick one per project and be consistent.

## How a session ends: two doors

A primary session on a work item ends through one of two doors, both of which
write the ledger before the lights go out:

- **session-rollover** — the work continues: prune, hand off, stage (or
  launch) the successor.
- **checkpoint** — the work stops here: reconcile the backlog/memory/docs and
  close the ledger block.

A plain exit (`/exit`, closing the terminal) is neither door, but it is
**recoverable**, not fatal. The record still names the dead owner; the next
`register --project <project>` adopts the slot (same number — nothing was
launched), and a supervisor's bootstrap records the owner as `abandoned` and
mints the next number. After a `close` (the checkpoint door) the next `register` mints the next number instead: that session finished. Numbers are never reclaimed; a missing ledger block is
a gap the next session notes. Under `session-loop.sh`, a quit closes the chain
(`quit_plain`) and notifies. Mechanics: `docs/context-budget.md`.

## Switching machines

One person moving an item between machines (laptop ↔ desktop) keeps **one**
`work/<item>/` — never a per-machine copy; git carries it, and sessions never
push. `scripts/sync-check.sh` guards both ends: `context-budget.sh register`
runs it at session start and prints a line only when the checkout is
`BEHIND` (pull first), `AHEAD` (unpushed commits here, including a branch
never pushed), `DIVERGED`, or `work/` is uncommitted; hook runtimes relay the
line into the session's context. `checkpoint` and `session-rollover` run it at
the end and remind you to push. Offline (the fetch is cut off after 10s) or no
upstream → `skipped`, never a block.
Running one item on two machines at once is unsupported (ownership liveness is
per-machine). Windows is WSL: keep the checkout inside the WSL filesystem
(`~/…`, not `/mnt/c/…`) or CRLF/mode noise trips the `work/` warning.

## Required and optional files

| File | Required? | Role |
|------|-----------|------|
| `README.md` | **Required** | Project identity: what it is, governing skill(s), and the start-here pointer. Durable — changes rarely. |
| `next-session.md` | Recommended | The **launcher** (see above). |
| `handoff.md` (+ `handoff-archive.md`) | Recommended | The **ledger** (see above). |
| `decisions.md` / `docs/adr/*` | Optional | Decision records, per `skills/decision-log/SKILL.md`. A replaced note carries a `**Retired:**` line; skip it. |
| `STATUS.md` | Optional | Shareable program/status snapshot (per-area state, blockers). Distinct from the launcher: STATUS is for humans reviewing progress; the launcher is for an agent resuming work. |
| `glossary.md` | Optional | Project-scoped terms/acronyms. |
| `map.md` + `issues/NN-<slug>.md` | Optional | Wayfinder map + decision tickets for the effort, per `docs/agents/issue-tracker.md` → "Wayfinding operations" (governing skill: `skills/wayfinder/SKILL.md`). |
| `plans/NN-<slug>/` | Optional | A **plan** — the effort as a node graph (`plan.md` + `nodes/`), read and written by `scripts/plan.sh`; one open at a time, closed in place. Format, verbs, tiers: `docs/plans.md` (governing skill: `skills/plans/SKILL.md`). Opting the launcher into the rendered Position block: "Generated blocks" below. |
| `spec.md` | Required when "done" is debatable | The effort's spec/PRD — skeleton, when-required rule, approval flow, and external-tracker (spec-of-record) handling: `docs/agents/issue-tracker.md` → "Spec conventions". Distinct from root `SPEC.md` (product-level Z0). **No spec → success criteria go in a `## Success criteria` section of `README.md`.** |
| `verification.md` | Recommended when there's anything to verify | The evidence behind "done": test plan (before) + results (after) in one file (skeleton below). |
| `uat.md` | Recommended when a human other than the author must judge the result | The **validation** evidence: who tests, against which spec items, and the verdict (skeleton below). |
| `inbox/` (+ `inbox/done/`) | Optional | Entries from helper sessions for the loop owner, one file each, written only by `scripts/inbox.sh`; closed entries move to `done/`. See `docs/inbox.md`. |
| `briefs/<audience>-vN.md` | Optional | Sealed, versioned export of project state to an out-of-workspace agent (see "Portable agent brief" below). |

Keep everything else (state trackers, registries, run logs, specs) named for
what it is; the governing skill owns the full file-level detail.

## Generated blocks (markers)

A file under `work/<item>/` may carry a **generated block**: text a script
re-renders in place, strictly between a pair of HTML-comment markers:

```
<!-- plan:begin <name> -->
…rendered content…
<!-- plan:end <name> -->
```

Everything outside the markers is hand-written and never touched. The markers
are added by hand — opting a file in is a deliberate edit — and a script that
finds one missing reports it (exit 1, naming the file and the marker) and
writes nothing; it never invents a pair. Re-running the renderer is idempotent.
Today's producer is `scripts/plan.sh sync` (`docs/plans.md`): the `board` block
in a plan's `plan.md` and the `position` block in the item's launcher, which
gives a resuming agent the plan's current wave and frontier without a status
call.

## Verification evidence (`verification.md`)

Decisions get `decisions.md`, sessions get `handoff.md` — `verification.md`
is the equivalent for **the evidence behind "done"**. Without it,
verification lives in conversation ("tests pass") and archives away. One file
holds both halves so gaps are visible (planned 6 checks, ran 4):

```markdown
# Verification — <effort>

Covers: S1–S4   <!-- spec items this evidence covers, when a spec exists -->

## Plan
<!-- written BEFORE implementing: what will prove this works -->

- [ ] V1 — <check> (covers S1)
- [ ] V2 — …

## Evidence
<!-- filled as checks run: date, command/action, observed result (or a
     pointer to CI run / transcript) -->

- V1 — PASS 2026-01-15 — `<command>` → <observed result>
```

A pull request shows the same evidence to its reviewer:
`.github/pull_request_template.md` asks for each command and what it showed,
and for what was not verified. `gh pr create --body` skips the template, so an
agent writing the body itself follows those headings.

**Tracked vs. untracked:** everything a *future session* must read to continue
the work is committed (the whole table above, plus a per-item
`context-budget.env` policy file). Live-session state is gitignored —
`session-state.json` (the record: it names processes on this machine, so a
committed copy would resurrect a dead owner on checkout) and the supervisor's
`.session-loop.log`.

**Local-only items and worktrees:** an item can be kept off the repo entirely
(personal learning, client-confidential notes) by ignoring its whole directory
— `work/<item>/` in `.gitignore`, or in `.git/info/exclude` for one machine.
A git worktree carries tracked files only, so such an item is *absent* from
the worktree a runtime isolates a background session into, and anything the
session writes there dies with the worktree. `scripts/link-local-work.sh`
closes that gap: on every per-tool hook firing and at `context-budget.sh
register`, it symlinks each ignored `work/<item>/` from the main checkout into
the worktree, so the session reads and writes the real directory. It never
replaces a directory that already exists in the worktree and never links an
untracked-but-not-ignored item (that symlink would be committable) — ignore
an item *before* the first background session works it. Trap details:
`docs/operational-knowledge.md` → "Local-only work items vanish in worktrees".

## Validation evidence (`uat.md`)

`verification.md` is the author proving the criteria were met; `uat.md` is
someone else judging whether the thing is right for its users — the UAT /
beta half of pre-release V&V. Same shape, different judge:

```markdown
# UAT — <effort>

Tester: <role — product owner, pilot user, second engineer>
Covers: S1–S4   <!-- spec items (or README success-criteria items) under judgement -->
Verdict: pending   <!-- pending | go | no-go -->

## Plan
<!-- written BEFORE the tester starts: what they walk through, and what "right" looks like -->

- [ ] U1 — <scenario> (judges S1)
- [ ] U2 — …

## Results
<!-- filled by or with the tester: date, what they did, what they saw, GO/NO-GO -->

- U1 — GO 2026-01-15 — <observed>
- U2 — NO-GO 2026-01-15 — <what was wrong for the user>
```

**Recording a no-go:** set `Verdict: no-go`, capture the *why* as a Tier-2
decision note in `decisions.md` (`/decision`, per
`skills/decision-log/SKILL.md` — the rejected alternative is the build as
tested), and flip the spec's `Status:` back to `draft` so the criteria get
reworked rather than the evidence. A rerun after rework appends a fresh dated
`## Results` block.

## Portable agent brief (`briefs/<audience>-vN.md`)

Dispatch records (`docs/context-budget.md` → "Dispatching long-running
children") cover children launched on the same machine, able to read these
files. A **portable brief** is the opposite export: project state handed to
an agent *outside* the workspace — a phone-app chat, another person's
assistant, any runtime with no file access. The brief must be self-contained,
and once a copy is out the workspace can neither update nor retract it, so
staleness is managed by convention:

- **One file per version, sealed.** `work/<proj>/briefs/<audience>-vN.md`.
  Issued means frozen: corrections ship as v(N+1), because the consuming
  agent holds a copy an edit here cannot reach.
- **Supersession header.** Version, issue date, and the line
  "Supersedes all earlier briefs; discard them." — the discard instruction
  is the only retraction mechanism available.
- **Never-reveal section.** An explicit list of facts the agent must not
  disclose, each with what to say if asked. The private-data boundary lives
  in this section, stated — the consuming agent has no other way to know it.
- **Ledger notes at issue and at staleness.** The issuing session's ledger
  block records that vN went out; when a later decision changes the picture,
  the ledger flags the brief stale and the next brief is v(N+1). The ledger
  note is what makes the export visible to future sessions — without it the
  brief goes stale silently.

Skeleton:

```markdown
# Brief — <audience / purpose> (v2, issued 2026-08-12)

Supersedes all earlier briefs; discard them.
Role: <what the receiving agent is doing with this>

## Never reveal
- <fact> — if asked, say: <deflection>

## Situation
<self-contained current state: no pointers into the workspace>

## How to respond
<the response format the situation calls for, e.g. terse live prompts>
```

## Naming

- Canonical backbone for new work directories: **`handoff.md`** (ledger) +
  **`next-session.md`** (launcher) — the same names the `session-rollover` skill
  produces.
- Use hyphens between words in the project directory name (matches the `skills/`
  naming convention), e.g. `work/my-project/`.

## Purpose headers

Both backbone files should declare their role at the very top so a fresh reader
(or a new runtime) treats them correctly. The launcher uses a visible blockquote
(it is meant to be read/pasted); the ledger uses an HTML comment (it is a log,
kept clean for prepending).

Launcher header (top of `next-session.md`):

```markdown
> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.
```

Ledger header (top of `handoff.md`):

```markdown
<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->
```

## Content boundaries

Work directories are developer-scoped. Keep the split clean:

- Global workspace files (`CONTEXT.md`, `docs/workspace-structure.md`) may
  **name** a work directory as a location pointer but must not list its internal
  files, schemas, or state.
- The **governing skill** owns the full file-level detail for its workflow's
  directory.

## Why this matters (context hygiene)

Launcher-and-ledger discipline directly limits per-session token cost:

- A launcher that **replaces** instead of appends stays ~1 screen instead of
  becoming a second handoff.
- A ledger that **archives** old blocks stays small in the read path instead of
  growing unbounded.
- Full-text duplication of the same lesson across multiple early-loaded files is
  a multiplier leak; keep the detail in **one** on-demand doc and use one-line
  pointers everywhere else.

See the **Agent Context Discipline** and **Context Budget** sections of
`CONTEXT.md`, and the `session-rollover` skill, for the surrounding discipline.
