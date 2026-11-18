# 02: Inbox script — add, list, and close entries

**Status:** ready-for-agent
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

- [ ] `scripts/tests/test-inbox.sh`: `add` writes one well-formed file
- [ ] 20 parallel `add`s give 20 distinct files; two `add`s from one session in the same second get different ids
- [ ] `done` moves the entry and `list` drops it; `list --all` still shows it
- [ ] An entry with no `done`/`decline` is still listed by a second `list` (S3)
- [ ] Run from a worktree, the entry lands in the main checkout's inbox
- [ ] `git check-ignore` matches an `add` temp file name
- [ ] `--help` exits 0 and names every verb; a test checks `docs/inbox.md` names every verb `--help` lists
- [ ] `docs/inbox.md` exists (what the inbox is, each verb with an example, entry format and id); linked from `docs/README.md`; `scripts/inbox.sh` listed in `docs/workspace-structure.md`; `inbox/` listed in `docs/work-directory-conventions.md` "Required and optional files"
- [ ] Test suite wired into `scripts/run-checks.sh` if the other suites are
