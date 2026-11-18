# 02: Inbox script — add, list, and close entries

**Status:** done
**Spec:** S1, S2 (all verbs except `brief` and `helper`), S3, S10, S12 (its part)
**Blocked by:** None (can start immediately)

**What to build:** `scripts/inbox.sh`, the one writer of a work item's inbox
folder (`work/<item>/inbox/<id>.md`, tracked in git). Entry format and id
scheme are in spec S1. It resolves the workspace root through the git common
dir, so running it from a worktree writes to the main checkout's inbox.
Verbs: `add` (temp file inside `inbox/`, then `mv`; no lock), `list [--all]`
(oldest first), `done` / `decline` (owner closes an entry after acting on it:
appends a `done: #<n> — <text>` or `declined: …` line, moves it to
`inbox/done/`), `count`, and `--help`. Exit codes listed in the header comment
(agent-facing CLI contract, `docs/workspace-structure.md`). Temp files are
gitignored. Ships the first version of `docs/inbox.md` and its index pointers.

- [x] `scripts/tests/test-inbox.sh`: `add` writes one well-formed file
- [x] 20 parallel `add`s give 20 distinct files; two `add`s from one session in the same second get different ids
- [x] `done` moves the entry and `list` drops it; `list --all` still shows it
- [x] An entry with no `done`/`decline` is still listed by a second `list` (S3)
- [x] Run from a worktree, the entry lands in the main checkout's inbox
- [x] `git check-ignore` matches an `add` temp file name
- [x] `--help` exits 0 and names every verb; a test checks `docs/inbox.md` names every verb `--help` lists
- [x] `docs/inbox.md` exists (what the inbox is, each verb with an example, entry format and id); linked from `docs/README.md`; `scripts/inbox.sh` listed in `docs/workspace-structure.md`; `inbox/` listed in `docs/work-directory-conventions.md` "Required and optional files"
- [x] Test suite wired into `scripts/run-checks.sh` if the other suites are

## Comments

- s6: done. `add` hard-links the temp file to `<id>.md` (fails on an existing
  name, retries new hex) instead of `mv`, which would silently overwrite —
  still no lock. `INBOX_NOW` is a test-only seam. Exit codes 0/2/3/4.
  Left for later: `inbox/` in the work-directory tree of
  `docs/workspace-structure.md` (S12), owner-only `done` is advisory.
