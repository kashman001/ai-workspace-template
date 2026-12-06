# PR #78 — Sourcery review triage (s21)

Fetch comments: `gh api repos/kashman001/ai-workspace-template/pulls/78/comments --jq '.[] | {id, path, line, body}'`.
Reply in each thread: `gh api repos/kashman001/ai-workspace-template/pulls/78/comments/<id>/replies -f body=...`.
Each finding was checked against the code in s21. Fix test-first, one commit per item or group,
push to `deliver/main-s21` (`git push origin main:refs/heads/deliver/main-s21`), then reply.

| # | id | Verdict | Fix |
|---|---|---|---|
| 1 High | 4816986817 | VALID. `setup-vscode-rules.py` is auto-approved (`.vscode/settings.json:46` + `copilot_allow_rules` picks up every executable in scripts/). An agent can add any rule to `.vscode/settings.json` and then copy it into User settings (machine-wide) with no prompt, which bypasses the s17 y/N decision. | Exclude the helper from both lists, the same way `copilot.sh` is excluded (`scripts/lib/copilot-rules.sh:14`, the VS Code reference block, and the sync test exemption in `test-copilot-wrapper.sh:50`). |
| 2 | 4816986825 | VALID. `git check-ignore --no-index` also reads `core.excludesFile` and `.git/info/exclude`, so a local-only rule satisfies setup.sh:54 and check-workspace-structure.sh:80. | Test against the repo's `.gitignore` only, e.g. copy it into a temp `git init` and run `git -c core.excludesFile=/dev/null check-ignore --no-index`. Nested .gitignores (`.opencode/`, `.superpowers/sdd/`) don't cover any required path. |
| 3 | 4816986828 | VALID. A rule doesn't untrack an already-tracked file. | Structure check: `git ls-files -ci --exclude-from=<required patterns>` → fail with `git rm --cached <path>` guidance. Today's repo has no such file (checked). Setup must not untrack anything on its own. |
| 4 | 4816986833 | VALID but narrow (ms window). | Unique temp file (`tempfile.mkstemp(dir=…)`). Before `os.replace`, re-read the file and abort if it changed since it was read. |
| 5 | 4816986836 | VALID. | Write to `os.path.realpath(path)` so a symlinked settings.json stays a symlink. |
| 6 | 4816986840 | VALID. | `shutil.copymode(original, tmp)` before replace (mkstemp gives 0600 when new). |
| 7 | 4816986845 | VALID — the standing rule says Windows = WSL; Remote-WSL uses the Windows-side User settings. | If `WSL_DISTRO_NAME` is set: `wslpath "$(cmd.exe /c echo %APPDATA%)"` → add `Code[/ - Insiders]/User/settings.json`. Test with stub `cmd.exe`/`wslpath` on PATH. Untestable live here, so say so. |
| 8 | 4816986850 | WRONG. Ubuntu `su` without `-l` keeps the environment: `docker run -e LOC=C.UTF-8 -e SUITES="a b" ubuntu:24.04 bash -c 'su ubuntu -s /bin/bash -c "echo \$LOC \$SUITES"'` prints `C.UTF-8 a b`; s21 Linux runs printed per-suite results. | Reply with that evidence; no change. |
| 9 | 4816986855 | VALID — a `*.txt` file gets CRLF on a Windows checkout; `sample` keeps the `\r`. | Add `scripts/lib/*.txt text eol=lf` to `.gitattributes` (and optionally strip `\r` in both readers). Test: the CRLF copy of the file still passes. |
| 10 | 4816986862 | VALID. A settings file with only comments → `json.loads("")`. | If `tokenize` returns no tokens, append `{}` and continue. Test case. |
| 11 | 4816986865 | VALID only for native-Windows Python (unsupported; WSL/Linux use UTF-8 under PEP 538/540). | Trivial anyway: read with `encoding="utf-8-sig"`, write `utf-8`. |
| 12 Low | 4816986871 | Check: `scripts/copilot.sh` missing from the `docs/workspace-structure.md` scripts tree. | Add it; regenerate the HTML (`scripts/build-guide-html.sh`). |

Suites: `scripts/tests/test-setup-vscode-rules.sh`, `test-copilot-wrapper.sh`,
`test-check-workspace-structure.sh`, `test-template-instantiation.sh` (T9), then the
full `scripts/run-checks.sh` + `scripts/linux-suites.sh` for the touched suites.
Backlog: record as new L-cards (L122+), resolved in the same pass.
