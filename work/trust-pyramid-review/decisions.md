# Decisions — trust-pyramid-review

## 2026-12-22 — M59: where the secret-read guard matches

- Chosen: refuse a named command only at a position where a shell would run it
  (line start, after an operator, in `$(…)`, `sh -c "…"`, behind `env`, `xargs`, …).
- Rejected: refusing any command text that contains it. That blocks `grep` over
  the docs and commit messages naming the rule.
- Constraint: it stops a slip, not a bypass; a here-document line that starts
  with the command is refused too.
- Promote?: no

## 2026-12-22 — M59: one Copilot hook file for CLI and VS Code

- Chosen: `.github/hooks/secret-read-guard.json` answers with both deny forms.
- Rejected: a second entry in the VS Code config; Copilot reads both files, so
  the guard would run twice per call.
- Promote?: no

## 2026-12-22 — L152: the drift sweep also covers relative Markdown links

- Chosen: scan them. On the current tree the only misses among 164 links are
  filename placeholders in three READMEs, so it adds no noise.
- Rejected: leaving the sweep to backticked paths, which lets a dead link pass.
- Promote?: no

## 2026-12-22 — L153: nothing enforces the pull request template

- Chosen: the template file, plus a pointer from the "Verification evidence"
  convention that tells an agent writing the body itself to use its headings.
- Rejected: a CI check that the headings are filled in. It would pass on any
  text and block small PRs.
- Promote?: no

## 2026-12-22 — L154: the start gate runs `--fast --all`, not `--fast`

- Chosen: `run-checks.sh --fast --all`. The card says `--fast`, but without
  `--all` the script picks its tier from the unpushed changes, and with only
  handoff files unpushed (the usual state at a chain start) it runs almost nothing.
- Rejected: plain `--fast`, which would let a red tree through in that state; the
  full set, which takes several minutes and has suites that skip when detached.
- Cost: each supervisor start takes over a minute longer (81 s measured on this Mac
  with other suites running).
- Promote?: no

## 2026-12-22 — L154: a workspace without `run-checks.sh` still starts

- Chosen: start, and say the tree was not checked.
- Rejected: refusing. An adopter who removed the script could then never start a chain.
- Promote?: no
