# Research — the helper role and the per-item inbox

Work item: `work/concurrent-sessions/`. Drafted 2026-11-15 (session 2 dispatch).
Line numbers were re-read in the current files on that date.

## Summary

- One loop per work item stays the rule. Anyone else looking at that item is a
  **helper**: it may read anything and may write to one file only, `work/<item>/inbox.md`.
- Helpers add short entries (a steer, a review finding, a note) through a small
  script. Nobody rewrites the file; the loop marks an entry done by adding a line.
- The loop's next session sees the entries at start. Two hooks for that already reach
  every runtime: the bootstrap prompt, and the `register` call each session runs first.
- A steer added mid-session waits for the next session. Showing it sooner is possible
  on some runtimes but is left out of the first build.
- Main risk found: a helper that runs `register --project` while the loop is between
  sessions takes the empty slot and stops the loop. The first build must close that gap.
- The guard: tell the helper the rule, close the `register` gap, and add one Claude
  Code hook that refuses edits to owner files. Plan-state and other-runtime guards come later.

## Decided constraints (not re-opened here)

From `decisions.md` (three 2026-11-15 notes):

1. At most one session loop per work item. Parallel streams become separate work
   items or isolated subagents.
2. Helper sessions exist to (a) watch and steer a running loop and (c) review its
   output. One role: read anything, write only to one per-item inbox file. The loop's
   next session reads the inbox at start. Helpers never write `next-session.md`,
   `handoff.md`, `session-state.json` or plan state.
3. A loop's plan stays optional; `session-loop.sh` is not changed for that.

So this is no longer a go / no-go on several owners per item. That answer is already
**no-go**, for the reasons in decision note 1. This document designs the helper role
and the inbox. README success criterion 1 asks for the one-owner parts, so they are
covered next: each part, and what the helper rule needs from it.

## The use case

The user runs loops overnight without watching them. Later they want to look at a
loop, change its direction, or review what it did, without stopping it. Today the
only way to steer is to edit `next-session.md`, and every rollover replaces that file
(`docs/work-directory-conventions.md:28`, "Replace — rewritten each rollover"). An
edit made during a session is lost when the session rewrites the launcher. Subagents
cannot fill this gap: a subagent belongs to the owner session and ends with it, while
a helper is started by the user and works next to the loop.

## The one-owner parts, and what the helper rule means for each

| Part | Assumes one owner because | What the helper rule needs | Evidence |
|---|---|---|---|
| Record `session` / `seq` | one `session` block; `register` keeps a live owner and the second session is "measured, not owned" | Nothing new while the owner is alive. **Gap:** between children the slot is empty, so a helper's `register --project` fills it (see C) | `scripts/context-budget.sh:858,872-874`; `scripts/launch-next-session.sh:431` |
| Launcher `next-session.md` | replaced each rollover | Helpers never write it. A steer goes to the inbox | `docs/work-directory-conventions.md:28,40-49` |
| Ledger `handoff.md` | top block must be this session's number | Helpers never write it. The owner records the entries it took in its own block | `scripts/launch-next-session.sh:380`; `scripts/context-budget.sh:1105` |
| Rollover (launcher) | refuses `owner_live` / `not_owner` | Already safe: a helper cannot roll the item over | `scripts/launch-next-session.sh:266-273` |
| `plan.sh start` and other state verbs | write `status:` with no owner check | Helpers never run them. Today nothing stops one (see D) | `scripts/plan.sh:502-523` (`fm_set … status doing` at :520) |
| `session-loop.sh` | one supervisor (`supervisor_live`), one child at a time | Helpers never start or stop it. It is a natural place to print the count of unread entries | `scripts/session-loop.sh:127,375,481-486` |
| Stall guard | counts any change under `work/<item>/` except README, launcher and ledger as progress | `inbox.md` must be excluded too, or a helper's entry would hide a stalled session | `scripts/session-loop.sh:318-325,331-335` |
| One checkout | shared git index and branch | Helpers never `git add` or `git commit`; the owner commits `inbox.md` with its rollover | `work/workspace-board/decisions.md` (open requirement) |

## A. Inbox shape

> **Superseded 2026-11-17** (`decisions.md`): the inbox is a folder, `work/<item>/inbox/`,
> one file per entry; handled entries move to `inbox/done/`. The single-file design below
> is kept for the record. See "External review" at the end.

