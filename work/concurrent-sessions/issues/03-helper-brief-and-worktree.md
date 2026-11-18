# 03: Helper brief and helper worktree

**Status:** ready-for-agent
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

- [ ] `inbox.sh brief x` output names `inbox.sh add`, `inbox.sh helper`, and the word "advisory" (test)
- [ ] `helper x` creates a worktree at the main checkout's `HEAD` (test, in a `git init` copy)
- [ ] A file written in the helper worktree does not appear in the main checkout
- [ ] `inbox.sh add` run inside the helper worktree lands in the main checkout's inbox
- [ ] A second `helper x` with a local change in the worktree keeps the change and says so
- [ ] `git check-ignore` matches `.worktrees/helper-x/`
- [ ] `register`'s `owner_live` and `supervised` messages name `inbox.sh brief`
- [ ] `docs/inbox.md` gains "Starting a helper" and the advisory/Gemini limits; `brief` and `helper` added to `--help`
