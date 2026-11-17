<!--
Effort-level spec for work/concurrent-sessions/ — distinct from root SPEC.md
(product-level Z0). Convention: docs/agents/issue-tracker.md → "Spec conventions".
-->

# Spec — Helper sessions and the per-item inbox

Status: approved
Approved-by: Kashif Siddiqui (2026-11-17, session 5)
Date: 2026-11-17
Spec-of-record: —

Built on `research.md` (§F, plus "External review") and `decisions.md`.

## Problem

The user runs session loops overnight without watching them. Later they want to open
another session next to a running loop to **watch it, steer it, or review its output**,
without stopping it. Today that fails in two ways:

1. **Steers get lost.** The only steering channel is editing `next-session.md`, and
   every rollover replaces that file.
2. **A helper can stop the loop.** Under a running loop, a second session that runs
   `context-budget.sh register --project <item>` can become the owner: `filled` between
   children, `adopted` after a crash, or `takeover` with the flag. The supervisor then
   refuses (`staged_invalid leg=spent`) and the chain stops. Reproduced in a sandbox
   (`research.md`, "Orchestrator spot-check").

## Decided (not re-opened)

From `decisions.md`:

- **One loop per work item.** Two loops running at the same time on one item is ruled out.
  Loops on different items still run side by side.
- **Helpers own nothing.** A helper is any session that is not the item's recorded owner.
  It may read anything and writes only to the item's inbox.
- **The inbox is a folder,** one file per entry.
- A loop's plan stays optional.

## Terms

- **Owner:** the session named in `work/<item>/session-state.json` (`session`), or the
  child the supervisor is about to start.
- **Helper:** any other session working on the item. No stored role: "not the owner" is
  the whole test (TADR-0010).
- **Entry:** one file in `work/<item>/inbox/`, holding a `steer`, `review` or `note`.
- **Pending:** an entry still in `inbox/` (not yet moved to `inbox/done/`).

## Requirements

- **S1 — Inbox folder.** Entries live in `work/<item>/inbox/<id>.md`, tracked in git.
  `<id>` is `<UTC yyyymmddThhmmssZ>-<first 8 chars of session id>-<4 random hex>`. A file
  holds three header lines and the text:

  ```
  kind: steer
  from: claude-696beffa
  created: 2026-11-17T22:15:04Z

  Skip the HTML twin this session; the user will review the markdown first.
  ```

  Kinds: `steer` (change what the loop does next), `review` (a finding on finished work),
  `note` (information only).

- **S2 — `scripts/inbox.sh`.** One script owns every inbox write. It resolves the
  workspace root through the git common dir, so a helper in a worktree writes to the main
  checkout's inbox (same as `resolve_workspace_root`, `scripts/context-budget.sh:26-40`).
  - `add --project <p> --kind <k> <text>`: writes a temp file inside `inbox/`, then `mv`s
    it to `<id>.md`. No lock is needed: helpers only ever create new files.
  - `list --project <p> [--all]`: pending entries, oldest first (`--all` adds done ones).
  - `done --project <p> <id> --session <n> --note <text>` and
    `decline --project <p> <id> --session <n> --note <text>`: owner only. Appends one
    `done: #<n> — <text>` (or `declined: …`) line to the entry and moves it to
    `inbox/done/`.
  - `count --project <p>`: number of pending entries, for scripts and the board.
  - `brief <p>`: prints the helper brief (S6).
  - `helper <p>`: sets up the helper's own checkout and prints where it is (S11).

- **S3 — An entry is closed only once it has been handled.** The owner runs `done` or
  `decline` after it has acted on the entry (for example once the launcher or ledger
  reflects it), not when it reads the entry. An entry the session did not get to stays
  pending, and the next session sees it again.