**Recommendation:** use one file, `work/<item>/inbox.md`, tracked in git. Every
writer, the owner included, only appends. All writes go through
`scripts/inbox.sh` and take the existing `mkdir` lock.

- **Location:** `work/<item>/inbox.md`, next to the launcher. A helper in a
  worktree must write to the main checkout's copy. Resolve the path the same way
  the record is resolved (`scripts/context-budget.sh:26-40`, `resolve_workspace_root`
  via `git rev-parse --git-common-dir`). If not, the loop never sees the entry.
- **Entry format.** Each entry is a block with a header line a script can parse:

  ```
  ### 20261115T221504Z-696beffa · steer · claude-696beffa
  Skip the HTML twin this session; the user will review the markdown first.
  ```

  The id is the UTC time plus the first 8 characters of the writer's session id. The
  kinds are `steer`, `review` and `note`. A `steer` asks the loop to change what it does
  next. A `review` is a finding on work already done. A `note` is for information only.
- **How an entry is marked done.** The owner appends one line and does not edit the entry:
  `- consumed 20261115T221504Z-696beffa by #12: dropped the HTML step`.
  An entry is unread when its id has no `consumed` line.
- **Why not rewrite or move entries:** moving an entry out means rewriting the file. A
  rewrite that overlaps a helper's append loses the entry. An editor tool such as Claude's
  Write or Edit rewrites the whole file even when the change looks like an append. So
  "append-only by convention" is not safe by itself. The script makes it safe.
- **Lock:** `_session_record_lock <path>` locks `"$1.lock"` and is not tied to
  the record file (`scripts/lib/session-lib.sh:58-83`; poll 0.05 s, stale after 10 s,
  `:45-49`). `inbox.sh` can lock `inbox.md.lock` with it. One caveat: its refusal text
  says "record" (`:54-56`). With only appends, the lock just stops two appends from
  mixing their text. It costs nothing, so take it rather than rely on `>>` alone
  (see Unverified).
- **Archive:** not in the first build. Steers are written by hand and the file grows
  slowly. Later, the stop door (`close`) could move fully read entries to
  `inbox-archive.md` under the same lock.

Rejected: one file per entry under `inbox/` with a move to `inbox/read/`. It needs no
lock, but decision note 2 says "a single per-item inbox file". It is the fallback if
the user drops that wording. A `consumed:` field inside each entry was also rejected
because it needs a rewrite.

## B. Read point

There are four candidates. The test is that it must reach the next loop session on all
five runtimes.

| Candidate | Reaches | Problem |
|---|---|---|
| 1. Bootstrap prompt (`launch-next-session.sh:393`) | Every launched successor, every runtime (`:397-402`), and the hand-pasted prompt (`:411`) | The wording is load-bearing (TADR-0003). Changing it means amending that ADR and two test suites that pin the text (`scripts/tests/test-launch-next-session.sh`, `test-emit-mode.sh`) |
| 2. `register`'s bind output | Every session: step 1 of every launcher is `register --project` (`skills/session-rollover/SKILL.md:162-166`), so the agent sees its output on every runtime | Messages go to stderr (`context-budget.sh:103`). Claude's SessionStart hook keeps only stdout (`:898` prints the `/clear` prompt there). The count line must go to stdout as well |
| 3. SessionStart hook injection | Claude; Copilot CLI/VS Code (`sessionStart`/`SessionStart` envelopes) | Codex skips untrusted hooks silently (`docs/context-budget.md` "Vendor hook deployments"). Gemini and agy have no session-start event (adapters.conf). Not universal |
| 4. Supervisor between children (`session-loop.sh` after :455) | The human watching the log | The supervisor "never talks to a model" (`:10`), so it cannot tell the agent |

**Recommendation:** use 2 as the mechanism and add a short line to 1.

- `register`, on a successful bind (`context-budget.sh:893-898`), prints
  `inbox: unread=<n> file=work/<item>/inbox.md — read and consume these before First actions step 2`
  to stdout when n > 0. It costs one `grep`, stays non-blocking, and needs no ADR.
- The prompt adds a clause such as "…and continue from **First actions**, after any
  unread entries in `work/<item>/inbox.md`." It covers sessions where register's output
  scrolls by or is skipped. Ship this only with the TADR-0003 amendment; it is not needed
  for the first build.
- 4 is a log line for the human: `session-loop: inbox unread=<n>`, printed before each child.

