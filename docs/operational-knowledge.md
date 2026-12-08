<!--
File: docs/operational-knowledge.md
Purpose: Distilled rules that prevent silent failures (shell, tooling, gotchas).
Fill in: accumulate hard-won operational knowledge as you encounter it.
See: docs/workspace-structure.md → "docs/ — Workspace Documentation"
-->

# Operational Knowledge

Gotchas and rules that prevent silent failures. Each entry: the symptom, the
cause, and the rule that avoids it. Add to this as you hit new ones.

Every entry carries a `**Last confirmed:** YYYY-MM-DD` line under its
heading: the date someone last checked the entry still holds. **Review age is
6 months** — an entry older than that is listed at `checkpoint` for a person to
re-confirm (bump the date), update, or retire. Nothing is auto-deleted. Before
adding an entry, classify it per `skills/checkpoint/SKILL.md` → "Classify
before you write" (ADD / UPDATE / SUPERSEDE / NOOP).
An entry may also carry an `**Enforced by:** <script or test>` line under its
`Last confirmed` line: a check that fails when the mistake recurs. The entry
still explains *why*; the check is the guard. A gotcha that recurs is the cue
to add one (same section → "Promote a repeat to a check").
Incident narratives — how a failure unfolded, not just the rule it left behind —
live in `docs/postmortems/` (see its README for the threshold and workflow).

## context-budget.sh — concurrent sessions clobber the registry (measure the wrong session)

**Last confirmed:** 2026-09-21

**Enforced by:** `scripts/tests/test-context-budget-registry.sh` (T1)

**Symptom:** `record`/`check` report far fewer tokens than the in-band hook
(e.g. 47K OK vs 128K WARN), citing another session's artifact. **Cause:** the
registry is one file per *runtime* (`.context-budget/session-claude.json`);
any concurrent same-runtime session in this workspace (including a
background agent) overwrites it at register, and non-register commands
prefer the registry over re-discovery. **Rule:** if another session may have
registered since yours did, pass your own transcript explicitly
(`--transcript "$HOME/.claude/projects/<slug>/<session-id>.jsonl"`), or
re-run `register` (it always re-discovers and `CLAUDE_CODE_SESSION_ID` pins
your own artifact). Root fix (session-keyed state) is designed in
`work/automatic-session-rollover/relaunch-analysis.md`.

## Claude Code — /context under-reports by ~10K until the first real message

**Last confirmed:** 2026-08-06

**Symptom:** `/context all` run as a fresh session's first action shows ~10K
fewer tokens (Messages ≈ 1K) than the same command after one "Hi" (Messages
≈ 11K), reading like a startup regression. **Cause:** the harness materializes
its listing attachments — deferred-tool roster, skill listing, MCP server
instructions, agent listing — *with the first real user message*, not at
session start; `/context` is a local command and doesn't trigger them.
**Rule:** treat post-first-message numbers as the session's true floor
(~44.7K on this machine, 2026-08-06); `scripts/context-budget.sh` measures
from the transcript artifact, which includes the materialized attachments,
so its numbers are the trustworthy ones — WARN/STOP sit ~10K closer than a
pre-message `/context` suggests.

## Claude Code — the session transcript path can be re-keyed mid-session

**Last confirmed:** 2026-08-27

**Enforced by:** `scripts/tests/test-context-budget-registry.sh` (M16a–f)

Claude Code stores the live transcript under `~/.claude/projects/<cwd-slug>/<session-id>.jsonl`,
keyed by the session's cwd. `EnterWorktree` changes the cwd, so the transcript
**moves** to `…-experiments-ai-workspace-template--claude-worktrees-<name>/`.
Consequences (observed 2026-08-05, session 7):

- A `context-budget.sh register` done before entering the worktree stores an
  artifact path that goes stale; resolve-self finds the file missing and falls
  back to discovery in the *old* project dir — which returns the **newest other
  session's** artifact (a predecessor's 148K WARN was misattributed to a fresh
  45K session).
- Mitigation: after `EnterWorktree`, re-run `register`, or pass `--transcript`
  with the worktree-keyed path explicitly. Before acting on any surprising
  WARN/STOP, confirm the artifact is yours: `grep` it for a string unique to
  the current conversation.
- **Recurred 2026-08-21.** The failure is silent, not loud: `record` from the
  worktree did **not** error — it printed a perfectly plausible
  `tokens=135245 status=WARN` for a *different* session's artifact, 4.5K above
  this session's true 130755. A number that looks right is the whole hazard.
  Always read the `artifact=` field in the output and check the slug matches
  your cwd before believing the token count.
