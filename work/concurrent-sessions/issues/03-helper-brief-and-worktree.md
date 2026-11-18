# 03: Helper brief and helper worktree

**Status:** done
**Spec:** S6, S11, S12 (its part)
**Blocked by:** 01 (its refusal message points to the brief), 02 (the script exists)

**What to build:** Two `inbox.sh` verbs that let a person start a helper safely
on any runtime. `brief <item>` prints one fixed text, kept in one place, with
the rules in spec S6 — including that they are **advisory**, and the Gemini
limit (no Gemini helper next to a Gemini owner). `helper <item>` creates a git
worktree at `.worktrees/helper-<item>/`, detached at the main checkout's
current `HEAD`, and prints its path and the brief; if the worktree exists and
is clean it moves to the current `HEAD`, if it has local changes it is left
alone and the command says so. `.worktrees/` is gitignored. `register`'s
`owner_live` note and the `supervised` refusal from 01 point to the brief;
`CONTEXT.md` gets a one-line pointer.

- [x] `inbox.sh brief x` output names `inbox.sh add`, `inbox.sh helper`, and the word "advisory" (test)
- [x] `helper x` creates a worktree at the main checkout's `HEAD` (test, in a `git init` copy)
- [x] A file written in the helper worktree does not appear in the main checkout
- [x] `inbox.sh add` run inside the helper worktree lands in the main checkout's inbox
- [x] A second `helper x` with a local change in the worktree keeps the change and says so
- [x] `git check-ignore` matches `.worktrees/helper-x/`
- [x] `register`'s `owner_live` and `supervised` messages name `inbox.sh brief`
- [x] `docs/inbox.md` gains "Starting a helper" and the advisory/Gemini limits; `brief` and `helper` added to `--help`

## Comments

- s6: done. `brief`/`helper` accept the item as a plain argument or
  `--project`. Untracked files count as local changes (worktree not moved).
  `helper` exits 4 if `.worktrees/helper-<item>` exists but is not a
  worktree, and prunes stale worktrees first. Also added `inbox/` to the
  `work/` tree in `docs/workspace-structure.md` (S12, left over from 02).