**A steer that arrives mid-session** waits for the next session. That is the
decided behaviour ("the loop's next session reads the inbox at start"). Sooner pickup
through the per-turn check hook is possible on some runtimes (table below). But the
hooks are escalation-only by design: one WARN and one STOP per session
(`scripts/hooks/context-budget-hook-lib.sh:8,57`; `docs/context-budget.md` "Vendor
hook deployments"). On Codex the check hook fires only at prompt submit. On Copilot
it fires only at session start. Leave it for a later slice. If it is built, it needs its
own once-per-entry stamp so it never uses up the WARN/STOP slot.

## C. Helper identity

**Recommendation:** do not store a role. A helper is any session that is not the record's
`session`. TADR-0010 removed stored roles (`primary`/`auxiliary`/…) on purpose: "There are
no roles, no locks and no stamps" (`docs/template-adr/0010-…md:35`; the `auxiliary`
role was TADR-0005's helper). So add no `register --helper` flag. Use the facts
already on disk:

- **While the owner is alive,** `register --project` already says so:
  `register: reason=owner_live … is measured, not owned by …` (`context-budget.sh:873`),
  and it returns without binding (`:874`). Add to that message: "you are a helper:
  `scripts/inbox.sh brief <item>`".
- **Between two loop children the slot is empty, and this is the gap.** At the bump the
  launcher writes `.session = null` (`launch-next-session.sh:431`). The supervisor
  consumes `staged` and only then starts the child (`session-loop.sh:369-375`). During
  the interactive pause, `staged` is still set and `session` is null (`:481-486`). In
  either window a helper's `register --project` gets `filled` (`context-budget.sh:858`)
  and owns the loop's number. When the loop's own child starts, the supervisor refuses
  with `staged_invalid leg=spent` (`session-loop.sh:362-366`), or the child cannot bind,
  and the chain stops. `--project` comes before the env pair (`context-budget.sh:793-797`),
  so the env pair cannot rescue it. **Fix:** in `bind_record`, refuse `filled` when
  `chain.supervisor` is live (the same test as `cmd_supervised`, `:1025-1040`) unless
  `TF_SESSION_PROJECT`/`TF_SESSION_SEQ` match the record. The supervisor exports
  that pair to its child (`session-loop.sh:375`); a helper started by the user does
  not have it. The new note is `register: reason=supervised …` plus the helper pointer.
- **Gemini has no per-session id.** It uses the fixed id `workspace`
  (`context-budget.sh:464`; `docs/context-budget.md:896`). A Gemini helper next to a
  Gemini owner reads as the owner (`refreshed`, `:864-865`). Rule: a helper must not
  run on Gemini when the owner does.
- **What the helper is told:** the text is printed by `scripts/inbox.sh brief <item>`.
  It is one fixed string, kept in one place like the bootstrap prompt. It says:
  you are a helper on `<item>`; read anything; do not follow `next-session.md`'s START
  HERE (it belongs to the loop); do not run `register --project`,
  `launch-next-session.sh`, `session-loop.sh`, `plan.sh` state verbs,
  `context-budget.sh close|release`, or `git add|commit`; write only with
  `scripts/inbox.sh add --kind steer|review|note "<text>"`; to see whether a loop is
  running, use `context-budget.sh supervised --project <item>` and `plan.sh status`.
  `CONTEXT.md` gets a one-line pointer to it.

## D. Guard against helper writes to owner files

| Option | Catches | Misses | Cost |
|---|---|---|---|
| Advisory brief (C) | nothing on its own | everything | none; needed anyway |
| Pre-commit / run-checks writer check | — | Helpers should not commit. Commits do not record which session made them. The hook is opt-in and is off here (`scripts/git-hooks/pre-commit:3-6`; `git config --get core.hooksPath` exits 1) | low, but catches nothing |
| `register` `filled` fix (C) | a helper taking the record slot, on any runtime | — | ~10 lines + one test |
| `plan.sh` owner gate on state verbs | a helper's `start/done/…` on any runtime | — | moderate: plan.sh must work out which session is calling |
| Claude `PreToolUse` deny hook on Write/Edit/MultiEdit/NotebookEdit | a Claude helper editing `next-session.md`, `handoff.md`, `session-state.json`, `plans/**` while another session owns the item or a supervisor is live | writes through Bash; other runtimes | one shim + one `.claude/settings.json` entry, through the existing dispatcher |
| Supervisor hash check at the interactive pause | an owner file changed during the pause | in-session writes; hands-off gaps last seconds | low; weak |

**Recommendation (cheapest set that catches something):** the brief, the `register`
fix and the Claude `PreToolUse` hook in the first build; the `plan.sh` gate in the
second. The owner's own subagents send the parent's `session_id` (the dispatcher already
relies on this for sidechains, `scripts/hooks/context-budget-hook.sh:110-111`), so they
pass. The rule is "deny when the payload's session id ≠ record `session.session_id` and
(owner live or supervisor live)". With no owner and no supervisor it allows the edit, so
a person can still pick up an idle item.

**How it is seen to fail on a bad case:** add fixture tests in `scripts/tests/`. (1) Pipe a
`PreToolUse` payload for session B, with `file_path=work/x/next-session.md`, into the hook
against a record owned by a live session A. Expect a deny. The same payload for A
expects allow. (2) Use a record with `chain.supervisor` set to a live pid, `session: null`
and `staged` set, then run `register --project x` without the env pair. Expect "not bound"
and the record unchanged. With the env pair, expect `filled`. Each test must first fail on
current `main` (CONTEXT.md principle 4).

## E. The interactive pause and workspace-board

- **Interactive pause** (`session-loop.sh:481-486`): this is when the user is most
  likely to steer, because nothing is running. An entry written now is read by the next
  child, so there is no race. Two changes: print `inbox unread=<n>` before
  "Press Enter…", and rely on the C fix, because the pause is exactly when
  `session` is null and `staged` is set. A plan with only HITL nodes forces this mode
  (`:448-451`). That is when a review helper is most useful.
- **workspace-board:** its stage-1 "needs me" list (`work/workspace-board/README.md`,
  Success criteria) can count unread entries with one parse. Unread `^### <id>` headers
  minus `- consumed <id>` lines need no lock to read. The two cases mean different
  things, so show them differently. While a loop is live, an unread entry is
  **waiting for the loop** ("steer pending"), not for the user. When there is no live
  owner and no supervisor, nothing will pick the entry up, so it is truly **needs me**.
  The `consumed … by #<n>` line lets the board show "taken by #12" as an
  acknowledgement. Stage 2's "pause after current session" is the same pause, so
  the same rules apply.

## F. Smallest buildable slice (tracer bullet)

1. `scripts/inbox.sh` with `add --project <p> --kind <k> <text>`, `list --project <p> [--unread]`,
   `consume --project <p> <id> --note <text>` and `brief <p>`. It resolves the root through
   the git common dir and appends under `_session_record_lock`.
   → verify: a test suite. Two `add` calls run in parallel give two whole entries.
   `consume` makes `list --unread` drop the entry. Run from a worktree, the script writes
   the main checkout's file.
2. `register` prints `inbox: unread=<n>` to stdout on bind, and refuses `filled` under a
   live supervisor without the env pair. The owner_live note points to the brief.
   → verify: fixture (D-2), seen to fail first.
3. `session-loop.sh`: exclude `inbox.md` from both progress lists (:322, :334), and log
   `inbox unread=<n>` before each child and at the pause.
   → verify: an extended `test-session-loop.sh` case, where a session that only adds an
   inbox entry still counts as a stall.
4. `skills/session-rollover/SKILL.md` First actions: "after `register`, take unread
   inbox entries; record each with `inbox.sh consume`; name them in the ledger block."
   CONTEXT.md gets a one-line helper pointer.
5. The Claude `PreToolUse` deny hook. → verify: fixture (D-1), seen to fail first.

Later: the `plan.sh` owner gate, the TADR-0003 prompt clause, mid-session surfacing on
runtimes with a per-turn hook, archiving at `close`, and pre-tool hooks on other runtimes.

## Per-runtime table

| Runtime | Session id for the entry stamp / helper test | Next-session read (register line; prompt) | Mid-session surfacing (check hook) | Pre-write deny hook |
|---|---|---|---|---|
| Claude Code | `CLAUDE_CODE_SESSION_ID` / payload `.session_id` | yes (SessionStart stdout + agent's register) | `PostToolUse`, every tool call | `PreToolUse`: verified in vendor docs only, not in this repo |
| Codex | `CODEX_THREAD_ID` | yes (agent's register; SessionStart hook if trusted) | `UserPromptSubmit`: user prompts only, so not hands-off | unverified |
| Copilot CLI | `COPILOT_AGENT_SESSION_ID` / `.sessionId` | yes | `sessionStart` only, so no | unverified |
| Copilot VS Code | `VSCODE_TARGET_SESSION_LOG` basename | yes (attended only) | `SessionStart` only, so no | unverified |
| Gemini CLI | none: fixed `workspace` | yes (attended only) | `BeforeAgent`, per turn | unverified; a Gemini helper next to a Gemini owner is not allowed |
| opencode | `OPENCODE_SESSION_ID` | yes | `chat.message`, per message | unverified |
| Antigravity | `ANTIGRAVITY_CONVERSATION_ID` | yes (attended only) | `PreInvocation`, per invocation | unverified |

Sources: `scripts/hooks/context-budget-adapters.conf` (rows), `docs/context-budget.md:892-896`
(id vars), "Vendor hook deployments" (envelopes, trust, attended-only runtimes).

## Recommendation

Build the inbox as an append-only file written only through `scripts/inbox.sh`. Make
`register` the read point. Treat "helper" as "not the record's session", with no stored
role. Close the `register` `filled` gap under a live supervisor before anything else: it
is the one way a well-meaning helper can stop a loop today. Guard owner files with the
brief plus a Claude `PreToolUse` deny hook. Leave mid-session surfacing, the prompt
change and the `plan.sh` gate for later. Next step: `/to-spec` from section F.

## Verification

Checked in this dispatch, read-only (`sed -n` / `grep -n` on the current tree):

| Claim | Checked with | Result |
|---|---|---|
| Second session is "measured, not owned" and not bound | `sed -n 840,905p scripts/context-budget.sh` | `:873` note, `:874` `return 0` |
| `filled` when the record has no `session` | same | `:857-858` |
| Bump nulls `session` | `grep -n '\.session = null' scripts/launch-next-session.sh` | `431:   \| .session = null` |
| Supervisor refuses an owned successor number | `grep -n 'leg=spent' scripts/session-loop.sh` | `:366` (check at `:364-366`) |
| `--project` comes before the env pair | `sed -n 783,800p scripts/context-budget.sh` | `:795-797` |
| Supervisor exports the env pair to the child | `grep -n 'export TF_SESSION_PROJECT' scripts/session-loop.sh` | `375` |
| Lock is generic `<path>.lock` via `mkdir` | `grep -n lock scripts/lib/session-lib.sh` | `:58-83`, doc `:45-49` |
| Launcher refuses a live non-owner | `sed -n 250,280p scripts/launch-next-session.sh` | `:266-267` `owner_live`, `:273` `not_owner` |
| Bootstrap prompt text and per-runtime use | `grep -n prompt scripts/launch-next-session.sh` | `:393`, `:397-402`, `:411` |
| Prompt is pinned by tests | `grep -rln 'continue from \*\*First actions' scripts/tests` | `test-launch-next-session.sh`, `test-emit-mode.sh` |
| Stall guard ignores only README/launcher/ledger | `grep -n '"\$d/README.md"' scripts/session-loop.sh` | `:322`, `:334` |
| Interactive pause and HITL switch | `grep -n 'Press Enter\|all(.kind == "hitl")' scripts/session-loop.sh` | `:484`, `:448` |
| `plan.sh start` has no owner check | `grep -n 'owner' scripts/plan.sh` → none; `sed -n 502,523p` | no match; `fm_set … doing` at `:520` |
| Register messages go to stderr; `/clear` prompt to stdout | `grep -n '^note()' …; sed -n 893-898` | `:103` stderr; `:898` stdout |
| Gemini fixed id | `grep -n '"workspace"' scripts/context-budget.sh` | `464:    gemini)  echo "workspace"` |
| Hooks are escalation-only, 60 s throttle | `grep -n 'CHECK_EVERY\|escalat' scripts/hooks/context-budget-hook-lib.sh` | `:8`, `:31`, `:57` |
| Check-hook events per runtime | `cat scripts/hooks/context-budget-adapters.conf` | rows as in the per-runtime table |
| TADR-0010 dropped roles | `grep -n 'no roles' docs/template-adr/0010-…md` | `:35` |
| Pre-commit is opt-in and off here | `scripts/git-hooks/pre-commit:3-6`; `git config --get core.hooksPath` | exit 1 (unset) |
| Record is git-ignored (machine-local) | `git check-ignore -v work/concurrent-sessions/session-state.json` | `.gitignore:36` |
| No inbox concept exists yet | `grep -rln inbox docs skills scripts` | only `scripts/tests/test-fleet-dispatch-records.sh` (unrelated) |

## Unverified

- ~~The `filled` gap was found by reading the code, not by running it.~~ Since reproduced
  in a sandbox (see "Orchestrator spot-check").
- The claim that a single `>>` append of a small block never mixes with another writer's on
  local macOS/Linux files. POSIX guarantees this only for pipes, which is why the
  recommendation takes the lock anyway.
- Claude Code `PreToolUse` can deny a Write/Edit by exiting 2 or returning a deny decision.
  This comes from vendor documentation and is not probed in this repo. The pre-tool hooks
  for Codex, Copilot, Gemini, opencode and Antigravity are not researched.
- Whether Claude subagent hook payloads always carry the parent's `session_id`. This is
  inferred from the dispatcher's sidechain comment (`context-budget-hook.sh:110-111`).
- Whether a Codex agent reliably sees `register`'s stdout or stderr in its tool output.
  This is assumed from the general shell-tool behaviour.
- The board's two meanings for "unread" (steer pending vs needs me) are a proposal. The
  workspace-board item has not decided them.

## Orchestrator spot-check (2026-11-15)

Re-checked by the orchestrating session (README success criterion 2):

| Claim | How checked | Result |
|---|---|---|
| Bump nulls `session` | `sed -n 428,433p scripts/launch-next-session.sh` | `.session = null` at `:431` — confirmed |
| Register fills an empty owner slot | `sed -n 852,862p scripts/context-budget.sh` | `action="filled"` at `:858` — confirmed |
| **The `filled` gap, run** | Sandbox repo (copies of the scripts, `git init`, record with `.session = null`, `seq = 3`), then `context-budget.sh register --project probe` from an unrelated session | `register: bound work/probe seq=3 via=project (filled)`; record owner became that session — **reproduced** |
| The loop then refuses | Existing test `scripts/tests/test-session-loop.sh` R6 (record with an owned successor) | `exit 4`, `staged_invalid leg=spent` — confirmed by the test's assertion |
| Stall guard exclusions | `sed -n 320,336p scripts/session-loop.sh` | only README / next-session / handoff / handoff-archive excluded — confirmed |
| Gemini fixed id | `sed -n 462,466p scripts/context-budget.sh` | `gemini) echo "workspace"` at `:464` — confirmed |

**Correction:** the lock is `mkdir` on `main` (`scripts/lib/session-lib.sh:62`), but
the unmerged branch `fix/session-lock-noclobber` (`005f835`) replaces it with a
noclobber lock file. `scripts/inbox.sh` should call the session-lib lock helper,
not `mkdir` directly, so it is right on either branch.

**Gotcha found while checking:** a `git worktree` is not a sandbox for these
scripts — `resolve_workspace_root` follows `--git-common-dir` back to the main
checkout (`scripts/context-budget.sh:32-43`), so `register` in a worktree acts
on the main repo's `work/`. Probes need a separate `git init` copy, as the
test suites do.

## External review (2026-11-17)

Three outside agents reviewed this document read-only: Codex CLI, Copilot CLI with
`gpt-6.1-terra`, and Copilot CLI with `gemini-3.8-flash`. All three: "sound with changes".
Findings, the orchestrator's code checks and runtime-table corrections are in
`external-reviews/synthesis.md`; raw reports are beside it. Changes the spec takes on:

1. Under a live supervisor, refuse **every** ownership change (`filled`, `adopted`,
   `takeover`, `minted`), not only `filled`, unless the caller has the supervisor's env pair
   (`scripts/context-budget.sh:866,880`).
2. An entry is marked done only once acted on, not when the session starts.
3. The inbox check is its own startup step (bootstrap prompt / First actions), not only the
   `register` output, which the auto-register hook discards (`context-budget-hook.sh:139-141`).
4. Unread steers override the launcher's plan.
5. The guard is advisory on most runtimes and does not stop shell writes; the brief says so.
6. Inbox is a folder, one file per entry (decision 2026-11-17), which removes the lock,
   parser, id-collision and lock-file findings.
7. Copilot CLI has `preToolUse` (deny), `postToolUse` and `userPromptSubmitted` per the
   reviewers' reading of its docs — unverified here; the per-runtime table above predates this.