- **`EnterWorktree` is not the only trigger (2026-08-27, third strike).** A
  `SessionStart:fork` re-keys it too: mid-session the hook fired with a *new*
  artifact path while the registration still named the old one. Here `record`
  self-healed — resolve-self found the new artifact and kept measuring — so
  nothing broke, and the healing is exactly what made it invisible. The rule
  generalizes past worktrees: **the artifact path is not stable for the life of
  a session.** Never cache it; read `artifact=` out of every `record` and
  confirm the slug before acting on the number.

## Claude Code — a `cd` into a worktree inside a Bash call moves the harness cwd

**Last confirmed:** 2026-09-18

From the primary (non-isolated) session, `cd /path/.claude/worktrees/<x> && …`
in a Bash tool call leaves the harness working directory in that worktree for
every later call (the tool reports "Primary working directory: … (was …)" and
starts treating the session as worktree-isolated). Bit sessions 12 and 13 of
`template-improvement-review`. Use `git -C <worktree>` and absolute paths; if
a `cd` is unavoidable, run a bare `cd <main-root>` as the next call.

## Claude Code — worktree-isolated Bash guard refuses compound commands

**Last confirmed:** 2026-08-09

In a worktree-isolated session (background jobs after `EnterWorktree`), the
Bash permission guard rejects compound commands — `for`-loops, `;`-chains
with redirects, unquoted globs — even when they only run tests, with "too
complex to verify that it stays inside the worktree". Hit in sessions 18
and 19 (e.g. `for t in scripts/tests/test-*.sh; do …; done`). Mitigation:
one plain command per Bash call; iterate by issuing separate calls instead
of shell loops. Also refused (usage-scenarios sessions 4–5): `git -C
<other-checkout>` redirects, `cd "$PWD" && perl -pi`, and `;`-chains
ending in `>/dev/null` — prefer the Edit tool for file rewrites and drop
output redirects; merging to main from a worktree-isolated background
session requires `ExitWorktree(keep)` first (the guard blocks any git
aimed at the shared checkout).

## Agent workflow — bound your background poll loops

**Last confirmed:** 2026-06-24

- **Symptom:** `run_in_background` poll loops never exit and pile up as zombie
  shells, hammering an API every few seconds.
- **Cause:** a condition like `until [ "$(... build .commit)" = "$HEAD" ]` can
  never match after rapid successive pushes / force-rebuilds — the service
  advances its "latest" past the commit the loop was launched to wait for.
- **Rule:** wait on a **terminal status** (`built|errored`, `success|failure`)
  with a **hard iteration cap** (`for i in $(seq 1 40); … case $st in built|errored) break;; esac`),
  not on equality to a moving target. Every backgrounded waiter must be able to
  self-terminate.

## GitHub Pages — "Page build failed" is often transient

**Last confirmed:** 2026-07-23

- **Symptom:** a Pages build shows `status: errored` / "Page build failed.",
  and the newly-added pages 404 while previously-built pages still serve.
- **Cause:** the "deploy from branch" build pipeline is intermittently flaky;
  identical content builds fine on retry (observed across several commits here).
- **Rule:** don't assume bad content. Verify the files locally first, then
  retrigger: `gh api -X POST repos/<owner>/<repo>/pages/builds`, and re-check
  with a bounded waiter (see above). `.nojekyll` is already in `docs/` so files
  serve as-is — a failure is the pipeline, not Jekyll.

## Gemini CLI on this machine — auth is the blocker, not the wiring

**Last confirmed:** 2026-07-23

(2026-07-23) Findings from trying to run `gemini` headlessly for the
context-budget telemetry verification:

- **`oauth-personal` (Login with Google) is dead** on gemini-cli 0.46: login
  succeeds, then `IneligibleTierError: This client is no longer supported for
  Gemini Code Assist for individuals` (Google says migrate to Antigravity).
  Don't retry this path; a `GEMINI_API_KEY` (AI Studio) is the practical route.
- **Vertex via ADC 403s**: `GOOGLE_GENAI_USE_VERTEXAI=true` with the default
  gcloud project (`quran-hifdh-tracker-497421`) fails — Vertex API not
  enabled/permitted. Don't enable cloud APIs just for this.
- Headless runs in an untrusted dir need `GEMINI_CLI_TRUST_WORKSPACE=true`.
- First-ever run asks `Opening authentication page… [Y/n]` on stdin — a
  backgrounded/`!` command hangs there. Pre-feed it: `printf 'Y\n' | gemini -p …`.

## Diff Review Workflow

