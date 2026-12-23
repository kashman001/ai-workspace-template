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
