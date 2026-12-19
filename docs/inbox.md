# The work-item inbox

A work item's inbox is where **helper sessions** leave notes for the item's
**owner** — the session loop working the item. A helper is any session on the
item that is not its recorded owner: one opened beside a running loop to watch
it, steer it, or review what it produced. Helpers own nothing; the inbox is the
one place they write.

Each entry is its own file under `work/<item>/inbox/`, tracked in git.
`scripts/inbox.sh` is the only thing that writes there. Because helpers only
ever create new files, no lock is needed and two helpers can never overwrite
each other.

Spec: `work/concurrent-sessions/spec.md` (S1–S6, S10, S11).

## Entry format and id

`work/<item>/inbox/<id>.md`, where `<id>` is
`<UTC yyyymmddThhmmssZ>-<first 8 chars of session id>-<4 random hex>`,
for example `20261117T221504Z-696beffa-3c9e`. Ids sort oldest first.

The file holds three header lines, a blank line, and the text:

```
kind: steer
from: claude-696beffa
created: 2026-11-17T22:15:04Z

Skip the HTML twin this session; the user will review the markdown first.
```

- **kind** — `steer` (change what the loop does next), `review` (a finding on
  finished work), or `note` (information only).
- **from** — the writing session: `<runtime>-<first 8 chars of its id>`, taken
  from the runtime's session variable (`CLAUDE_CODE_SESSION_ID`,
  `CODEX_THREAD_ID`, `COPILOT_AGENT_SESSION_ID`, `OPENCODE_SESSION_ID`);
  `manual-manual` when run outside an agent session.

A closed entry gains one last line and moves to `inbox/done/`:

```
done: #12 — folded into the launcher's START HERE
```

## Verbs

**`add`** — write one entry; prints its id. The entry is first written to a
git-ignored temp file (`inbox/.tmp-<id>.md`) and then linked into place, so a
crash mid-write never shows up as an entry.

```
scripts/inbox.sh add --project my-item --kind steer "Skip the HTML twin this session."
```

**`list`** — pending entries, oldest first, each under a `== <id> [pending]`
line. `--all` adds the closed ones in `inbox/done/` (`[closed]`).

```
scripts/inbox.sh list --project my-item
scripts/inbox.sh list --project my-item --all
```

**`done`** / **`decline`** — owner only. Close an entry **after acting on it**
(for example once the launcher or ledger reflects it), not when reading it: an
entry the session did not get to stays pending, and the next session sees it
again. Appends `done: #<n> — <text>` (or `declined: #<n> — <text>`), where
`<n>` is the owner's session number, and moves the entry to `inbox/done/`.

```
scripts/inbox.sh done --project my-item 20261117T221504Z-696beffa-3c9e --session 12 --note "folded into the launcher"
scripts/inbox.sh decline --project my-item 20261117T221504Z-696beffa-3c9e --session 12 --note "out of scope for this item"
```

**`count`** — the number of pending entries, for scripts.

```
scripts/inbox.sh count --project my-item
```

**`brief`** — print the helper brief: the rules a helper session follows,
kept in one place in the script. `register` points a would-be owner here
when it refuses one.

```
scripts/inbox.sh brief my-item
```

**`helper`** — give a helper its own checkout and print its path and the
brief. See "Starting a helper" below.

```
scripts/inbox.sh helper my-item
```

**`--help`** prints the verbs and exit codes.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | OK |
| 2 | Usage: unknown verb or flag, missing argument, bad kind |
| 3 | No `work/<item>/`, or no pending entry with that id |
| 4 | Write failed (could not create the entry or move it, or could not create or update the helper worktree) |

## Starting a helper

From the main checkout, run:

```
scripts/inbox.sh helper my-item
```

It creates a git worktree at `.worktrees/helper-my-item/` (git-ignored),
detached at the main checkout's current `HEAD`, and prints its path and the
brief. Start the helper session (any runtime) in that directory and give it
the brief. An edit the helper makes by mistake lands in that copy, never in
the loop's checkout; `inbox.sh add` run there still writes to the main
checkout's inbox.

Run it again before each new helper session: a worktree with no local changes
is moved to the current `HEAD`; one with local changes is left alone and the
command says so — it never discards them. Clean up with
`git worktree remove .worktrees/helper-my-item` when you no longer need it.

The worktree may be behind the loop's work in progress, so the brief tells the
helper to read code in the main checkout.

## What the loop does with entries

Every loop session checks the inbox at start, as its own step. The launcher
template in `skills/session-rollover/SKILL.md` puts it in START HERE right
after `register`, and the step is never skipped:

```
scripts/inbox.sh list --project my-item
```

The session handles every pending entry before the rest of START HERE. The
step does not rely on `register`'s output: the auto-register hook discards it.
As a backup signal, `register` prints `inbox: pending=<n>` on stdout when it
binds the item and n > 0.

- **steer** — overrides the launcher's START HERE. The session changes its own
  work for this session to match, and writes the next launcher to match.
- **review** — a finding on finished work: fix it, add it to the plan or the
  launcher, or decline it with the reason.
- **note** — information only: fold it in where it matters, then close it.

Close an entry with `done` or `decline` only once the session has acted on it.
An entry the session did not get to stays pending for the next session. The
session's ledger block (`handoff.md`) carries an `Inbox:` line naming each
entry it closed and its disposition (`done` or `declined`, with the note).

## Limits

- **The helper rules are advisory.** Every session runs as the same OS user,
  so on most runtimes nothing stops a helper from writing other files. The
  helper worktree keeps *accidental* edits out of the loop's checkout, but a
  helper that writes into the main checkout by full path is not stopped. The
  one enforced rule: while a session loop's supervisor is live, `register`
  refuses any change of owner (`reason=supervised`, see
  `docs/context-budget.md`).
- **The gate trusts the environment.** `register` lets through any process
  that carries the supervisor's `WORKSPACE_SESSION_PROJECT`/`WORKSPACE_SESSION_SEQ` pair,
  which means anything started from the owner session's environment: its
  subagents, or a helper launched from the owner's shell. Start helpers from
  a fresh terminal.
- **Gemini cannot tell a helper from an owner.** Gemini CLI uses one fixed
  session id, so do not run a Gemini helper next to a Gemini owner.

## Worktrees and commits

The script resolves the workspace through git's common dir, so a helper running
in a git worktree still writes to the **main checkout's** inbox. Helpers never
stage or commit; the owner commits `inbox/` changes with its rollover commit.
An entry a helper adds after the owner's `git add` stays uncommitted and goes
in with the next commit — expected, not a loss. The supervisor ignores
`inbox/` when it checks a session for progress, so neither a helper's entry
nor an owner session that only closes entries counts as work.