**Last confirmed:** 2026-09-11

Open a commit (or commit range) for review as a directory diff with
`scripts/diff-review.sh`. It wraps `git difftool --dir-diff` with the flags
that keep symlinked files from rendering as "missing" in Beyond Compare:

```bash
scripts/diff-review.sh -r repos/<repo> <sha>             # one commit in Beyond Compare
scripts/diff-review.sh -r repos/<repo> <tip> <first>~1   # a multi-commit range
scripts/diff-review.sh -t vscode -r repos/<repo> <sha>   # VS Code per-file fallback
scripts/diff-review.sh -w -- <path> [<path>...]          # UNCOMMITTED changes vs HEAD (scoped)
```

Two flags are load-bearing; the script always applies them:

- **`--no-symlinks`**: when a compared commit equals the working tree, git
  populates that side with symlinks; Beyond Compare doesn't follow them, so
  files render as missing / panes misalign. The flag forces real file copies.
- **Blocking launcher (macOS)**: `bcompare` returns immediately and git deletes
  its temp dirs before Beyond Compare reads them (empty panes); the blocking
  `bcomp` launcher avoids this. The script auto-detects the blocking binary.

Select the tool with `-t`: `bc` (Beyond Compare, default), `code` (VS Code +
Compare Folders extension tree), or `vscode` (VS Code built-in per-file diff).
The script fast-fails on a bad SHA before opening any GUI.

Beyond Compare binary/path facts (this Mac): the app is
`/Applications/Beyond Compare.app`; the real CLIs are
`…/Contents/MacOS/bcomp` (the blocking helper git wants) and
`…/Contents/MacOS/BCompare`. The `/usr/local/bin/bcomp`/`bcompare` symlinks
are **not** installed and `/usr/local/bin` needs root, so bare
`bcomp`/`bcompare` don't resolve in the shell (add via `sudo ln -sf …` or
BC → *Install Command Line Tools*). Git's global `difftool.bc.path`/
`mergetool.bc.path` point straight at the app-bundle `bcomp`, so
`git difftool -t bc` resolves the tool — but that fixes the path, **not** the
symlink/temp-dir races above; still prefer `diff-review.sh` for commit-range
review.

## Codex CLI on this machine — model availability changes; probe before overriding

**Last confirmed:** 2026-11-17

