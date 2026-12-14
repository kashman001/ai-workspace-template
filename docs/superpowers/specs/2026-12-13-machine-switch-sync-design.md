# Machine-switch sync check — design (short)

## Intent

One person moves between machines (laptop ↔ desktop) on the same work items, never
running one item on two machines at once. State crosses machines only through git,
and sessions never push `main` (the user does). The failure to prevent: starting a
session on a machine whose checkout is stale, or leaving a machine with commits that
never reached `origin`, so the next machine resumes from an old launcher.

## Goals / non-goals / anti-goals

- **Goal:** a loud warning at session start when the checkout is behind or ahead of
  `origin`; a push reminder at the session's end when commits are unpushed.
- **Non-goals:** multi-user support; cross-machine ownership/liveness (the user never
  works an item concurrently); any change to the `work/<item>/` layout.
- **Anti-goals:** a session that pushes or pulls on its own; a check that blocks
  session start or fails when offline.

## Approaches considered

- **A. Session-start warning** — fetch and compare with `origin`. Cheap, automatic,
  can't see the *other* machine's unpushed commits.
- **B. `leave`/`arrive` commands** — thorough, but only works if remembered.
- **C. Sessions push to a `sync/<host>` branch** — automatic, but relaxes "sessions
  never push" and adds branch merges.

**Picked: A plus B's "leave" check, folded into the session-ending skills.** The two
together cover both ends of a switch without a command to remember and without any
session pushing.

## Design

1. **`scripts/sync-check.sh`** (new, portable shell): fetches the current branch's
   upstream with a short timeout, then prints one line —
   `sync: ok`, `sync: BEHIND origin by N — pull before working`,
   `sync: AHEAD of origin by N — unpushed commits from this machine`, or
   `sync: DIVERGED (ahead N, behind M)`. Offline / no upstream / no git → prints a
   `sync: skipped (<reason>)` line and exits 0. Exit code: 0 ok/skipped, 1 behind,
   2 ahead, 3 diverged (informational; callers never fail on it). Also flags a dirty
   tree under `work/`.
2. **Session start:** the shared session-start path every runtime's hook already uses
   (the context-budget `register` adapter) calls `sync-check.sh` and surfaces its line;
   agent-context instructions tell the agent to relay a non-ok line to the user before
   doing anything. Hook-less runtimes: the `CONTEXT.md` session-start step names the
   script.
3. **Leave check:** `checkpoint` and `session-rollover` run `sync-check.sh` as their
   last step after committing, and on AHEAD/DIVERGED tell the user, in their final
   message, the exact push command to run before switching machines.
4. **Docs:** a short "Switching machines" section in `docs/work-directory-conventions.md`;
   backlog card per the template's backlog rules.

## Left to the builder

Fetch timeout value; exact wording of the lines; where in each runtime's session-start
output the line appears; tests (a fixture repo with a bare origin covering ok / behind /
ahead / diverged / offline), run on macOS and Linux.