- **S4 — Every loop session checks the inbox at start, as its own step.**
  - `skills/session-rollover/SKILL.md`: the launcher template's First actions gains a step
    right after `register`, and this step is never skippable: "run
    `scripts/inbox.sh list --project <item>`; handle pending entries before START HERE".
    The step must not depend on `register`'s output, because the auto-register hook
    discards it (`scripts/hooks/context-budget-hook.sh:139-141`) and launchers may skip
    `register`.
  - `register`, on a successful bind, also prints `inbox: pending=<n>` to **stdout** when
    n > 0. That is a backup signal, not the mechanism.
  - The ledger block names each entry the session closed, with its disposition.

- **S5 — Pending steers override the launcher.** The rollover skill states that a pending
  `steer` takes priority over `next-session.md`'s START HERE. The session revises its own
  work for that session, and the next launcher it writes, to match.

- **S6 — Helper brief.** `scripts/inbox.sh brief <item>` prints one fixed text, kept in one
  place. It says: you are a helper on `<item>`; read anything; do not follow
  `next-session.md` (it belongs to the loop); do not run `register --project`,
  `launch-next-session.sh`, `session-loop.sh`, `plan.sh` state verbs,
  `context-budget.sh close|release`, or `git add|commit`; work in the checkout
  `inbox.sh helper <item>` gives you (S11); write only with `scripts/inbox.sh add`; read code in the main checkout, because a worktree may be
  behind; check the loop with `context-budget.sh supervised --project <item>`. The brief
  says plainly that **these rules are advisory**: on most runtimes nothing stops a helper
  from writing other files. `register`'s `owner_live` note and the new `supervised` note
  (S7) both point to the brief. `CONTEXT.md` gets a one-line pointer.

- **S7 — No helper can become owner of a supervised item.** In `bind_record`, while
  `chain.supervisor` is live (the same test as `cmd_supervised`), refuse **every** change
  of owner (`filled`, `adopted`, `minted`, `takeover`) unless the caller carries
  `TF_SESSION_PROJECT`/`TF_SESSION_SEQ` matching the record (the pair the supervisor
  exports to its child, `scripts/session-loop.sh:375`). `refreshed` (the owner itself)
  stays allowed. The refusal prints `register: reason=supervised …`, the brief pointer,
  and "stop the supervisor first to take over". The record is unchanged.
  There is no override flag, deliberately: to take over by hand, stop the supervisor
  (Ctrl-C the loop) and run `register --takeover`. A flag would be one a helper could
  copy.

- **S8 — Supervisor.** `session-loop.sh`:
  - excludes `work/<item>/inbox/` from both progress checks (`:322`, `:334`), so a helper's
    entry never hides a stalled session. A session whose only output is closing inbox
    entries counts as a stall, the same as one that only touches the launcher and ledger.
  - logs `inbox pending=<n>` before each child and before "Press Enter…" at the
    interactive pause.

- **S9 — Commits.** Helpers never stage or commit. The owner commits `inbox/` changes
  with its rollover commit. An entry added after the owner's `git add` stays uncommitted
  and is picked up by the next commit; that is accepted.

- **S10 — Git hygiene.** `.gitignore` ignores the temp files `inbox.sh add` writes, so a
  crash mid-write never shows up as an entry or as progress.

- **S11 — Helpers work in their own checkout.** `scripts/inbox.sh helper <item>` gives
  the helper a separate git worktree at `.worktrees/helper-<item>/` (a neutral
  name, since helpers run on any runtime; `.gitignore` gains `.worktrees/`), detached at the main checkout's current `HEAD`, and prints its path and
  the brief. Start the helper session in that directory. An edit the helper makes by
  mistake lands in that copy, never in the loop's checkout; `inbox.sh add` still writes
  to the main checkout's inbox (S2). This works the same on every runtime, with no hooks.
  - If the worktree exists and has no local changes, it is moved to the current `HEAD`.
    If it has local changes, it is left alone and the command says so; it never discards
    them.
  - It does not stop a helper that writes into the main checkout by full path; that
    stays advisory (Known limits). The coordination scripts still resolve the worktree
    to the main checkout, so S7 still guards `register`.