`~/.codex/config.toml` pins `gpt-5.6-terra`. On 2026-08-06 the account could
not use it (bare `codex exec` failed at model resolution); on 2026-11-17 the
default works and `-m gpt-5.5` is the one refused ("not supported when using
Codex with a ChatGPT account"). Probe with a one-line `codex exec --sandbox
read-only "Reply with your model name."` before choosing an override.

## Copilot CLI on this machine — the listed models are not the usable ones

**Last confirmed:** 2026-11-17

`copilot help config` lists models the account cannot use (`gpt-6.1-sol`,
`gemini-4-argon`, `gemini-4-carbon`, ...): `copilot -p … --model <m>` then exits
1 with `Model "<m>" is not available`. Usable on 2026-11-17: `gpt-6.1-terra`,
`gemini-3.8-flash` (the newest Google model reachable here, since Gemini CLI's
Google login is dead — see the Gemini entry). Probe each model with a short
prompt first. Read-only review runs: `--deny-tool write` plus `--allow-tool
'shell(cat:*)'` etc. for read commands.

## opencode run — rewrites .opencode/opencode.json as a side effect

**Last confirmed:** 2026-08-06

Any `opencode run` appends a `"$schema": "https://opencode.ai/config.json"`
line to `.opencode/opencode.json`. Harmless but dirties the working tree —
don't commit it accidentally, and don't be surprised when it reappears after
each run.

## claude-in-chrome — cannot open file:// URLs

**Last confirmed:** 2026-08-06

The Chrome extension refuses `file://` navigation ("browser-internal or
unparseable URL"). To preview a local HTML file in a browser-automation
session, serve it first: `python3 -m http.server <port> --bind 127.0.0.1`
from the file's directory, then navigate to `http://127.0.0.1:<port>/…`.
Kill the server when done (it's a background task otherwise).

## Worktree-isolated sessions vs. the main checkout — runtime state diverges

**Last confirmed:** 2026-09-21

> **Superseded by fix (2026-08-06, session 19, issue 05):** coordination
> scripts now anchor `WORKSPACE_ROOT` to the repository (`git rev-parse
> --git-common-dir`), so registry/locks/ledger written from a worktree land
> in the main checkout, and `launch-next-session.sh` invoked from a worktree
> syncs the main checkout and launches from it. See
> `docs/context-budget.md` → "Worktrees". The first bullet below still
> applies to *tracked* files (scripts, hooks): ship, then pull.

Background/worktree sessions push tracked work to `origin/main` while the
MAIN checkout stays behind and holds all machine-local runtime state
(`.context-budget/` registry, `work/*/session-state.json` records, ledger,
live `.claude/settings.json` references). Two consequences,
both hit twice (sessions 15 and 16):

- Anything the user's live session executes (statusline script, hooks) only
  updates after `git pull --ff-only` in the main checkout — ship, then have
  the user pull.
- Never auto-relaunch a rollover successor from inside a worktree: its
  registry/locks are worktree-local and die with it. Launch the successor
  from the main checkout after pulling. *(Retired by the fix above.)*

## Local-only work items vanish in worktrees — share them in, don't copy back

**Last confirmed:** 2026-09-10

A `work/<item>/` ignored via `.gitignore` or `.git/info/exclude` is not in
the index, so `git worktree add` never materializes it. Claude Code's
background sessions, `EnterWorktree`, and `Agent(isolation: worktree)` all
work in `.claude/worktrees/<name>/`, so the item is simply missing there, and
whatever the session writes under `work/<item>/` in the worktree is removed
with it — a worktree whose only changes are ignored files even counts as
"unchanged" and is auto-cleaned. The `learn-agentic-workflows` item paid
this with a manual `cp` per session (backlog L45).

- There is no repo-owned "guard" to exempt the directory from: the redirect is
  the runtime's isolation. The fix is `scripts/link-local-work.sh`, which
  symlinks each ignored item from the main checkout into the worktree;
  Write/Edit tools write through a symlinked *directory* fine (only a
  symlinked *file* is refused). It runs unthrottled from the shared hook lib
  (every runtime's per-tool hook) and from `context-budget.sh register`, so
  the first write in a worktree can't race the link.
- A `work/<item>/` pattern with a trailing slash matches directories only, so
  the symlink would show as `??` in the worktree and a blanket `git add -A`
  there would commit it. The script registers the exact path (no slash) in
  the shared `.git/info/exclude` after linking — expect that line to appear.
- Copy-back at worktree exit was rejected: nothing repo-owned runs at
  `ExitWorktree(remove)` or at the auto-clean, so it loses exactly the case
  that hurts. A pre-existing real copy in a worktree (an old manual `cp`) is
  left alone; delete it to get the link.
- Probed live (2026-09-10) with `Agent(isolation: worktree)`: the link, the
  write-through, and the exclude line all appeared, and the worktree was
  auto-cleaned as "unchanged" while the write survived in the real dir. The
  worktree's branch (cut from `origin/main`) did not even contain the script:
  hooks run the *main checkout's* copy (`CLAUDE_PROJECT_DIR` in the hook
  wiring, and the lib's root resolver walks to the git common dir), so the fix
  holds in worktrees cut from a base that predates it.

## Ledger headings break silently — verify the count, and check the archive after prep

**Last confirmed:** 2026-10-08

**Enforced by:** `scripts/check-ledger.py` (headings inside the purpose comment, ordering, archive first line)

Two separate ledger-integrity failures inside one session (2026-08-22), both of
which passed a "looks fine" glance:

1. **A patch script spliced a whole block into the file's own comment header.**
   The script asserted its *content* but anchored its *insertion point* on
   `text.index("# Session Handoff")` — which matched the copy of that string
   inside `handoff.md`'s PURPOSE comment (`TOP. Each "# Session Handoff" block
   records…`), not the first real heading. `check-ledger.py` still printed
   **"all ledgers well-formed"**; what exposed it was the count line reading
   *"17 blocks, newest is session 79"* when 18/80 was expected.
2. **`scripts/rollover-prep.sh` emitted a bare `# Session Handoff` line** at
   line 1 of `handoff-archive.md` when it rotated blocks out. That one the gate
   *did* catch: `handoff-archive.md:1 not a well-formed session block heading`,
   exit 1. (The script was removed in `d4fb3b6`; the rolling-over agent now
   moves old blocks to the archive itself, per `skills/session-rollover/SKILL.md`.)

**Rules that follow:**

- **Read `check-ledger.py`'s count line, not its verdict.** The verdict cannot
  see a heading swallowed by a comment or a surrounding block; the count can.
  Run it with `> file 2>&1; echo $?` — piping through `tail` masks the exit code.
- **A patch script must assert its insertion point as strictly as its content.**
  Anchor on a line-anchored pattern (`^# Session Handoff — <n>`), never a bare
  substring that also appears in prose or comments.
- **Check the archive after any rotation.** Whoever moves blocks into
  `handoff-archive.md` — once the script, now the agent by hand — can leave a
  bad first line. Verify it is a real numbered heading before committing the
  rollover.

**Related:** `skills/session-rollover/SKILL.md` → Verification; the standing fix
suggestion is to have `check-ledger.py` assert the block numbers form an
unbroken descending run, which would have caught failure 1 immediately.

## Workspace scripts — `die` is `exit`, so `|| true` cannot catch it

**Last confirmed:** 2026-08-27

Every script here defines a `die` that calls `exit` — usually
`die() { echo "error: $*" >&2; exit 3; }` (`scripts/context-budget.sh`,
`scripts/launch-next-session.sh`); `scripts/inbox.sh`'s takes the exit code as
its first argument. Calling a
helper that may `die` and guarding it with `|| true` **does not work** — `exit`
terminates the shell, and `||` only sees non-zero *returns*, never an exit.

```sh
resolve_session 2>/dev/null || true      # WRONG — a die() inside still exits 3
```

This matters for any helper whose failure should be tolerable. `resolve_session`
in `context-budget.sh` dies on an undetectable runtime or a missing artifact,
which is fatal for a caller that only wanted the session id as decoration.

Run it in a **subshell**, where the `exit` is contained:

```sh
ident="$( (resolve_session >/dev/null 2>&1 && printf '%s|%s' "$RUNTIME" "$SESSION_ID") 2>/dev/null )" || true
```

Caught 2026-08-25 while writing the session-numbering plan's provenance-sidecar
snippet: the guard would have failed the counter sync — the part that matters —
because identity lookup, the decoration, could not resolve a runtime.

## `test-turn-end-exit.sh` needs a controlling terminal — detached it skips

**Last confirmed:** 2026-08-27

The suite drives the real turn-end exit path, so it uses `script(1)` to
allocate a pty. Run **detached** — `nohup`, a background job harness, anything
whose stdio is a socket — `script` cannot allocate one:

```
script: tcgetattr/ioctl: Operation not supported on socket
```

**Until 2026-08-27 the suite reported that as `passed=3 failed=2`.** Two of
those failures were false and looked exactly like a regression in the exit
mechanism; worse, two *other* assertions passed **vacuously** — they assert the
absence of a string, and the string is absent when nothing ran at all. So the
detached run was wrong in both directions at once. It now probes for a usable
pty up front and skips T1/T2 loudly instead:

```
passed=1 failed=0 skipped=4
SKIPPED 4 assertion(s): no controlling terminal — script: tcgetattr/ioctl: ...
Re-run this suite in the foreground for full coverage.
```

Attached it is still `passed=5 failed=0` with the summary line unchanged, so a
full-coverage run stays recognisable at a glance. Exit status is 0 when the only
shortfall is skips — a skip is not a failure — but `skipped=` in the summary
means the run did **not** cover the exit mechanism.

**Rules:**

- **A red suite in a batch runner is not automatically a red suite.** Before
  chasing a failure a batch script reported, re-run that one suite in the
  foreground. It is cheap, and it is the difference between a finding and a
  ghost.
- **Probe for the missing capability; do not infer it from `[ -t 0 ]`.** stdin
  is not a tty in plenty of contexts where `script` works fine — this suite
  passes 5/0 inside a background job whose stdin is a pipe. The check runs
  `script` against a no-op and reads the result, because a false skip hides a
  real bug exactly as well as a false failure invents one.
- When a full-gate run is scripted, expect `skipped=` on this suite and say so
  in whatever you hand the reader, so the next person does not re-derive it.

Every other suite in the same batch reported correctly, so the signature
identifies this suite, not the runner.

## A fork leaves the work-item lock naming the pre-fork session id

**Last confirmed:** 2026-09-21

> **Retired (Stage 4, TADR-0010):** the lock is gone. The record
> (`work/<project>/session-state.json`) names the owner, liveness is the
> owner's process id, and a forked session simply runs
> `register --project <project>` (it adopts the slot when the old process is
> gone, `--takeover` when it is not). Kept for the attach-session history.

`work/<project>/.active-session` was written once, at `register`. A
`SessionStart:fork` re-keys the session (see the transcript section above) and
`record` self-heals onto the new id — but **the lock does not**. It goes on
naming the pre-fork id for the rest of the work item.

Two consequences, and only one of them is a bug:

- **`attach-session.sh` printed a dead id.** The lock is its *first* resolution
  step, so it short-circuited past the step that matches the launcher's
  `-n "<project> #<N>"` naming — the one step that would have found the live
  session. Observed 2026-08-27: `role=primary live=yes locked=yes` and a
  `claude --resume <pre-fork-id>` for a session that was no longer the live
  transcript. Fixed the same day: the script now follows the fork, identifying
  it as the `claude agents --json` entry sharing the locked session's exact
  `name` with a strictly later `startedAt`.
- **A successor contending for the lock is refused as `auxiliary`.** This one is
  *not* a bug. The lock's liveness test is the holder's artifact age against
  `CONTEXT_LOCK_STALE_SECS` (default 10800), and just after a fork the holder
  genuinely was writing moments ago. When you know the holder has finished, take
  the lock deliberately rather than waiting three hours:

  ```
  scripts/context-budget.sh register --project <project> --takeover
  ```

  It stamps the old holder `superseded` and returns `role=primary`. Reach for it
  when the holder's transcript has stopped growing **and** its `claude agents
  --json` state is `done`. Do *not* reach for it because a session reads
  `blocked` — that means waiting on a human, and the human is coming back.

## `git -c credential.helper=...` APPENDS — a background push still hangs

**Last confirmed:** 2026-08-27

The recipe commonly carried for background (non-interactive) pushes is

```sh
git -c 'credential.helper=!gh auth git-credential' push
```

and on 2026-08-27 it **hung until killed**, twice, in a background job whose
`gh auth token` and `gh api user` both worked fine and whose `git ls-remote`
(unauthenticated) succeeded. The push was the only thing that blocked.

`credential.helper` is a **multi-valued** config key. `-c` *adds* to the list,
it does not replace it. A typical macOS `~/.gitconfig` sets two helpers —
`osxkeychain` and `git-credential-manager` — and git tries them **in order**,
so the keychain helper runs first and blocks forever waiting on a GUI/tty
prompt that a background job can never answer. The `gh` helper at the end of
the list is never reached.

Reset the list with an empty value first, then add the one you want:

```sh
git -c credential.helper= \
    -c 'credential.helper=!f() { echo username=x-access-token; echo "password=$(gh auth token)"; }; f' \
    push -u origin <branch>
```

The empty `-c credential.helper=` is what clears the inherited helpers; without
it the rest is decoration. Same fix applies to `pull` and `fetch` against a
private remote.

**Rules:**

- A hang is not a credential *failure*. `gh auth status` looking healthy tells
  you nothing about which helper git will reach first — check
  `git config --get-all --global credential.helper` and read it as an ordered
  list.
- Diagnose by narrowing to the authenticated operation. `ls-remote` on a public
  repo succeeds without credentials, so it proves the network and proves
  nothing about auth; the first command that actually hangs is the signal.

## A clean auto-merge is not a correct merge — watch derived counts

**Last confirmed:** 2026-09-21

**Symptom.** A conflicted merge is resolved, every conflict marker is gone, the
file parses, and the result is still wrong — in a place git never flagged.

**Cause.** Git conflicts on *textual disagreement*, not on *semantic staleness*.
When both branches independently changed the same derived value to the **same**
number by different routes, git sees agreement and auto-merges silently. The
merged tree then contains both routes, so the shared value is now wrong.

Concretely (merging a long-lived branch back into `main`, 2026-08-27): two
branches each appended one row to a changelog table and each bumped a
"Resolved: 67" scorecard card from 66 to 67. The appended rows conflicted and
were resolved by keeping both — correct. The card did **not** conflict, because
both sides said 67. The merged page listed 68 resolved findings under a header
claiming 67. The conflict markers pointed at the half that was easy; the silent
half was the one that ended up wrong.

**Rules:**

- After resolving an **append-vs-append** conflict (both sides added to a list,
  table, or log), immediately ask what *counts, totals, dates, or "last updated"
  fields* are derived from that list, and re-derive them. They are the class git
  cannot flag.
- Read the non-conflicting part of the merge diff too. `git diff HEAD...MERGE_HEAD`
  after resolution shows what was auto-merged; the conflict markers only show
  what was not.
- Same trap in any generated summary: a scorecard, a row count, a table of
  contents, a "N findings" line, a version bump both sides made identically.

## Session scripts resolve their root through the repository — a worktree run drives the main checkout

**Last confirmed:** 2026-09-21

Every session script (`context-budget.sh`, `launch-next-session.sh`,
`session-loop.sh`, `fleet.sh`, the hooks) resolves `WORKSPACE_ROOT` through
`git rev-parse --git-common-dir`, by design (TADR-0006): a worktree converges on
the main checkout's `.context-budget/` and `work/<item>/session-state.json`.
The sharp edge: a supervisor or launcher started **from a worktree** for a
"live-ish" try-out is not sandboxed — it stages, launches and records against
the MAIN checkout's work items. The suites already run against temp
directories; for anything live, `git clone` the branch into a scratch
directory and run there (phase 7 of `template-improvement-review` did exactly
that), never the worktree and never the main checkout.

## Supervised sessions' tool shells inherit `TF_SESSION_LOOP=1` — a hand `--emit` from a sub-agent is refused `no_supervisor`

**Last confirmed:** 2026-09-21

`session-loop.sh` exports `TF_SESSION_LOOP=1` and `TF_SESSION_LOOP_PROJECT=<p>`
to its child session, and every tool shell inside that session — including a
sub-agent's — inherits them. A sub-agent that runs `launch-next-session.sh
<other-item> --emit` by hand (a probe, a test) is therefore refused
`no_supervisor`: the launcher reads "started by a supervisor" from the env and
finds no live supervisor for that item. Correct for the chain, surprising from
inside it. The probe lib and the stub-twin suite `unset TF_SESSION_LOOP
TF_SESSION_LOOP_PROJECT TF_SESSION_PROJECT TF_SESSION_SEQ` first; do the same
in any ad-hoc run.

## `plan.sh verify` exports `WORKSPACE_ROOT` — a sandbox-building suite must unset it

**Last confirmed:** 2026-10-18

`plan.sh verify` runs a node's `check` with `WORKSPACE_ROOT` exported (so the
check can name repo paths), and the hooks honour an inherited `WORKSPACE_ROOT`
over their own resolution. A suite that builds a sandbox workspace and runs
hooks in it therefore passes from `run-checks.sh` but goes red under `plan.sh
verify`: the hooks write to the real checkout, not the sandbox
(`test-probe-twins.sh` T3d/T3e did). Unset `WORKSPACE_ROOT` alongside the
`TF_SESSION_*` variables at the top of any such suite.

## Shell scripts and tests — BSD-only idioms pass on macOS and break on Linux CI

**Last confirmed:** 2026-12-08

The `checks` CI job runs on ubuntu (GNU tools); a macOS run is not proof. Three
traps that pass on a Mac and fail or no-op on Linux:

- **`sed -i ''`** is BSD syntax. GNU sed reads `''` as the script and the real
  script as a filename, so the edit silently does nothing. Use
  `sed -i.bak … && rm -f file.bak`, or edit through a temp file
  (`sedi()` in `scripts/tests/test-plan.sh`).
- **`stat -f %m f || stat -c %Y f`** — with the space, GNU `stat -f` prints a
  filesystem-info block to stdout *and then* fails, so the fallback runs too and
  the "mtime" is that block plus a number. Write it without the space
  (`stat -f%m`): GNU then rejects the option cleanly with no output.
- **A test that passes only inside a Claude session.** `context-budget.sh`
  records a pid only when a `claude` ancestor exists, so owner-liveness differs
  between a Claude-hosted run and CI. Seed or `--takeover` the owner; never rely
  on which side of that the run lands.
- **Ubuntu 26.04 ships uutils (Rust) coreutils, not GNU.** uutils `mkdir`
  0.10.0 reports success when it loses a create race (exists-check → mkdir(2)
  → EEXIST but `is_dir` ⇒ exit 0), so a `mkdir` lock grants twice
  (work/session-lib-lock-race). GNU tools are still there as `gnu<name>`.
  Reproduce Linux-only failures locally in `docker run ubuntu:26.04` (start
  Docker Desktop with `open -a Docker`; image needs `apt-get install jq procps`).

Reproduce CI locally in a container that mirrors the runner. Since L111
(2026-12-06) the scripts no longer need `USER` or a UTF-8 locale: the
ledger regex is `(—|-)`, not the byte-locale-unsafe bracket `[—-]`, and
`USER` falls back to `id -un`. Keep the env below to mirror CI anyway; a
bare-container run of every suite under both locales is
`scripts/linux-suites.sh <C.UTF-8|POSIX> [test-file ...]` (non-root, tracked
files only — `git add` a new file first; exit 1 if any suite failed).
**Run suites as a non-root user** (`su ubuntu` in `ubuntu:24.04`): as root,
`kill -0 1` succeeds and read-only dirs are writable, so registry T20g and
inbox I3r/I3s fail for the container, not the code (s19). But `su` as the
last command of `bash -c` is exec'd as PID 1, and it never reaps orphans: a
killed orphan stays a zombie and `kill -0` still calls it alive. That is why
`test-session-loop-vscode.sh` A28a/b fail in `linux-suites.sh` and pass in CI
(L133; `docker run --init` puts a reaping init at PID 1). Install `rsync`
too (`sync-vendored-skills.sh`; absent on slim images). Any `[…]` bracket
holding a multi-byte character (`—`, `├`) breaks under `LC_ALL=C`; use
alternation `(a|b)` (L111, L112).
`docker run --rm -e USER=runner -e LANG=C.UTF-8 -v "$PWD":/src:ro ubuntu:24.04 bash -c 'apt-get update -qq && apt-get install -y -qq jq git python3 procps >/dev/null && cp -a /src /w && cd /w && bash scripts/tests/<suite>'`.

Caught 2026-10-08: the first `checks` run (37884567606) failed `test-plan.sh`,
`test-session-loop.sh`, and `test-context-budget-registry.sh` on these.

## `origin/main` is protected — deliver local main through a PR

**Last confirmed:** 2026-12-05

`git push origin main` is refused (`push declined due to repository rule
violations`): the ruleset on `main` requires a pull request and passing
status checks, and blocks force-push and deletion
(`gh api repos/<owner>/<repo>/rules/branches/main --jq '.[].type'`). To ship
local main, push it to a branch (`git push origin main:refs/heads/deliver/<name>`)
and open a PR with `gh pr create --base main --head deliver/<name>` (the
checkout stays on `main`, so without `--head` it targets the wrong branch);
after it merges, `git pull --ff-only` (or merge) in the main
checkout before the next delivery.

## zsh: a shell variable named `path` wipes `PATH`

**Last confirmed:** 2026-12-05

The agent Bash tool runs zsh on macOS. In zsh, lowercase `path` is an array
tied to `PATH`, so `path=$(...)` inside a loop replaces the command search
path and every later command fails with `command not found` (seen:
`for id in ...; do path=$(gh api ...); ...` → `command not found: gh`). Use
another name (`f`, `file`). Same tie for `cdpath`, `fpath`, `manpath`;
`status` is read-only in zsh (assignment errors). Bash scripts (`#!/usr/bin/env bash`) are unaffected.

## macOS `ssh` hangs at publickey: the system SSH agent is stuck — skip it with `IdentityAgent none`

**Last confirmed:** 2026-12-07

Symptom: `ssh host` (and `rex hosts add ssh://…`) sits on a blinking cursor right
after the host-key prompt; `ssh -v` stops at `Next authentication method:
publickey`; `ssh-add -l` itself hangs (`timeout 5 ssh-add -l` exits 124). The
agent behind `$SSH_AUTH_SOCK` (`/var/run/com.apple.launchd.*/Listeners`) is
stuck and `ssh` asks it before trying anything else. Rex cannot answer a
password prompt, so key login is required.

Rule: don't wait on the agent. Make a dedicated key (`ssh-keygen -t ed25519`,
`ssh-copy-id`) and name it in `~/.ssh/config` with `IdentityFile` plus
`IdentityAgent none` (global `AddKeysToAgent no` / `IdentitiesOnly yes` also
worked); `ssh -v` then shows `Offering public key: … explicit`. Reach a host by a
stable name (a Tailscale name, or a `Host` alias with `HostKeyAlias`) rather than
`.local`, which resolved to an IPv6 link-local address. This bypasses the agent;
it does not repair it, and `ssh-add -l` still hangs. Tools that ask the agent
directly can still stall: try `launchctl kickstart -k gui/$(id -u)/com.openssh.ssh-agent`
or log out and back in.

## macOS: a folder opened by a wrong-case path silently loses VS Code agent-host hooks

**Last confirmed:** 2026-12-07

Symptom: a Copilot chat in VS Code (seen in `code serve-web`) runs, but no
`.github/hooks` command fires; the session log has `hook.start`/`hook.end`
pairs 0–5 ms apart, and agenthost.log (Trace) says `BUG: customization … is
outside discovered directories`. Cause: the folder was opened as
`/Users/<you>/developer/…` while the disk says `Developer`. APFS accepts both
paths, but VS Code's agent host compares them as case-sensitive strings and
discards the hooks. Bash's built-in `pwd` and `pwd -P` keep the case you typed;
only the external `pwd -P` (`env pwd -P`, `/bin/realpath`) returns the on-disk
case. Rule: build any folder path handed to VS Code with `env pwd -P`
(`scripts/remote-ide.sh` does). Evidence: `work/ide-supervised-sessions/feasibility.md` P16.
