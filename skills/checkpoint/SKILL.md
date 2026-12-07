---
name: checkpoint
description: 'Wrap up a finished chunk of work: reconcile the backlog, memory and docs, write the hand-off, confirm a clean branch, and emit a catch-up prompt for the next session.'
disable-model-invocation: true
---

# checkpoint

You are at a **checkpoint between major chunks of work**. Wrap up what just shipped and
prepare a clean hand-off into the next chunk — so the user doesn't retype this each time.

Vendor-neutral: any agent runtime can follow these steps. Claude Code also exposes this as
the `/checkpoint` slash command (`.claude/commands/checkpoint.md`, a thin wrapper around this
skill). Optional input — the **next focus** (e.g. "Phase 3 Trends"); if omitted, infer it
from the backlog's active sequence.

## When to use
- Finishing a major chunk of work, before starting the next.
- Before compacting or clearing the context window (Claude Code `/compact`, or your
  runtime's equivalent).
- When the user says "checkpoint".

## Which boundary skill? (first yes wins)

1. Context-budget WARN/STOP signal (hook message, or `context-budget.sh` exit code
   1/2)? → `session-rollover`.
2. Deliberate end of a work chunk, budget OK? → `checkpoint` (this skill).
3. Both true? → `session-rollover` — measurement wins; fold this skill's step-1
   reconciliation into its reflect/flush steps.

## Prerequisites
- `skills/handoff/SKILL.md` — owns the hand-off document structure.
- `skills/decision-log/SKILL.md` — owns decision capture and ADR promotion.
- A project memory location and an issue-tracker/backlog convention (per
  `docs/agents/issue-tracker.md` if the Matt Pocock skills were set up).

## Steps

Do these in order, concisely (reference artifacts by path — do NOT duplicate plans/specs/diffs):

1. **Reconcile the record.** Make sure what just shipped is reflected in:
   - the project's **issue tracker / backlog** — per `docs/agents/issue-tracker.md` if
     configured, else the repo's own convention (GitHub Issues, a `BACKLOG.md`, `.scratch/`).
     Mark finished items `Done` (date + how / PR + any deploy versions); add newly-discovered
     work. If committed docs change, follow the repo's branch/PR pattern — don't push to the
     default branch unless that's the convention.
   - **project memory** (the agent's per-project memory dir, e.g.
     `~/.claude/projects/<project-id>/memory/` for Claude Code) — update the running-arc
     memory and add durable, non-obvious learnings (gotchas, decisions, preferences); update
     `MEMORY.md` pointers. A human-driven retrospective ("what failed that we shouldn't
     repeat?") is best run here or at the *start* of a successor session — fresh context,
     ledger and git history in hand — never squeezed into a token-starved rollover.
   - the matching **reference docs** under `docs/` if a feature shipped or changed.
   - **decision notes** — scan `work/*/decisions.md` for entries flagged `Promote?: yes`
     (or a `maybe` whose condition now holds), **and** `work/*/map.md` "Decisions so far"
     entries — a resolved wayfinder ticket is a Tier-2 decision and the map substitutes
     for `decisions.md` (per `docs/agents/issue-tracker.md` → "Decision-log tie-in").
     For each, follow `skills/decision-log/SKILL.md`'s promotion steps (draft the
     ADR in the home its **subject and scope** dictate — workspace machinery →
     a TADR, proposed upstream from an instance; cross-repo or workspace →
     `docs/adr/`; contained in one product repo → `repos/<repo>/docs/adr/`, per
     `docs/adr/README.md` — fill its Provenance block, flip the note to
     `done → ADR-NNNN`). This is
     where the session's ephemeral *why* becomes a durable, committed record — do it
     before context compacts.
   - **operational knowledge** — before adding a gotcha to
     `docs/operational-knowledge.md`, classify it (see "Classify before you write"
     below). Then run the drift sweep, which lists the entries past the doc's
     6-month review age along with dead doc paths, an oversize `CONTEXT.md`,
     and docs missing from `docs/README.md`:
     ```bash
     scripts/check-drift.sh
     ```
     Fix dead paths and index gaps you caused. Put the rest in the hand-off
     for a person to look at. Don't act on gotcha hits yourself. A person re-confirms an entry (bumps its date), updates it, or
     retires it. Never delete one.
   *Done when:* each target above was updated or you noted why it needed no change, the
   promotion scan under Verification ran to completion, and `scripts/check-drift.sh` ran with
   its output either fixed or carried into the hand-off.

2. **Write a hand-off doc** for the next chunk, under `work/<project-name>/` (the
   workspace convention). The hand-off contract:
   - reference artifacts by path/URL — never duplicate plans/specs/diffs into the doc;
   - include a **suggested skills** section for the next session;
   - redact secrets/PII.
   Draft the doc with `skills/handoff/SKILL.md`, which ships in this repo and owns
   the document's structure; the contract above binds either way. Frame it around
   the next focus, or — if none given — the next item in the backlog's active
   sequence.
   When the hand-off is a new block in the ledger (`work/<project-name>/handoff.md`),
   insert it after the purpose comment's closing `-->` — never anchor on the first
   `# Session Handoff` text, which is the comment's own example — and if you are
   redoing an earlier write, delete the stale block rather than prepending again.
   Then run `scripts/check-ledger.py work/<project-name>`; it must exit 0.
   *Done when:* the hand-off is on disk, has summary, state, open questions and suggested skills, and, for a
   ledger block, `check-ledger.py` exited 0.

3. **Confirm repo/branch state** is clean and recorded: current branch, working tree clean,
   merged branches tidied or noted. If the project deploys, record the live deployment versions.
   **Also run `git status --short work/`** and commit (or explicitly note) any
   untracked/uncommitted `work/` state files — a new manifest or tracker left
   untracked silently strands the next session, which sees a clean tree and no file.
   (No-git workspace: skip — record instead that all state files under `work/` are current.)
   If a plan is open (`scripts/plan.sh status` exits 0 and says `open`), run
   `scripts/plan.sh sync` first so the launcher's Position block is fresh.
   **If the project maintains a persistent launcher** (`work/<project-name>/next-session.md`),
   re-read it before emitting the catch-up prompt and check that any "TOP block =
   session N" annotation still names the current session — a surgical edit easily
   leaves it stale.
   *Done when:* `git status --short` is clean, or each exception is named in the hand-off, and the hand-off
   records the branch, any open merge, and live deployment versions if the project deploys. If a plan
   is open, `scripts/plan.sh sync` exited 0; if the project has a persistent launcher, you re-read it and
   confirmed or corrected its "TOP block = session N" annotation.

4. **Leave through the stop door** — only when this session registered on a work item
   (`register --project <item>`, or a launch bound it). Skip it for an unbound session.
   Once the ledger block for this session is on disk, run:
   ```bash
   scripts/context-budget.sh close --check   # dry run: ledger top block = this session's number
   scripts/context-budget.sh close           # marks session.ended.door = stop
   ```
   Fix any refusal it names (`ledger_seq_mismatch`, `ledger_shape`) and rerun. `not_owner`
   means another session owns the item: record that in the hand-off and skip `close`.
   Without this step the supervisor logs the stop as `quit_plain`, and the next `register`
   treats the session as abandoned. See `docs/context-budget.md` → "Two doors out".
   *Done when:* `close` printed `close: ok … door=stop`; or the session is unbound; or `close` refused
   `not_owner` with the work-item record still on disk (a missing record is not a reason to skip) and
   the hand-off says so. Any other refusal is fixed and rerun, not skipped.

5. **Emit a ready-to-paste catch-up prompt** (for the next session, after context is
   compacted/cleared) in a fenced block — it must name the hand-off doc path and tell the next
   session to catch up + continue with the right starting skill (often
   `superpowers:brainstorming`). Keep it ~3–5 lines.
   *Done when:* the fenced block is in your reply, 3–5 lines, names the hand-off path, and tells the
   next session to catch up and continue with a named starting skill.

## Classify before you write

This applies before you append to `docs/operational-knowledge.md` or a
`work/*/decisions.md`. First grep the target for the subject, using two or
three key words from the new item (`grep -n -i '<word>' <file>`). The same
subject can be worded differently, so also scan the headings
(`grep -n '^## ' <file>`) for one that means the same thing. Read any entry
that matches. Then pick one:

- **ADD** — nothing covers it. Append a new entry. In
  `operational-knowledge.md`, give it a `**Last confirmed:** $(date +%F)` line
  under the heading.
- **UPDATE** — an entry covers it and the new item refines it without
  reversing it. Edit that entry in place. In `operational-knowledge.md`, bump
  its `Last confirmed` date too.
- **SUPERSEDE** — the new item contradicts or replaces an entry. Write the new
  entry. Under the old entry's heading, add `**Retired:** YYYY-MM-DD —
  superseded by "<new heading>"`. Leave the old body in place. Never delete it.
- **NOOP** — the item only matters to this session (a one-off error, a
  transient state). Don't write it.

If you can't tell UPDATE from SUPERSEDE, choose SUPERSEDE. A retired entry
keeps its history. An overwritten one loses it.

**Promote a repeat to a check.** An UPDATE to an `operational-knowledge.md`
entry means the same mistake happened again. Ask whether a script or test
could catch it next time. If yes, write the check now when it is small (a new
`scripts/check-*` script or `scripts/tests/` suite; `scripts/run-checks.sh`
picks it up), or file a backlog card for it. Then add an
`**Enforced by:** <script or test>` line below the entry's `Last confirmed`
line, naming the check or the card. The entry stays as the *why*; the check is
the guard.

## Common rationalizations

Each of these has cut a checkpoint short in this workspace.

| Rationalization | Reality |
|---|---|
| "That change came from another session, so the backlog is not mine to update" | The session that pulls the work reconciles it. Three changes delivered from other sessions in one day landed with no backlog row, and a fixed card reached the archive without its change-log row. |
| "The work index still describes this item" | Re-read the `**Status:**` line in `work/<item>/README.md` and update it; `scripts/board.sh --write-readme` then regenerates the `work/README.md` table. One index row kept saying "running its plan" until a later session noticed and fixed it. |
| "I'll prepend the corrected ledger block; the old one is harmless" | Delete the block you are replacing, and anchor on `-->`. One session left a stale first pass under its corrected block, and another spliced its block into the purpose comment; nobody saw either until the next session read the file. Run `scripts/check-ledger.py`. |
| "The tree was clean when I started" | Another session on the same checkout can commit while you work. Run `git status` and `git log -1 -- <path>` now. One session rewrote another item's launcher from a stale copy and had to redo it. |
| "The work is on disk; the ledger block can wait" | A quit with no ledger block could not be told apart from a corrupted session counter, and recovering took a manual fix. Write the block before you stop. |

## Verification

- Hand-off doc is on disk: `ls work/<project-name>/` shows it.
- If a ledger block was written: `scripts/check-ledger.py work/<project-name>` exits 0
  (no heading inside the purpose comment, no block filed twice, newest on top).
- Promotion scan ran to completion: `grep -n 'Promote?: yes\|Promote?: maybe' work/*/decisions.md work/*/map.md`
  — every hit is either promoted this checkpoint (flipped to `done → ADR-NNNN`) or its
  `maybe` condition checked and still unmet.
- Branch state matches step 3's claim: `git status --short` is clean, or the exceptions
  are named in the hand-off doc.
- Bound session: `scripts/context-budget.sh close` printed `close: ok … door=stop`, or `close` refused
  `not_owner` with the work-item record on disk and the hand-off says so. Any other refusal is fixed and rerun.

## Outputs
- Reconciled backlog/issue tracker, project memory (+ `MEMORY.md`), and reference docs.
- A hand-off doc under `work/<project-name>/`.
- A catch-up prompt the user pastes into the next session.

Report only the commands actually run; a pending or skipped check is reported as
pending or skipped, never as passed (`CONTEXT.md` → Agent Coding Principles, rule 4).

End by telling the user to compact/clear context, then paste the catch-up prompt to continue.
Keep the whole response tight — this is a transition, not a status essay.