- **S12 — Usage docs.** The new script and behaviour are documented where the workspace
  keeps subsystem references (`docs/`, indexed in `docs/README.md`):
  - **New `docs/inbox.md`** — what the inbox and helpers are; every `inbox.sh` verb with
    an example (`add`, `list`, `done`, `decline`, `count`, `brief`, `helper`); the entry
    format and id; how to start a helper (`inbox.sh helper <item>`); what the loop does
    with entries (S3–S5); the advisory limits and the Gemini limit.
  - **`docs/context-budget.md`** — "Who owns a work item" and "Verbs and reason codes"
    gain the S7 refusal (`reason=supervised`) and how to take over (stop the supervisor
    first); "The supervisor" gains the inbox exclusion and the `inbox pending=` log line
    (S8); `register`'s `inbox: pending=<n>` line is listed.
  - **`docs/README.md`** lists `docs/inbox.md`; `docs/workspace-structure.md` lists
    `scripts/inbox.sh` and `inbox/` in the work-directory layout;
    `docs/work-directory-conventions.md` "Required and optional files" lists `inbox/`.
  - **`scripts/inbox.sh --help`** prints the verbs, and the header comment lists exit
    codes, per the agent-facing CLI contract in `docs/workspace-structure.md`.

## Known limits (documented, not fixed here)

- **Gemini cannot tell a helper from an owner.** Gemini CLI uses the fixed session id
  `workspace` (`scripts/context-budget.sh:464`). The brief says: do not run a Gemini
  helper next to a Gemini owner.
- **The helper rules are advisory** except S7. S11 keeps a helper's accidental edits out
  of the loop's checkout, but a helper that writes there by full path is not stopped, on
  any runtime.

## Non-goals (later slices)

- A pre-tool deny hook against helper edits to owner files (the research's Claude
  `PreToolUse` hook). Left out of the first slice: two reviewers advised it, it misses
  shell writes and other runtimes, and Copilot CLI may load the same hook (unverified).
  S11 covers the accidental case portably. Revisit with a probe.
- A supervisor check that pauses when files outside `inbox/` changed between sessions
  (catches helper edits after the fact; misses edits made while an owner session runs).
- A `plan.sh` owner gate on state verbs.
- Showing a steer mid-session through per-turn hooks.
- A bootstrap-prompt clause about the inbox (needs a TADR-0003 amendment and changes to
  two pinned test suites).
- Archiving `inbox/done/` when a work item closes.
- The workspace-board display ("steer pending" vs "needs me"). The board uses
  `inbox.sh count`.

## Testability

Each check is seen to fail on current `main` before the change (CONTEXT.md principle 4).
Probes run in a copied sandbox (`git init` copy), never a worktree: the scripts resolve a
worktree back to the main checkout.

| Req | Check |
|---|---|
| S1, S2 | `scripts/tests/test-inbox.sh`: `add` writes one well-formed file; 20 parallel `add`s give 20 distinct files; two `add`s from one session in the same second get different ids; `done` moves the entry and `list` drops it; run from a worktree, the entry lands in the main checkout |
| S3 | test: an entry with no `done`/`decline` is still listed by a second `list` |
| S4, S5 | rollover skill and launcher template contain the step; `register` with one pending entry prints `inbox: pending=1` on stdout (test) |
| S6 | `inbox.sh brief x` output names `inbox.sh add` and the word "advisory" (test) |
| S7 | `test-context-budget` cases: live supervisor + `session: null` + no env pair → not bound, record unchanged; same with the env pair → `filled`; dead owner + live supervisor → not bound; `--takeover` + live supervisor → not bound |
| S8 | `test-session-loop.sh` case: a child that only adds an inbox entry counts as a stall; log contains `inbox pending=` |
| S10 | `git check-ignore` matches a temp file name and `.worktrees/helper-x/` |
| S11 | `test-inbox.sh`: `helper x` creates a worktree at the main checkout's `HEAD`; a file written there does not appear in the main checkout; `inbox.sh add` run there lands in the main checkout's inbox; a second `helper x` with a local change in the worktree keeps the change |
| S12 | `inbox.sh --help` exits 0 and names every verb (test); `docs/inbox.md` names every verb `--help` lists (test greps both); `docs/README.md` links `inbox.md` |
