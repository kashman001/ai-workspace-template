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

Spec: `work/concurrent-sessions/spec.md` (S1–S3, S10).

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

**`--help`** prints the verbs and exit codes.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | OK |
| 2 | Usage: unknown verb or flag, missing argument, bad kind |
| 3 | No `work/<item>/`, or no pending entry with that id |
| 4 | Write failed (could not create the entry or move it) |

## Worktrees and commits

The script resolves the workspace through git's common dir, so a helper running
in a git worktree still writes to the **main checkout's** inbox. Helpers never
stage or commit; the owner commits `inbox/` changes with its rollover commit.
