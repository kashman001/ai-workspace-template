<!--
File: docs/context-budget.md
Purpose: How the workspace measures each session's context from disk, warns, and rolls work over to a fresh session.
-->

# Context Budget — Measurement, Warning, and Rollover

A long context costs more on every turn and, on some models, lowers quality
(see "Thresholds" for what the probe found per model); the "dumb zone" STOP
sits at 200K by default, well below advertised windows. This workspace measures every agent session's live
context usage **exactly, from disk**, warns before the threshold, and rolls work
over to a fresh session via a deliberate handoff instead of uncontrolled
automatic compaction.

New to this? The rendered explainer
[`context-budget-explainer.html`](context-budget-explainer.html) shows the
whole loop in three figures; this file stays the reference.

Pieces: `scripts/context-budget.sh` (the measurer: `check`, `register`,
`record`, `release`, `close`, `supervised`, `watch`) ·
`scripts/launch-next-session.sh` (the launcher: gates, then launch or stage
the successor) · `scripts/session-loop.sh` (the supervisor: runs sessions as
an unattended chain) · `scripts/hooks/context-budget-hook.sh` (one hook
dispatcher over `context-budget-adapters.conf`, one row per runtime) ·
`scripts/lib/session-lib.sh` (the one record writer) · `scripts/fleet.sh`
(sub-agent fleet verbs) · `skills/session-rollover/SKILL.md` (the rollover
workflow) · `context-budget.env` (thresholds + relaunch knobs) ·
`work/<item>/session-state.json` (the per-item session record) ·
`.context-budget/context-ledger.jsonl` (measurement ledger). The design these
implement: TADR-0010 (one record, three writers), TADR-0011 (mechanical gates
and reason codes), TADR-0012 (runtime contract).

> **Minimal mode — solo dev, one session at a time?** You need exactly three
> things: `register` at session start (automatic via hook in Claude Code),
> `scripts/context-budget.sh record --label "<what just finished>"` at
> work-unit boundaries, and the `session-rollover` skill when a WARN/STOP
> fires. That's the whole daily loop. Everything beyond the two Quickstarts —
> the supervisor, the fleet verbs, the per-runtime hook matrix — is for
> unattended chains and subagent fleets, safe to skip until you run those.

> **Agents — don't read this file whole (~21K tokens).** Pick your section from
> the index below, `grep -n '^## '` for its header, and Read with
> offset/limit from there. The two Quickstarts immediately below cover the
> common cases; go deeper only when a pointer names a specific section.

Section index:

- **Quickstart — developer** / **Quickstart — agent** — the commands and
  exit-code protocol; most visits end here.
- **Why you can't ask the model (D1)** — why usage is measured from disk.
- **Thresholds** — WARN/STOP values and where they live.
- **Rollover trigger policy** — what to do on exit 1 (WARN) vs 2 (STOP).
- **Relaunch knobs** — `ROLLOVER_RELAUNCH` modes; per-work-item override.
- **The session record** — the one state file per work item, and who writes what.
- **The launcher** — its gates, in order, and the two relaunch paths.
- **Who owns a work item** — liveness by process id; takeover; the successor's number.
- **The supervisor** — unattended chains: start refusals, the three verdicts, knobs, pages.
- **What the chain tells you** — each signal, what it means, what to do.
- **Verbs and reason codes** — the canonical list a test pins to the scripts.
- **Worktrees** — workspace-root anchoring.
- **Per-child sweep (`children`)** *(fleet-only)* — monitoring subagent context.
- **Dispatching long-running children** *(fleet-only)* — dispatch records +
  the rollover contract for child prompts.
- **Per-runtime adapters** — how each runtime's usage artifact is read.
- **How warnings reach the agent** — layered in-band delivery (D8).
- **Vendor hook deployments** — the dispatcher, the adapter table, the wiring per runtime.
- **Session registration** — what `register` pins and why.
- **Ledger** — measurement log format.
- **Known limitations**

## Quickstart — developer

```sh
scripts/context-budget.sh check                  # auto-detect runtime, one status line
scripts/context-budget.sh check --runtime codex  # or claude|copilot-vscode|copilot-cli|gemini
scripts/context-budget.sh watch --interval 30    # hook-less runtimes: poll + macOS notification
scripts/fleet.sh children                        # per-subagent sweep, WARN/STOP only (claude)
```

Output is one line: `runtime= method= tokens= threshold= warn= pct= status= cache= artifact=`
(`cache=` is explained under [Ledger](#ledger)).
Exit code: `0` OK · `1` WARN · `2` STOP · `3` error. Requires `jq`.

When an agent tells you it got a WARN/STOP: let it finish the current unit, have
it run the `session-rollover` skill, then start a fresh session with the
bootstrap prompt it emits — or let the agent relaunch the successor itself per
`ROLLOVER_RELAUNCH` (see "Relaunch knobs"). Don't push new work into a STOP'd
session.

**Session lifecycle:** registering a session (`register`, below) is the
*agent's* job, not yours. It's automatic-by-instruction, not by mechanism — the
standing "Context Budget" section in `CONTEXT.md` tells every agent to register
at session start, which only works for sessions started inside the workspace
tree (where the agent loads that file) by an agent that follows it. Claude Code
is the one confirmed exception — it registers **by mechanism**, not by
instruction, via the `SessionStart` hook in the committed `.claude/settings.json`.
Copilot-in-VS-Code registers the same way via
`.github/hooks/context-budget-vscode.json` →
`context-budget-copilot-vscode-hook.sh` (pinning THIS session's transcript from
the hook payload on the first `SessionStart`/`Stop`). `.github/hooks/` is a
default `chat.hookFilesLocations` location, so no settings entry is needed and
the hook fires on every session. `SessionStart` can fire before VS Code creates
the `chatSessions/<sid>.jsonl` token file; `register` records that as
`method=deferred` and measures once the file exists. Manual registration
(fix-B prefixed form below) stays as the fallback for hook-less contexts (e.g.
hooks disabled by enterprise policy).
Copilot CLI registers by mechanism too, in a trusted folder only (untrusted
folders load no repo hooks): `.github/hooks/context-budget.json` →
`context-budget-copilot-hook.sh` registers on `sessionStart` from the payload
`sessionId`, pinning `${COPILOT_HOME:-~/.copilot}/session-state/<sessionId>/events.jsonl`
(evidence: `work/runtime-session-identity/probes/copilot-cli.md`).
Unregistered sessions still measure — `check` falls back to
newest-mtime discovery — but only registration pins the exact artifact, which
is what keeps concurrent sessions from reading each other's counts.

> **Copilot VS Code — mid-session readings can be far below the true count.**
> The `chatSessions/<sid>.jsonl` token file flushes on the runtime's own
> cadence, not per turn; one tool-heavy session (30 sub-agents) read a flat 52K
> while it was at 233K, past STOP. The `Stop`-event hook carries the settled
> count and blocks completion, so it is the reliable STOP signal; a low
> mid-session `record` value does not mean you have room. After a large
> fan-out, roll over at the work-unit boundary whatever `record` reports, and
> have the user check the number in the VS Code UI when it matters.

## Quickstart — agent

- **Session start:** `scripts/context-budget.sh register` — pins your session
  artifact so later checks aren't confused by concurrent sessions. (Claude
  Code and Copilot VS Code: the hook already ran it mechanically — don't
  re-run; register manually only as a fallback if the hook was disabled.)
- **Every work-unit boundary:** `scripts/context-budget.sh record --label
  "<skill>: <unit> done"` — measures, appends to the ledger, and returns the
  status via exit code.
- **Exit 1 (WARN):** finish the current work unit only if it is small, then
  ask the user whether to roll over under `ROLLOVER_RELAUNCH=manual` or `off`;
  under `auto`, roll over without asking. If the user declines, write ahead
  incrementally (see "Rollover trigger policy"; the canonical wording is
  `skills/session-rollover/SKILL.md` → "When to invoke"). **Exit 2 (STOP):** finish only the current atomic step,
  then run `skills/session-rollover/SKILL.md` — no ask. Never start a new work
  unit in WARN/STOP state.
- **Dispatching a long-running subagent:** `scripts/fleet.sh
  dispatch-open --project <p> --task <slug> [--report <path>]` — persist the
  dispatch record and emit the rollover contract for the child's prompt in
  one step (report defaults to `work/<p>/.agent-dispatch/<slug>.report.md`); `dispatch-close --status <S>` at yield (see "Dispatching
  long-running children").
- **What is IN the context (composition, not just size):**
  `scripts/context-inspect.sh [--phases] [transcript.jsonl]` — exact
  per-turn totals from the usage envelope plus a per-component breakdown
  (harness attachments turn-1 vs later, disk-side CLAUDE.md/memory stack,
  harness-fixed remainder). `--phases` adds a per-turn diff table — exact
  delta vs the attributed estimate (attachments / user+tool messages /
  prior assistant output) with the residual — for settling what a turn's
  growth actually was. Use it when optimizing what the session floor is
  spent on; claude-runtime transcripts only.
- **Reproducible composition experiment:** `scripts/context-experiment.sh
  [--workload <prompt-file>]` — runs two headless claude sessions (baseline
  "hi" + your workload), analyzes both with `--phases`, and prints the
  three-snapshot summary (S1 pre-turn-1 prediction, S2 turn-1 exact, S3
  post-workload exact). Re-run after template changes to see what they cost
  at session start. Bills real tokens (two sessions).

## Why you can't ask the model (D1)

Token usage lives in the API response envelope, which the model never sees;
agents guess their own usage badly (and optimistically). So the number always
comes from the runtime's on-disk session artifact, and the agent's role is
inverted: it *invokes* measurement at checkpoints; it is never the source of
the number.

## Cache the prefix, vary the tail

Runtimes cache the prompt prefix: everything up to the first byte that differs
from the last request is re-read cheaply, everything after it is paid in full.
A session's always-loaded files sit at the front, so one changing byte there
re-bills them for every session. The rule that keeps the prefix stable:

- **Always-loaded files hold no volatile text.** `CONTEXT.md` and the agent's
  `MEMORY.md` index carry no dates, status, counters, or session-specific
  text. `scripts/check-workspace-structure.sh` warns on a date-like line in
  `CONTEXT.md`.
- **Volatile state lives in the tail.** Position, status, and what happened go
  in a work item's launcher (`next-session.md`) and ledger (`handoff.md`),
  read after the prefix, on demand.
- **Hooks that inject text print byte-stable output**, or print it only where
  the context already varies.
- **Don't switch models mid-session; lower the effort instead.** The cache
  belongs to one model, so a switch re-reads the whole conversation uncached.
  A child on a different model starts fresh anyway (`fleet.sh dispatch-open
  --model`).

Audit (backlog L49): of the six runtimes, only Claude Code's `SessionStart`
hook puts per-session text into context — `register`'s status line, which
carries the `artifact=` path. It lands after the first user message's git
status and prompt, which differ every session anyway, so it never splits the
shared prefix, and within a session it is fixed. Left as is. The other
runtimes' hooks register silently and speak only on a WARN/STOP escalation,
which is tail text by design.

## Thresholds

`context-budget.env` (checked in, non-secret):

```sh
CONTEXT_DUMB_ZONE_TOKENS=200000        # STOP
CONTEXT_DUMB_ZONE_WARN_TOKENS=160000   # WARN (defaults to 80% of STOP if unset)
```

Absolute counts, not %-of-window — a 936K Copilot window doesn't move the dumb
zone. Raise here as models improve. **Keep STOP, plus a session's overshoot,
below the lowest auto-compact trigger among the runtimes in use**: if
compaction fires first, the deliberate rollover never gets its chance. Claude
Code compacts 1M-window models near 367K; Codex reportedly near 245K.

Raised from 120K/150K on 2026-12-06. A live recall probe found no drop for
Opus 5.5 from 50K to 300K or Sonnet 5.5 at 150K and 300K (its only sizes), sessions here already spend
about 55K just starting (see "Session floor" below), and the old 150K < ~200K constraint lapsed when Claude
Code moved to 1M windows. Decision: TADR-0016; evidence and its limits:
`work/context-decay/threshold-research.md`. **Keep the old 120000/150000 in a
per-item `context-budget.env`** when the session model is Haiku 5.5 (the only
model that degraded in the probe), or when Claude Code runs with
`CLAUDE_CODE_DISABLE_1M_CONTEXT=1` or behind a gateway capped at 200K
(compaction is back near 200K).

**Session floor — about 55K tokens.** This is the canonical figure; other docs
point here rather than carry their own. A session spends about 55K before any
work: the harness system prompt, tool schemas, skill and agent listings, and
the always-loaded `CONTEXT.md`. Measured as the first main-session assistant
turn in 41 Claude Code transcripts of this workspace (Opus 5.5, Nov–Dec 2026):
median 55.1K, range 50–60K (`work/context-decay/threshold-research.md`,
2026-12-06). So a session has roughly 105K of working room below the shared
WARN (160K) and 145K below STOP (200K). The floor is per runtime, model and
machine: other runtimes have not been measured, and adding a skill, MCP server
or `CONTEXT.md` line raises it. Re-measure with `scripts/context-experiment.sh`
(Claude Code) and update this paragraph.

How the per-item file combines with the shared one. For each value:
environment variable > `work/<item>/context-budget.env` > `context-budget.env`
> built-in default (STOP 200000; WARN 80% of STOP). An item file that sets
STOP also sets WARN: if it gives no WARN, WARN is 80% of that STOP, not the
shared 160000. So this one line in an item file

```sh
CONTEXT_DUMB_ZONE_TOKENS=150000
```

gives WARN 120000 / STOP 150000. An item file that sets only WARN keeps the
shared STOP. The item file takes effect once the session is bound to the item
(`register --project <item>`, the first action of every launcher). A session
the `SessionStart` hook registered without a project is on the shared pair
until then. Sub-agents are graded on their parent session's item.

Claude Code can also enforce this: set `CONTEXT_BLOCK_AUTOCOMPACT=1` (global
or per-item `context-budget.env`, or the environment) and the `PreCompact`
hook (`scripts/hooks/context-budget-precompact-hook.sh`, matcher `auto`)
blocks auto-compaction while the session owns a work item, telling it to roll
over. Off by default — a session that ignores STOP then hits the model's
window instead of compacting. Manual `/compact` is never blocked.

One pair per work item, shared by default — per-role thresholds were
considered and ruled YAGNI (2026-08-06): thresholds encode where the model
degrades, roles differ only in the *response* to crossing. Revisit only if
dispatch records show mid-task `ROLLOVER_NEEDED` closures clustering in one
role class, or pre-WARN degradation attributable to a role. Full reasoning:
`work/automatic-session-rollover/issues/08-per-role-thresholds.md`.

## Rollover trigger policy (hybrid: WARN asks, STOP goes)

> **Status:** implemented 2026-08-05 (TADR-0003/TADR-0004); rebuilt on the
> session record 2026-09 (TADR-0010/0011): the `session-rollover` skill carries
> the policy, `register` and `scripts/launch-next-session.sh` implement it
> (tests: `scripts/tests/test-launch-next-session.sh`, `test-emit-mode.sh`).

Who decides that a rollover happens, and when:

- **WARN (≥160K) asks — under `ROLLOVER_RELAUNCH=manual` or `off`** (the
  root default is `manual`). The agent finishes the current work unit only
  if it is small (a doc edit, a review pass, bookkeeping), then asks the user
  "roll over now?". Under `auto` it rolls over without asking.
  Either way the **dying agent conducts the rollover itself** — mandatory,
  because the reflect step routes conversation-only state to disk and only the
  dying context has it.
- **Declining at WARN arms write-ahead mode** for the WARN→STOP grace window
  (~40K tokens): the agent routes discussion state to disk *incrementally* at
  each natural pause (settled points → `decisions.md`/analysis docs; open
  threads → the launcher), so the eventual STOP rollover is cheap and nearly
  lossless.
- **STOP (≥200K) goes automatic.** No ask; the agent finishes only the current
  *atomic step*, then rolls over. Mid-discussion, the atomic step is the
  current exchange: answer the user's message first, then roll over, carrying
  the live question verbatim into the launcher's START HERE so the successor
  re-poses it.

Consent lives in this trigger policy — WARN is the ask; STOP in `auto` mode
does not add a second "really launch?" gate (that would recreate `manual`
inside `auto`).


## Relaunch knobs

`context-budget.env` (same file as the thresholds):

```sh
# Relaunch behavior at session-rollover's closing step:
#   off    — print the paste-ready bootstrap prompt only, and refuse a supervisor
#            start against this work item (scripts/session-loop.sh)
#   manual — consent-gated: at WARN the agent asks, then runs launch-next-session.sh
#   auto   — no ask: the agent runs the launcher itself; the successor starts
#            attached (foreground) — there is no background launch path
ROLLOVER_RELAUNCH=manual
ROLLOVER_RUNTIME=claude   # fallback default only — the actual relaunch runtime
                          # comes from the dying session's own registry record
```

**What `off` means.** "Do not run me unattended at all": the rollover step
prints the prompt instead of launching, and `scripts/session-loop.sh` refuses
to start against that work item (`relaunch_off`), naming `--relaunch-override`
as the explicit human way in. The `--emit` staging path is unaffected — the
supervisor's own bootstrap depends on it.

**Per-work-item override:** an optional, **committed**
`work/<project>/context-budget.env` may set `ROLLOVER_RELAUNCH` (and/or
`ROLLOVER_RUNTIME`) for that work item alone. Precedence in every script:
explicit environment variable > per-item file > global `context-budget.env` >
built-in default (`off`). The same file can also set WARN/STOP (see
"Thresholds"). A registered codex session relaunches a codex
successor whatever `ROLLOVER_RUNTIME` says.

## The session record

Everything about a work item's current launch lives in one machine-local file,
`work/<item>/session-state.json` (gitignored; TADR-0010). Three scripts write it,
each its own block, all through `scripts/lib/session-lib.sh`
(`session_record_update`: read, precondition, filter, temp file, rename, under an
owner-named lock file `<record>.lock` — a false precondition, such as a lost
compare-and-set race, is a silent no-op (exit 1); a lock that cannot be taken is
a refusal (`lock_timeout`, exit 4); never a blind overwrite. The lock and its
reclaim rules are documented in the library's header).

| Block | Written by | Holds |
| --- | --- | --- |
| `seq` | launcher (opened by `register` on a record-less item) | the current session number; never reused |
| `launch` | launcher, at the bump | `launched_at`, `by` (`session` or `supervisor`), `mode` (`interactive`/`handsoff`), `reason`, `predecessor` {`seq`, `session_id`, `registered_at`, `disposition` = `rolled_over`/`abandoned`/`stopped`}, `pending` {`pid`, `pid_start`, `prompt`} on `--clear` |
| `session` | measurer (`register` fills, `release`/`close` end) | the owner: `seq`, `runtime`, `session_id`, `pid`/`pid_start` when the runtime has a process, `artifact`, `registered_at`, `launcher_hash`, `user`, `ended` {`at`, `door`} |
| `staged` | launcher (`--emit`), consumed by the supervisor before each run | `successor`, `command`, `by` (the staging session's id, or `supervisor`) |
| `chain` | supervisor | `supervisor` {`pid`, `pid_start`, `started_at`} while one runs, `used`, `cap`, `closed` {`at`, `by_seq`, `reason`} after a quit |

Hooks and gates only read it. There is no other state file: the counter, the
marker, the command file, the bump record and the sentinel of earlier designs
are gone. The lib refuses with `record_unreadable`, `schema_mismatch`,
`record_unwritable`, `lock_timeout`, `precondition_invalid`, `filter_invalid`,
`filter_empty`, `lock_unavailable`, `lock_lost` or `jq_missing`; every writer relays the code.

### Migrating work items from the old scripts

A workspace that pulls these scripts has work items in one of three shapes,
and `scripts/import-session-seq.sh --status` (all items, or one) tells them
apart from the files on disk — it writes nothing:

| `state=` | What the item ran | Do |
| --- | --- | --- |
| `fresh` | never any session script — no counter, no record | nothing; `register --project <item>` opens the record from the ledger's top block |
| `old` (`loop=no` attended, `loop=yes` the old `session-loop.sh`) | the old scripts: a `.session-seq` counter, no record | `scripts/import-session-seq.sh <item>` (`no_old_counter`, `counter_unreadable`, `seq_conflict`) |
| `imported` | the import; counter and record agree | delete the `leftovers=` files (nothing reads them) |
| `new` (`loop=yes` when the current `session-loop.sh` has run it) | the current scripts | nothing |
| `conflict` / `unreadable` | record ahead of the counter, or a file that does not parse | look before touching |

Stop any old `session-loop.sh` on the item first. The import sets `seq` to
the counter — the number of the last session that registered under the old
scripts — so the next session numbers itself exactly as a session after a
plain exit does (`adopted`/`filled`: the same number; after a stop-door
`close`, `minted`: the next). Exit 1 from `--status`
means at least one item still needs the import or a look.

**Renamed environment variables (`TF_SESSION_*` → `WORKSPACE_SESSION_*`).**
The supervisor's variables to its children were renamed:
`TF_SESSION_{LOOP,LOOP_PROJECT,PROJECT,SEQ,KILL_AFTER}` became
`WORKSPACE_SESSION_…`. The scripts do not read the old names. A supervisor
started before the sync still exports the old ones, so the children it
starts after the sync think they run unsupervised: the turn-end hook does not
end them, and their rollover does not stage for the supervisor. Stop every
`session-loop.sh` before you pull this change and start it again afterwards.
That includes a supervisor that runs from the main checkout of the workspace
you are pulling into.

## The launcher — `scripts/launch-next-session.sh`

```sh
scripts/launch-next-session.sh <project> [--runtime <rt>] [--check] [--dry-run] [--skip-freshness]
scripts/launch-next-session.sh <project> --emit [--loop-mode interactive|handsoff] [--loop-reason "<why>"]
scripts/launch-next-session.sh <project> --clear
```

The rollover is: the agent writes the ledger block and the launcher file, then
runs the launcher. The launcher checks both files itself; a failed gate is
`launch-next-session: refused reason=<code> [k=v …] — <remedy>` on stderr, exit
4, and nothing written. `--check` runs every gate and writes nothing (exit 0 or
4); `--dry-run` adds the command that would run. Gates, in order:

| Gate | Refuses when |
| --- | --- |
| `schema_mismatch` | the record is unreadable or not schema 1 |
| `chain_closed` | `chain.closed` is set — a session ended this chain on purpose; `session-loop.sh <p> --reopen` (starts the supervisor) or `--reopen-only` (reopens and exits, for an unsupervised rollover) |
| `runtime_path_unsupported` | an unknown runtime; `--clear` off claude, or on an owner with no pid. (`--emit` on copilot-vscode is no longer refused: it stages the session driver, see "VS Code chats in a chain" below) |
| `supervised_stage_only` | a plain launch or `--clear` while a supervisor is live — stage with `--emit` instead |
| `no_supervisor` | `--emit` from a session the supervisor started (`WORKSPACE_SESSION_LOOP=1`) but none is live |
| `owner_live` | another session owns the item and its process is alive — roll over from it, or `register --takeover` |
| `not_owner` | no owner, or a dead owner this session has not adopted — `register --project <p>` first |
| `worktree_unsynced` | invoked from a worktree with uncommitted/unpushed `work/<p>/` changes, or the main checkout dirty or un-pullable |
| `launcher_stale` | git holds a newer `next-session.md` this checkout lacks; `--skip-freshness` overrides |
| `launcher_unchanged` | `next-session.md` is absent or its hash equals the one recorded at registration — write the successor's launcher first |
| `ledger_shape` | no `handoff.md`, no `# Session Handoff` heading, or no number in the top heading |
| `ledger_seq_mismatch` | the top ledger block is not this session's number |
| `launcher_shape` | `next-session.md` has no `START HERE` heading, which the successor's prompt sends it to — add one (e.g. `## >>> START HERE <<< — First actions`) |

The artefact gates (`launcher_unchanged` through `ledger_seq_mismatch`) are
skipped for the supervisor's own bootstrap, which has no dying session;
`launcher_shape` runs on both paths. `jq_missing` is refused before anything
is read. Then one atomic write: `seq` advances by one, `launch` records who
launched, how, and the predecessor (`rolled_over` for the owner that rolled;
`abandoned` or `stopped` for a dead owner the supervisor's bootstrap steps
past), `session` empties, and:

- **attached** (the default): the successor starts in the foreground with the
  env pair `WORKSPACE_SESSION_PROJECT=<p> WORKSPACE_SESSION_SEQ=<n>` ahead of the vendor
  command, or — from a tool shell, or under `ROLLOVER_RELAUNCH=off` — the
  ready-to-run line is printed instead;
- **`--emit`** (under a supervisor): the command goes into `staged` and is
  printed as `cmd: <line>`; the supervisor runs it. The session that staged is
  ended by its turn-end hook at the end of that turn (see "The supervisor");
- **`--clear`** (claude only, attended): no process starts. The prompt goes into
  `launch.pending` with this process's pid and start time; the human presses
  `/clear`, the `SessionStart` hook's `register` matches the pid, binds the new
  session id to the open launch, and prints the prompt into the cleared context.
  The human then types `go`: the prompt arrives as context only, and the
  cleared session starts no turn until a message is typed (probed 2026-10-15,
  claude 2.1.300).
  Choose `--clear` when the successor needs the same MCP server set (it keeps
  the login and the connected servers); choose a fresh process when it needs a
  different fragment or runtime.

The bootstrap prompt is built in one place and is verbatim (TADR-0003, as
amended):
``Work item <p> - rollover session #<n>. Read `work/<p>/next-session.md` and continue from **>>> START HERE <<<**.``
A hands-off successor staged under a supervisor that kills on silence gets one
more sentence: `The supervisor ends this hands-off session if its transcript is silent for <N>s.`
Claude successors also get `--name "<p> #<n>"`, so session titles read as
work item + lineage number. Vendor flags live only in the script.

## Who owns a work item

A session owns a work item while it is the record's `session` and its process
is alive: `pid` running **and** started when `pid_start` says. That pair is the
only liveness test wherever the runtime has a process of its own; an owner
with no pid (copilot-vscode, gemini) is alive while its transcript was written
within `CONTEXT_LOCK_STALE_SECS`. No roles, no locks, no stamps.

`register` never blocks; its exit code is the measurement's. Binding outcomes,
one per `register: bound … (<outcome>)` line: `opened` (a record-less item,
`--project` given: `seq` opens at the ledger's top block + 1, else 1), `filled`
(an open launch with no owner), `refreshed` (the same session again), `adopted`
(the owner is dead, or is this very process after `/clear`), `minted` (the
owner left through the stop door — `close` — so its number is finished and
the next one is opened, `seq + 1`), `takeover`
(`--takeover`, the explicit human steal, logged with the loser). A live
different owner keeps the slot: `register: reason=owner_live …`, and this session
is measured but cannot roll the item over (`not_owner` at the launcher).

**A supervised item keeps its owner.** While the item's supervisor is live (the
`supervised` verb's exit 0), `register` refuses every change of owner —
`opened`, `filled`, `adopted`, `minted`, `takeover` — unless the caller carries
the `WORKSPACE_SESSION_PROJECT` + `WORKSPACE_SESSION_SEQ` pair the supervisor exports to its
child, matching the record. The owner refreshing itself (`refreshed`) is
allowed. A refused session gets `register: reason=supervised …` (pointing a
helper to `scripts/inbox.sh brief <item>`), is measured only, and the record is
unchanged; like `owner_live`, the exit code stays the measurement's. There is
no override flag: to take over by hand, stop the supervisor first (Ctrl-C the
loop), then run `register --takeover`.

**How the successor finds its number** (no guessing, no time window): the
launcher passes it in the environment on attached launches and under the
supervisor (`WORKSPACE_SESSION_PROJECT` + `WORKSPACE_SESSION_SEQ`; both required, and the
record's `seq` must agree); on `/clear` the process is the same, so its pid and
start time match `launch.pending`; whoever explicitly runs
`register --project <p>` against an open launch (number advanced, owner empty)
becomes that session. A session that matches nothing registers without a work
item and only measures itself. Numbers are never reused: a session that
vanished is closed as `abandoned` at the next bump and the gap stays in the
ledger.

**Two doors out.** `session-rollover` (the launcher) continues the work;
`checkpoint` ends it through `scripts/context-budget.sh close [--check]`, the
stop door: it runs the same ledger checks inline (`not_owner`, `ledger_shape`,
`ledger_seq_mismatch`) and marks `session.ended.door = stop`, which the
supervisor reads as `quit_stop`. A plain `/exit` is neither and is recoverable —
the next launch records the owner as `abandoned`.

## The supervisor — `scripts/session-loop.sh`

Runs a chain of rollover sessions unattended. Started once by a human, owns the
terminal, never talks to a model:

```sh
scripts/session-loop.sh <project> [--runtime <rt>] [--plan <slug>] \
  [--max-sessions <N>] [--min-lifetime <secs>] [--stall-limit <N>] \
  [--reset-cap] [--reopen] [--reopen-only] [--relaunch-override] \
  [--checks-override]
```

**Start.** It reads the record once and refuses (exit 4, `session-loop: refused
reason=<code>`) on `record_unreadable`, `schema_mismatch`, `relaunch_off` (the
item commits `ROLLOVER_RELAUNCH=off`; `--relaunch-override`), `chain_closed`
(`--reopen` nulls the close and proceeds), `supervisor_live` (another
supervisor's pid is alive with the recorded start time), and last on
`checks_red`: it runs `scripts/run-checks.sh --fast --all` and does not start a
chain on a tree where a check fails (`--checks-override` skips the run, for a
chain whose job is to fix the tree). `--reset-cap` resets
`chain.used` and exits 0 without starting; `--reopen-only` nulls
`chain.closed` and exits 0 without starting (no `relaunch_off` gate), so a
closed item can roll over unsupervised (`--clear`, a fresh process); a chain
at its cap is the verdict `cap` before anything is staged. It then writes `chain.supervisor` (pid, start
time) and exports `WORKSPACE_SESSION_LOOP=1` and `WORKSPACE_SESSION_LOOP_PROJECT=<p>`, which
the sessions and their hooks inherit.

**Plans.** When the item has a plan (`docs/plans.md`), the chain binds it at
start — `--plan <slug>`, else `chain.plan` already in the record (a restart
keeps its binding; one left closed by an earlier chain is dropped), else the single plan under `work/<p>/plans/` whose
`plan.md` says `status: open` — and writes `chain.plan` with the start block.
Two open plans and no `--plan` → `plan_invalid leg=ambiguous`; a slug
`scripts/plan.sh status` cannot read → `plan_invalid leg=unresolved`; both
refuse before anything is written. Between children, after the staged verdict,
the supervisor runs `plan.sh sync` (re-renders the board and the launcher's
position block) then `plan.sh check`; either failing is **broken**
`plan_invalid` with leg `sync` or `check`, the lines relayed, the staged
command kept for a restart. A plan whose `status` is `closed` and whose
reconcile node in the highest wave is `done` is the verdict `plan_closed`:
`chain.closed` is written and the chain exits 0. Otherwise a frontier holding
only `hitl` nodes sets `launch.mode` to `interactive`, so the next session
starts only after Enter. An item with no plan binds nothing and runs exactly
as before.

**Each iteration.** Nothing staged → the bootstrap: a direct call of the
launcher with `--emit` (a refusal there is relayed with the launcher's code, or
`stage_failed` if it printed none). `--runtime` applies to that bootstrap only;
given when a command is already staged, the loop logs that it ignored the flag
and runs the staged command. A staged successor whose number already has
a registered owner → `staged_invalid leg=spent` (the command was run by hand or
by another chain; the s18 duplicate-session defect). Otherwise it consumes
`staged` and charges `chain.used` in one write, logs `inbox pending=<n>` (the
item's pending inbox entries, `docs/inbox.md`), exports the env pair, records
the start instant, and `eval`s the command in the foreground.

**The verdict**, read from the record after the child exits — only fields a
script wrote:

| Verdict | Evidence | Then |
| --- | --- | --- |
| `staged` | `seq` moved by exactly one, `launch.predecessor` names the child as `rolled_over`, `staged.by` is the child's session id, the child's registration is not older than its start, and it lived at least `--min-lifetime` | run the next session (interactive mode: after Enter, with `inbox pending=<n>` logged just before the prompt) |
| `quit_plain` / `quit_stop` | nothing staged, `seq` unchanged, the child registered after it started, exit 0, transcript not ending in a logout; `quit_stop` when it went through `close` | `chain.closed` is written; exit 0 |
| `cap` | `chain.used` reached `chain.cap` | exit 0; the staged command stays for a restart after `--reset-cap` |
| `plan_closed` | after a `staged` verdict, the bound plan is `closed` and its highest-wave reconcile node is `done` | `chain.closed` is written (reason `plan_closed`); exit 0 |

Anything else is **broken** (exit 1, `session-loop: broken reason=<code>`,
through the notify hook): `rc_nonzero` (the command never ran or the child
died), `logout` (exit 0 but the transcript ends on a terminal
`authentication_failed`; the slot is refunded — log in and restart),
`staged_invalid` with a leg (seq: moved by more than one; staged: moved but
nothing staged, or the block changed underneath; predecessor: the launcher did
not record the child as rolled over; by: staged by someone else; lifetime: a
rollover faster than `--min-lifetime` is not work), `no_own_measurement` (the
child never registered against the item after it started), `record_unreadable`
/ `schema_mismatch` (the record broke mid-chain), `stall` (`--stall-limit`
consecutive hands-off sessions that changed nothing but `README.md`,
`next-session.md`, `handoff.md` and `handoff-archive.md` — a commit elsewhere
counts, and so does an uncommitted content change to any other non-ignored file
under `work/<proj>/`; neither check counts `work/<proj>/inbox/`, so a helper's
entry never hides a stall and a session that only closes entries has stalled
too; a session is judged by
the mode it ran in, and an interactive one clears the count), `plan_invalid` with
a leg (sync: the bound plan could not be re-rendered; check: it has lint
violations — repair the plan, then restart).

**Ending a session that staged.** `--emit` is the last thing a supervised
session does: the vendor's turn-end hook (`Stop` for claude and codex,
`agentStop` for copilot, `session.idle` for opencode) reads the record, and when
`staged.by` is this session's own id under `WORKSPACE_SESSION_LOOP=1`, it SIGTERMs the
agent at the turn boundary, so the supervisor's `eval` returns. Unset, every
mechanism here is inert and plain `claude` behaves exactly as before.

**Knobs** live in `context-budget.env`; a committed `work/<proj>/context-budget.env`
overrides per work item, the same precedence `ROLLOVER_RELAUNCH` uses.
"Shipped" is the value the root `context-budget.env` sets; "Unset" is what the
script falls back to when no env file sets the knob. The watchdog is on only
because the env file turns it on: a per-item or pruned env that drops
`SESSION_LOOP_ALARM` or `SESSION_LOOP_KILL_AFTER` turns that part off.

| Knob | Shipped | Unset | Guards |
| --- | --- | --- | --- |
| `SESSION_LOOP_MAX_SESSIONS` | 10 | 10 | chain cap |
| `SESSION_LOOP_MIN_LIFETIME` | 60 | 60 | a first-turn spurious STOP (`staged_invalid` leg lifetime) |
| `SESSION_LOOP_STALL_LIMIT` | 3 | 3 | a chain changing only bookkeeping (`stall`); off in interactive mode |
| `SESSION_LOOP_ALARM` | 900 | 0 (off) | seconds between liveness checks on a running child; a tick pages only when the transcript has gone silent |
| `SESSION_LOOP_ALARM_MAX` | 3600 | 3600 | ceiling on the alarm interval, which doubles after each silent page |
| `SESSION_LOOP_KILL_AFTER` | 14400 | 0 (off) | seconds of transcript silence after which a hands-off child is killed (0 = off) |
| `SESSION_LOOP_NOTIFY` | `scripts/session-loop-notify.sh` | none | a command run with every halt, verdict and page as `$1` (desktop notification where available) |

**The watchdog** identifies the child from the record (`session.pid`, a child of
this supervisor) and ages its transcript (`session.artifact`). Each tick lands in
one of four places, each a `page=` token in the message: `unidentified` (no
verdict, never a kill), `blocked` (past STOP with nothing staged — the chain is
stranded until the session stages or quits), `staged_alive` (staged and still
running two ticks later — the turn-end hook did not fire), `silent` (nothing
written for the interval; kills at `SESSION_LOOP_KILL_AFTER`). A child seen
writing again resets the interval.

**One rule for silence: the `silent` page and the kill apply in hands-off mode
only.** In interactive mode the human at the keyboard is the stall detector, so
a child waiting for an answer is never paged or killed for silence. The
supervisor exports the kill limit as `WORKSPACE_SESSION_KILL_AFTER` to every child it
starts (only while the watchdog both runs and kills), and only a hands-off
child's launch prompt states it, so the agent knows that one silent stretch
longer than the limit ends the session.

**A usage-limit wait looks like silence.** Chain children are interactive
(`claude --name … "<prompt>"`, no `-p`), so Claude Code's auto-wait for a
usage-limit reset can run in them; if it writes nothing to the transcript, a
wait longer than `SESSION_LOOP_KILL_AFTER` (4h as shipped in
`context-budget.env`; unset means no limit) in a hands-off child is killed as
`silent`. Unverified: whether the wait writes to the transcript. For an
overnight chain on a plan near its limit, raise `SESSION_LOOP_KILL_AFTER` (or
set 0) in the work item's `context-budget.env`. Backlog L96.

**Modes.** The dying session chooses `--loop-mode interactive|handsoff` at
`--emit` (recorded as `launch.mode`); a human `touch work/<p>/.hands-off` or
`.interactive` overrides it, and the launcher refuses if both exist.
Interactive waits for **Enter** between sessions (a keypress, not a countdown)
and disables the stall guard.

### VS Code chats in a chain (`--runtime copilot-vscode`)

**Quick start** (local VS Code window; macOS verified, a Linux desktop untested,
remote windows unsupported, see the support matrix below):

1. Quit VS Code and start it from the Dock (or the OS launcher), not from an agent
   shell, so no session identity leaks into its chats. Open the workspace folder
   in a local window and trust it; sign in to Copilot.
2. Write the work item's `next-session.md` so each session ends by rewriting it
   for its successor (the launcher refuses an unchanged one: `launcher_unchanged`),
   and then runs `scripts/launch-next-session.sh <p> --emit` as its last action.
3. Optional, for unattended runs: put `IDE_SESSION_APPROVE=all` in
   `work/<p>/context-budget.env` (see "Approvals" below). Without it, the first
   tool approval prompt stalls the chain until `idle`.
4. From a normal terminal at the workspace root:
   `scripts/session-loop.sh <p> --runtime copilot-vscode --max-sessions <N>`.
   Add `touch work/<p>/.interactive` first to pause for Enter between sessions.

Each session is a new chat in that window, sent the canonical prompt with no
typing. The terminal shows `ide-session: bound seq=N`, `ended reason=staged`,
`verdict=staged seq=N`, and `verdict=cap` when the budget is used. Ctrl-C stops
the chain; a chat already running finishes in VS Code.

`code chat` returns at once, so under `--emit` the launcher stages a **session
driver** instead, and the supervisor waits on it like any child:

```sh
WORKSPACE_SESSION_PROJECT=<p> WORKSPACE_SESSION_SEQ=<n> scripts/vscode-chat-session.sh <p> <n> '<the canonical prompt>'
```

The driver runs `code chat -r -m agent "<prompt> [ide-session:<p>:<nonce>]"`
from the workspace root (routing follows that cwd, not window focus), then
waits. The workspace hooks tie the chat to the session through marker files in
`work/<p>/.ide-session/` (git-ignored; `scripts/hooks/ide-session-hook-lib.sh`):
the prompt-sent hook (`userPromptSubmitted`) claims `bound.json` and registers
the chat as session `<n>` (the number comes from the driver's `expect.json`,
never from env: a running VS Code keeps its start-time env); every stop writes
`stop.json`. Chats run on the Copilot CLI agent host, so the CLI-format config
(`.github/hooks/context-budget.json`, the `copilot` row) does this; VS Code
also fires `context-budget-vscode.json` for the same chat, and that row stands
down. The chat registers as `copilot-cli-<id>`; the launcher stages its
successor as a VS Code chat because `bound.json` names it. Attended (no
`--emit`), the command stays `code chat -r -m agent "<prompt>"`.

Hands-off, one prompt is one turn: the end of the chat's turn ends the
session. The driver's line names how (`ide-session: ended reason=<code>` or
`failed reason=<code>`, on stderr and in `.session-loop.log`); a failure exits
non-zero and the supervisor reports `broken reason=rc_nonzero rc=<code>`:

| Driver code | Exit | Means |
| --- | --- | --- |
| `staged` | 0 | the chat staged its successor and stopped (`stop=missing`: no stop came within `IDE_SESSION_SETTLE`) |
| `stop_door` | 0 | the session closed through the stop door → `quit_stop` |
| `turn_end` | 0 | hands-off turn ended with nothing staged → `quit_plain` (the chat stays open in VS Code) |
| `chat_deleted` | 0 | the user deleted the chat (its `~/.copilot/session-state/<id>/` vanished) → `quit_plain` |
| `code_missing` | 10 | `code` is not on PATH (`IDE_SESSION_CODE` names another binary) |
| `start_failed` | 11 | `code chat` exited non-zero |
| `no_start` | 12 | no chat bound within `IDE_SESSION_START_TIMEOUT`: VS Code not open on this folder, workspace untrusted, hooks off, or signed out |
| `idle` | 13 | hands-off and nothing touched the transcript or markers for `IDE_SESSION_IDLE_TIMEOUT`; `approval=pending` when a `permission.requested` has no answer |
| `supervisor_gone` | 143 | the supervisor was killed; the chat itself keeps running in VS Code |

A stop the context-budget hook blocks (STOP) keeps the driver waiting; in
interactive mode a stop does too, and there is no idle limit. The supervisor
skips its watchdog for the driver and runs it in the background, so a TERM to
the supervisor is handled at once.

Knobs (whole seconds; precedence: explicit env > `work/<p>/context-budget.env` >
global `context-budget.env` > default): `IDE_SESSION_START_TIMEOUT` (120),
`IDE_SESSION_IDLE_TIMEOUT` (1800, 0 = off), `IDE_SESSION_SETTLE` (60),
`IDE_SESSION_POLL` (2), `IDE_SESSION_CODE` (`code`). Each also has a driver flag.

**Approvals (opt-in, per work item).** An unanswered tool approval stalls the
chat until `idle`. With `IDE_SESSION_APPROVE=all` in `work/<p>/context-budget.env`,
the `preToolUse` hook in `.github/hooks/ide-session.json`
(`scripts/hooks/ide-session-pretool-hook.sh`) answers `allow` for the bound chat
only — that chat then runs any tool without asking, the same class of risk as an
unattended CLI session. Other chats are untouched, and no VS Code User setting is
changed. The same hook touches `bound.json` on every tool call, so a busy chat is
never read as idle. The opt-in is a convenience switch, not a security boundary: any
chat can edit `context-budget.env` (and `.github/hooks/`) without a prompt in
VS Code 1.149, so review changes to that line.

**Setup.** `code` on PATH (macOS: "Shell Command: Install 'code' command in
PATH"); this folder open and trusted in a **local** VS Code window, left open;
chat hooks enabled (`chat.useHooks`, committed in `.vscode/settings.json`);
Copilot signed in. **Start VS Code from the Dock or the OS launcher before
starting the chain.** If VS Code is not running, `code chat` starts it, and a
VS Code started from an agent's shell hands that shell's env to every chat — a
session identity and the chain's `WORKSPACE_SESSION_*` (live probe P8). The driver
scrubs those variables (`CLAUDE_CODE_*`, `CODEX_*`, `COPILOT_AGENT_SESSION_ID`,
`WORKSPACE_SESSION_*`, …) from its `code chat` call, but a VS Code someone else
cold-started from such a shell keeps them. Do not type in the supervised chat
during a hands-off chain. Try a chain interactive first:
`scripts/session-loop.sh <p> --runtime copilot-vscode --max-sessions 2` with
`touch work/<p>/.interactive`.

Where it runs (`work/ide-supervised-sessions/feasibility.md`): **macOS, local
window — supported**, every mechanism probed live on VS Code 1.149 (P1–P14),
and a live two-session chain passed interactive and hands-off (L2: 4 chats,
no approval prompts). **Linux desktop,
local window — untested.** **Remote windows — unsupported** (WSL, Dev
Container, SSH; P11/P12): the agent host runs on the remote side, the remote
`code` CLI has no `chat` subcommand (it exits 0 and starts nothing), so
nothing can start a chain's chats. **`code serve-web`** (the
browser IDE, `docs/runbooks/remote-ide.md`) counts as a remote window: unsupported
for the same reason (P15). No workaround is built. Workspace `.github/hooks` (the
context-budget hooks included) do run in remote chats, with two VS Code 1.149 traps
(P16): **serve-web** skips them when the folder is opened by a path whose letter
case differs from the disk (`developer` for `Developer`); `rcode` now sends the
on-disk spelling. **Dev Container** skips them because the agent host never
trusts `/workspaces/<repo>` (reported upstream: microsoft/vscode#352656). Unticking `security.workspace.trust.enabled` makes
them run, but that turns trust off in every window. WSL and SSH are untested.

**A supervisor change takes effect one invocation late.** `bash` runs the
script text it already holds, so an edit to `session-loop.sh` first applies to
the next start; the running chain finishes on the old code. Check
`git log -1 scripts/session-loop.sh` against the supervisor's start time before
diagnosing a surprising halt.

## What the chain tells you — signals and what to do

Every signal names its own remedy at the point it fires; this section adds
what a one-line message cannot carry.

| What you see | What it means | What to do |
| --- | --- | --- |
| `successor: NOT STAGED — this chain continues only if you stage one.`, from `record` or `register` | nothing is staged and this session is already at WARN or STOP under a live supervisor | stage one — the exact command is printed on the next line — or quit deliberately to end the chain |
| `CONTEXT BUDGET STOP: … It is not finished until step 6 has staged or launched your successor` (and the same clause at WARN) | the rollover is complete when the successor is staged or launched, not when the handoff is written | run `skills/session-rollover/SKILL.md` through step 6: under a supervisor, a bare `--emit` as the session's last act; otherwise launch as step 6 says |
| a page `blocked` — past its context budget with no successor staged | the chain is stranded; the supervisor will not invent a successor | finish the rollover (its closing step stages one) or quit deliberately |
| a page `staged_alive` — staged a successor and still running | the turn-end hook did not end the session that staged | check the runtime's turn-end hook wiring ("Vendor hook deployments") |
| `refused reason=not_owner` at `--emit` | this session is not the record's owner (never registered, or already rolled over) | `scripts/context-budget.sh register --project <p>`, then stage again |
| `refused reason=no_supervisor` at `--emit` | this session was started by a supervisor (`WORKSPACE_SESSION_LOOP=1`) but none is live — also the shape a sub-agent's shell sees, since it inherits the chain's env | start one (`scripts/session-loop.sh <p>`), roll over attached, or unset the four `WORKSPACE_SESSION_*` variables for a hand run |
| the supervisor refuses `chain_closed` | a session ended this chain on purpose | `--reopen`; `--reopen-only` to reopen without starting a supervisor |
| the supervisor refuses `relaunch_off` | this work item says it must not be run unattended | `--relaunch-override` |
| the supervisor refuses `checks_red` | a fast check fails on the main checkout, so every session would build on a broken tree; `failed=` names the checks | fix them (`scripts/run-checks.sh --fast --all`), or `--checks-override` |
| `broken reason=staged_invalid leg=spent` at start | the staged command was already run by hand | roll over from that session, or null `staged` by hand |

**`successor: NOT STAGED` stays silent** below WARN, without a live supervisor,
and for sub-agents — so not seeing it proves nothing. To know whether a
successor exists, read `staged` in `work/<p>/session-state.json`. Its second
limb matters: **a deliberate quit with nothing staged is a correct ending**, not
a fault; the supervisor records the close and refuses to restart the item until
`--reopen`.

## Verbs and reason codes

The canonical list. `scripts/tests/test-doc-consistency.sh` pins it both ways:
every word in backticks under "Verbs" is a `case` arm of `context-budget.sh` or
`fleet.sh`, every word in backticks under "Reason codes" is a code a lifecycle
script emits, and nothing the scripts emit is missing here. Exit codes: `check`
/`record`/`register` 0/1/2 = OK/WARN/STOP; every verb 3 = usage, 4 = refused
(`reason=<code>` on stderr, `key=value` detail on the same line); the
supervisor 0 = chain ended, 1 = broken. Legs and other detail after a code are
free-form and never a test contract. On a successful bind, `register` also
prints `inbox: pending=<n>` on stdout when the item's inbox holds n > 0
pending entries — a backup signal; the launcher's inbox step is the mechanism
(`docs/inbox.md` → "What the loop does with entries").

### Verbs

| Script | Verbs |
| --- | --- |
| `scripts/context-budget.sh` | `check` (measure; `--session-id` pins a named session), `register` (bind at start), `record` (measure + ledger line), `release` (end the owner's block), `close` (the stop door, `--check` dry-run), `supervised` (0 live / 1 not / 2 ambiguous), `watch` (poll + notify, hook-less runtimes) |
| `scripts/fleet.sh` | `children`, `dispatch-contract`, `dispatch-open`, `dispatch-close`, `dispatch-list` |

### Reason codes

| Emitter | Codes |
| --- | --- |
| record library (relayed by every writer) | `record_unreadable`, `schema_mismatch`, `record_unwritable`, `precondition_invalid`, `filter_invalid`, `filter_empty`, `lock_timeout`, `lock_unavailable`, `lock_lost`, `jq_missing` |
| register, binding outcomes (info) | `opened`, `filled`, `refreshed`, `adopted`, `minted`, `takeover`; a kept slot is `owner_live`, or `supervised` (a live supervisor refuses any change of owner but its own child's) |
| discovery without a runtime id var (every command that resolves its own session) | `ambiguous_artifact` (several live transcripts or registered sessions for this cwd; pass `--session-id` or `--transcript`) |
| release and close | `not_owner`, `ledger_shape`, `ledger_seq_mismatch` |
| launcher gates, in order | `chain_closed`, `runtime_path_unsupported`, `supervised_stage_only`, `no_supervisor`, `owner_live`, `not_owner`, `worktree_unsynced`, `launcher_stale`, `launcher_unchanged`, `ledger_shape`, `ledger_seq_mismatch`, `launcher_shape` (plus `schema_mismatch` and `jq_missing` first) |
| supervisor start | `relaunch_off`, `chain_closed`, `supervisor_live`, `stage_failed` (the bootstrap launcher refused without a code), `staged_invalid` (leg spent), `plan_invalid` (legs unresolved, ambiguous), `checks_red` |
| supervisor verdicts | `staged`, `quit_plain`, `quit_stop`, `cap`, `plan_closed` |
| supervisor broken | `rc_nonzero`, `logout`, `staged_invalid` (legs seq, staged, predecessor, by, lifetime), `no_own_measurement`, `stall`, `plan_invalid` (legs sync, check) |
| watchdog pages | `unidentified`, `blocked`, `staged_alive`, `silent` |
| `scripts/import-session-seq.sh` | `no_old_counter`, `counter_unreadable`, `seq_conflict` |
| hook dispatcher | `jq_missing` (stderr, exit 0, silent envelope on stdout) |

## Worktrees (workspace-root anchoring)

**Coordination state is keyed to the repository, never to a checkout**
(TADR-0006). Every script resolves `WORKSPACE_ROOT` through
`git rev-parse --git-common-dir` (the parent of the shared `.git`) when the git
root is this workspace, and through the script-anchored fallback otherwise, so
a script invoked from any git worktree reads and writes the **main
checkout's** `.context-budget/`, session records and ledger. Consequences:

- `register`/`record`/`release`/statusline/hooks behave identically in a
  worktree and in the main checkout.
- `launch-next-session.sh` invoked from a worktree first syncs the main
  checkout (no uncommitted `work/<p>/` changes, no unpushed commits, then
  `pull --ff-only`; `worktree_unsynced` on each), and launches from the main
  root.
- A live-ish run **from a worktree drives the main checkout's `work/`** — the
  supervisor and launcher included. Use a `git clone` of the branch in a
  scratch directory for that, never the worktree (the suites already run
  against temp directories). See `docs/operational-knowledge.md`.
- Fallback: outside a git repo, or when the git root is not this workspace,
  resolution reverts to the script-relative root — single-checkout behavior
  unchanged.

## Per-child sweep (`children`)

No runtime reports a subagent's context usage to its parent — the parent must
measure the child transcript artifacts directly (research R1). `children
[--parent-session <sid>] [--all]` does that sweep for Claude Code sessions
(the only runtime with a verified per-child artifact layout; anything else
dies loudly):

- Enumerates `<parent-artifact-dir>/<parent-uuid>/subagents/agent-*.jsonl`
  (direct children only — a child's own children are its business, R8) and
  measures each with a sidechain-*inclusive* variant of the Claude adapter: a
  subagent transcript's rows are all `isSidechain: true`, so the self-measure
  filter would silently degrade every child to a size estimate.
- **Escalation-only output:** only WARN/STOP children print (one check-style
  `agent= tokens= … status= age= type=` line each; `age` = artifact mtime age,
  the usual liveness signal; `type` = `agentType` from the `.meta.json`
  sibling). `--all` lists OK children too. Summary count goes to stderr.
- **Exit code = worst child status** (0 OK / 1 WARN / 2 STOP), so a parent
  can gate on the sweep exactly like its own `check`. Default parent is the
  current session; `--parent-session <sid>` sweeps another *registered*
  session's children.

What to do when the sweep escalates is the next section's R3 rule: roll the
child (fresh dispatch), don't resume it.

## Dispatching long-running children (`dispatch-contract` + dispatch records, R2–R4)

A child can't measure itself (D1 applies twice over — it has no hook wiring
and no envelope), and no runtime lets a parent reliably message a running
child. So child rollover rests on three portable rules, workable in every
runtime with no child handles at all (research §5/§8/§10/§11):

- **R2 — every long-running child is dispatched under a contract.**
  `dispatch-contract --report <path> [--brief <path>] [--gen <n>]` (the
  report path is required here; `dispatch-open` fills a default) emits the
  block to include in the child's dispatch prompt: checkpoint by appending a
  progress block to the report file at every work-unit boundary (the report's
  mtime doubles as the child's heartbeat), cap the final return at 15 lines
  with detail in the report, first return line from
  `DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT | ROLLOVER_NEEDED`,
  and — on a checkpoint request — flush and yield rather than push on. It
  also names the files to read first (`CONTEXT.md`, `GLOSSARY.md`, the work
  item's `README.md`/`next-session.md`/`decisions.md`; built-in Explore/Plan
  subagents start without `CLAUDE.md`), tells worktree children to commit work
  in progress at each checkpoint, asks for a `Remember:` section in the return
  (the parent routes it to `decisions.md` or `docs/operational-knowledge.md`),
  and requires a `DONE` return to quote its check command and output.
  `ROLLOVER_NEEDED` is only ever a *response* (to a checkpoint request, or to
  a WARN/STOP line pushed by the child's own runtime hooks), never the
  child's self-assessment. The subcommand is stateless, runtime-agnostic,
  and ASCII-only (dispatch prompts traverse `%q` and BSD sed in launch
  paths).
- **R3 — successor dispatch is the only rollover verb.** Resume is for
  *continuation* (e.g. SDD fix rounds), and every resume stacks history onto
  the child's transcript — the research's motivating 141.8K child was a
  resumed one. Before any resume, sweep (`children`); at WARN/STOP, ask the
  child to checkpoint, then dispatch a *fresh* child with `--gen N+1` (the
  contract then opens with "read the report file first; finish its open
  items"). Child WARN is the parent's decision, no human ask — humans are
  only consulted at the top level (R7).
- **R4 — the parent persists a dispatch record per task; generations are
  fenced.** `dispatch-open --project <p> --task <slug> [--report <path>]
  [--brief <path>] [--agent-type <t>] [--model <m>] [--effort <e>]
  [--agent-id <id>]` appends generation N+1 (status `open`) to
  `work/<p>/.agent-dispatch/<slug>.json` and emits the R2 contract for that
  generation in one step. Without `--report` it keeps the path an earlier
  generation recorded, else uses `work/<p>/.agent-dispatch/<slug>.report.md`
  (gitignored, beside the record) — never pass `--gen` here, it is computed from the
  record. Fencing: `dispatch-open` refuses while the previous generation is
  still open; close it first with `dispatch-close --project <p> --task
  <slug> --status <S>` (`S` = the five yield statuses, or `KILLED` — the
  parent's ruling on a hung/crashed child that never yielded; `--agent-id`
  merges at close once known). At most one live writer per report file, and
  the contract labels every appended block `[gen N]`, so the report reads as
  history across generations. `dispatch-list --project <p>` prints one
  `task= gen= status= report=` line per record and exits 1 while any
  generation is open — the drain check a rolling parent runs before its own
  rollover. Records are gitignored runtime state anchored to the workspace
  root (TADR-0006), same class as the session record.

The records are what make parent rollover fleet-safe: a successor parent
cannot resume the predecessor's children (resume is keyed to the dead
parent's session id), but it can `dispatch-list`, close orphaned open
generations `KILLED`, and re-dispatch each unfinished task fresh from its
recorded spec — `dispatch-open` hands gen N+1 the read-report-first clause
automatically. Without records, a parent rollover silently loses the fleet.

Task sizing is the cheapest prevention: scope child tasks so the expected
peak stays under WARN (the measured median child is ~67K; the tail is what
the sweep catches). Deferred to a later slice: drain mode (R6).

## Per-runtime adapters

Session formats are undocumented internals; each runtime gets one discover + one
measure function in the measurer (and one row in `scripts/hooks/context-budget-adapters.conf`
for its hooks) behind a fixed output contract, so format drift breaks one
function, never the skills/docs/hooks. Where parsing fails, the fallback is
always a bytes÷4 estimate (`method=estimate`), never "unsupported" — ±25% is
fine given the WARN→STOP margin.

| Runtime | Artifact | Signal | Fidelity |
| --- | --- | --- | --- |
| Claude Code | `~/.claude/projects/<cwd-slug>/$CLAUDE_CODE_SESSION_ID.jsonl` when that var is set (transcript basename = session id), else newest `.jsonl` in the slug dir (slug = cwd with `/` and `.` → `-`) | last main-chain `message.usage` sum of input + cache-read + cache-creation tokens; sidechain (sub-agent) rows excluded — they have their own windows | exact (verified 2026-07-22, this workspace) |
| Codex | `~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl` — pinned to `rollout-*-<id>.jsonl` when `$CODEX_THREAD_ID` is set (exported to every shell Codex spawns; equals the rollout UUID), else cwd-filtered newest-mtime fallback | last `last_token_usage.total_tokens` | exact (verified 2026-07-22, origin workspace); pin live-verified 2026-07-23 |
| Copilot VS Code | **Hook route (preferred, CONFIRMED working 2026-08-11):** the agent-mode hooks derive the `chatSessions/<id>.jsonl` path from the hook payload's `transcript_path` + `session_id` (`…/GitHub.copilot-chat/transcripts/<id>.jsonl` → `../../../chatSessions/<id>.jsonl`) and pass it as `--transcript` — no env var, works from the unsandboxed hook process; `.github/hooks/` is a default `chat.hookFilesLocations` location so the hook loads and auto-registers with no settings entry. **Terminal route (fallback):** `$VSCODE_TARGET_SESSION_LOG` when set (Copilot terminal sessions export it — on current builds a `debug-logs/<id>` dir whose basename is the session id), mapped to `~/Library/Application Support/<app>/User/workspaceStorage/<hash>/chatSessions/<id>.jsonl` (`<app>` = Code, Code - Insiders, VSCodium; `<hash>` found by grepping the workspace path in `workspace.json`) — deterministic, so it pins the live session even when a sibling's log is newer. Falls back to newest-mtime only when the var is unset (older builds), which can race. **Builds on the Copilot CLI runtime:** the payload's `transcript_path` is `~/.copilot/session-state/<id>/events.jsonl` and is used as is; the agent shell exports `$COPILOT_AGENT_SESSION_ID` (not `$VSCODE_TARGET_SESSION_LOG`), and discovery pins `${COPILOT_HOME:-~/.copilot}/session-state/$COPILOT_AGENT_SESSION_ID/events.jsonl` | last `"promptTokens":N` (chatSessions) or, in session-state `events.jsonl`, `"inputTokens":N` / `session.usage_checkpoint` `"prompt_tokens":N` (VS Code on the CLI runtime writes only the latter) — read the same way as Copilot CLI, flat `grep -o`, since these files reach 4–5MB with multi-MB single-line records and jq times out; all exact | exact (verified 2026-07-23, origin workspace; chatSessions promptTokens re-confirmed live 2026-08-06 on VS Code 1.132.0; `prompt_tokens` verified 2026-10-18 on real VS Code transcripts — before, they fell back to an estimate ~30% low) |
| Copilot CLI | root `${COPILOT_HOME:-~/.copilot}`; `session-state/<id>/events.jsonl` pinned via `$COPILOT_AGENT_SESSION_ID` (CLI ≥1.0.29, exported to shell commands), else newest-mtime across `session-state/` then legacy `history-session-state/` | last of `promptTokens`/`input_tokens`/`inputTokens`/`prompt_tokens`, each line cut at its first `"…Metrics":` key first — checkpoint and shutdown lines carry session-cumulative `inputTokens` there (before 2026-10-18 these were read, overcounting mid-session); else estimate | exact (verified 2026-08-05 against a live CLI 1.0.78 session in the `ai-workspace-template` deployment — 73.0k UI match; evidence: `work/automatic-session-rollover/smoke-test-copilot.md`. In this workspace, the V9d chain runs (`work/v9d-chain-probe/results.md`) registered live Copilot CLI sessions and wrote exact `copilot-cli` ledger rows). Turn 1 of a new chat (VS Code agent mode included) is always `method=estimate`, about 10K tokens low: the system prompt and tools are not in `events.jsonl`, and the first `prompt_tokens` is written at turn end. It is exact from turn 2 (2026-10-18 probe: 33,151 estimate vs 42,785 exact). Accepted: turn 1 sits far below WARN. |
| Gemini CLI | workspace `.gemini/telemetry.log` (local OTLP export, wired in tracked `.gemini/settings.json`), else `~/.gemini/tmp/<hash>/logs.json` | last response's input tokens from the telemetry log (`input_token_count` or OTel `gen_ai.usage.input_tokens`); chat logs carry no token counts → bytes÷4. The telemetry log is shared append-only across sessions, so `register` resets it — a new session never reads the previous session's counts | exact when the telemetry log has data (**unverified** against a live session); estimate otherwise |
| Antigravity (`agy`) | `${ANTIGRAVITY_APP_DATA_DIR:-~/.gemini/antigravity-cli}/brain/<id>/.system_generated/logs/transcript_full.jsonl`, pinned by `$ANTIGRAVITY_CONVERSATION_ID` (or the hook payload's `conversationId` + `transcriptPath`); no id var → no discovery, never a newest-mtime guess | last `PLANNER_RESPONSE` `input_tokens` + `cache_read_tokens`, via jq (tool output in `content` can quote those keys) | exact (fixture-verified; a real probe transcript measured 24,065 tokens, cache 90%; no live run yet against the committed `.agents/hooks.json`) |

**Which runtime, and which pid.** `--runtime auto` checks each runtime's own id
var first, because a runtime launched from another one's shell inherits the
outer runtime's vars (an `agy` started from Claude Code still sees
`CLAUDECODE`). The order is `ANTIGRAVITY_CONVERSATION_ID` >
`COPILOT_AGENT_SESSION_ID` > `CODEX_THREAD_ID` > `CLAUDECODE` (or
`CLAUDE_CODE_ENTRYPOINT`) > `CODEX_SANDBOX` (or `CODEX_HOME`) >
`OPENCODE_SESSION_ID` > `VSCODE_TARGET_SESSION_LOG`, then the newest artifact.
`register` finds the runtime's pid by walking up to a process whose name is the
runtime name. Antigravity (process `agy`) and sandboxed Codex (the sandbox
blocks `ps`) therefore record `pid: null`, and copilot-vscode never records one.
Liveness never relies on the pid: the artifact's mtime decides.

Non-macOS: the Copilot VS Code storage root differs (Linux `~/.config/Code/…`,
Windows `%APPDATA%/Code/…`); BSD `stat -f` already falls back to GNU `stat -c`;
replace the `osascript` notification in `watch` with `notify-send` or equivalent.

**Remaining limitation — gemini only.** The session-keyed registry (see
"Session registration" below) lets concurrent sessions of
any runtime coexist in one workspace, each measuring its own artifact. Gemini
is the exception: its exact counts come from the shared workspace telemetry
log, which is architecturally single-session-per-workspace. `register` guards
the boundary — a telemetry log another live session wrote to in the last 10
minutes is left alone, and the new session degrades to a chat-log bytes÷4
estimate. Explicit `--transcript` still overrides everything.

## How warnings reach the agent (layered, D8)

No single mechanism covers every runtime, so four layers overlap:

1. **In-band hook (all seven runtimes, incl. Copilot VS Code agent mode and Antigravity):** each
   runtime's own committed hook
   wiring pushes a WARN/STOP message into the agent's turn. Escalation-only
   (one WARN + one STOP per session), throttled to one check/minute, fails
   open — any hook error exits 0 (or emits the vendor's silent-JSON shape) so
   it can never block real work. All seven wirings ship committed — Claude
   Code's in `.claude/settings.json` (hooks + statusLine only; personal
   permissions stay in the gitignored `settings.local.json`, which
   `scripts/setup.sh` seeds from `.claude/settings.json.example`; never copy the `hooks` block
   into `settings.local.json`, or each copy fires once per event). Full
   per-runtime wiring/channel/friction breakdown: "Vendor hook deployments"
   below.
2. **Measured checkpoints in long-running skills (all runtimes):** `onboard-repo`
   records once per repo and `rlm` once per loop phase, then acts on the exit
   code — the only budget signal where no hook has spoken.
3. **Polling watcher (hook-less runtimes):** `watch` posts an OS notification on
   status escalation.
4. **Standing instruction:** the "Context Budget" section in `CONTEXT.md`
   (read by every runtime via the symlinked entrypoints).


## Vendor hook deployments

One dispatcher, `scripts/hooks/context-budget-hook.sh <runtime> <event>`,
produces every runtime's hook payload from the adapter table
`scripts/hooks/context-budget-adapters.conf` — one row per runtime: where the
session id and transcript come from, the measurer's `--runtime`, who runs
`register`, which vendor event measures each turn and with which output
envelope, which event ends a turn and how, and what a logout looks like
(TADR-0012). The shared core, `scripts/hooks/context-budget-hook-lib.sh`, holds
what must not drift between runtimes: the throttle (`CHECK_EVERY`, default
60s), escalation-only emission (one WARN and one STOP per session, tracked in
`.context-budget/hook-<runtime>-<session>.status`), the message text, and the
turn-end exit predicate (`staged.by` is this session, under `WORKSPACE_SESSION_LOOP=1`).
Fail-open throughout: any error exits 0 (gemini and antigravity: `{}`); a missing `jq` prints
`refused reason=jq_missing` on stderr before anything is parsed. The per-vendor
files beside the dispatcher are one-line shims onto it, kept so the committed
wiring below needs no edit.

| Runtime | Wiring file → shim | Check hook / envelope | Turn-end hook / action | Friction gate |
| --- | --- | --- | --- | --- |
| Claude Code | `.claude/settings.json` (committed; hooks + statusLine only — personal permissions live in the gitignored `settings.local.json`, seeded from `.claude/settings.json.example`; never copy the `hooks` block there or each hook fires twice) → `context-budget-claude-hook.sh`, `context-budget-stop-hook.sh claude` | `PostToolUse`: stderr text + `exit 2` | `Stop`: SIGTERM the agent once it staged | none — `SessionStart` runs `register` and `SessionEnd` runs `release` mechanically; opt-in `PreCompact` (`auto`) → `context-budget-precompact-hook.sh`; both need the payload's `transcript_path` and do nothing without it; `SessionStart`/`SessionEnd` act only on a Claude Code transcript (see below; Copilot CLI and Codex Desktop read this file too); every command self-resolves the repo root when `$CLAUDE_PROJECT_DIR` is empty |
| Codex | `.codex/config.toml` → `context-budget-codex-hook.sh` (`SessionStart` registers from the payload's `session_id` + `transcript_path`; `UserPromptSubmit` re-registers a missing record), `context-budget-stop-hook.sh codex` | `UserPromptSubmit`: `{hookSpecificOutput:{hookEventName,additionalContext}}` | `Stop`: SIGTERM | hash-based hook trust (see "Hook trust" below): an interactive run prompts once per repo; editing the hook command re-prompts; `codex exec` never prompts, so CI passes `--dangerously-bypass-hook-trust`. Untrusted hooks are skipped silently (no registration, no measurement), so the agent-side `register` stays the fallback |
| Gemini CLI | `.gemini/settings.json` → `context-budget-gemini-hook.sh` | `BeforeAgent`: JSON-only stdout, `{}` when silent | none — chains unsupported, attended rollover only | measures the workspace `.gemini/telemetry.log`; a successor's first-turn check can read the predecessor's last entry (accepted: gemini chains are human-launched) |
| opencode | `.opencode/opencode.json` `plugin` array → `.opencode/plugins/context-budget.js` → `context-budget-opencode-hook.sh` | `chat.message`: the plugin pushes a message part | `session.idle`: the dispatcher prints `exit`, the plugin self-kills | plugins are not auto-discovered — list it in `opencode.json`; the sqlite read has no size-estimate fallback |
| Copilot CLI | `.github/hooks/context-budget.json` → `context-budget-copilot-hook.sh` | `sessionStart`: `{additionalContext}`; also registers from the payload's `sessionId` | `agentStop`: SIGTERM, then `{decision:"block",reason}` at STOP | folder trust: hooks no-op unless the workspace is in `~/.copilot/config.json` `trustedFolders` (`scripts/setup.sh` seeds it; `check-dependencies.sh` warns) |
| Copilot VS Code (agent mode) | `.github/hooks/context-budget-vscode.json` → `context-budget-copilot-vscode-hook.sh` | `SessionStart`: `{hookSpecificOutput:{additionalContext}}`; also registers | `Stop`: `{decision:"block",reason}` on stdout at STOP, exit 0 — live on VS Code 1.149, stderr + `exit 2` does **not** block (`work/ide-supervised-sessions/feasibility.md` P3; the 2026-08 VS Code 1.132 finding was the opposite); no SIGTERM — the session's parent is VS Code itself | `.github/hooks/` is a default hook location, trusted workspace required; the wrapper resolves the repo root itself, needing no `$CLAUDE_PROJECT_DIR` (Copilot CLI ≥1.0.12 does set it for hooks on the CLI runtime, per its changelog). On the Copilot CLI runtime this file stands down (see below) |
| Antigravity (`agy`) | `.agents/hooks.json` → `context-budget-antigravity-hook.sh` (the command is `cd .. && scripts/hooks/…`, because agy runs a hook with cwd = the directory holding `hooks.json`) | `PreInvocation`: `{injectSteps:[{ephemeralMessage}]}`, JSON-only stdout, `{}` when silent; registers from the payload's `conversationId` + `transcriptPath` (there is no SessionStart event) | none — chains unsupported, attended rollover only | none: agy fires workspace hooks with no trust step (probed outside its `trustedWorkspaces`). It reads none of the other runtimes' hook files, only its own `.agents/hooks.json` |

**One Copilot config acts per event.** Copilot (the CLI, and VS Code agent
mode on the Copilot CLI runtime) fires `.github/hooks/context-budget.json`,
`.github/hooks/context-budget-vscode.json` and `.claude/settings.json` for the
same turn. The dispatcher lets only the CLI config act. A payload whose
`transcript_path` is a Copilot `session-state/<id>/events.jsonl` is ignored by
the `claude` row, and by the `copilot-vscode` row while
`.github/hooks/context-budget.json` exists. So one turn writes one stamp and one
registry record.

**Claude hooks act only on Claude transcripts.** Other runtimes read
`.claude/settings.json` too (Copilot CLI, Codex Desktop), so every Claude hook
command first checks that the payload's `transcript_path` is
`<config>/projects/<slug>/*.jsonl` (`budget_hook_is_claude_transcript` in
`scripts/hooks/context-budget-hook-lib.sh`) and does nothing otherwise — an
allowlist, so a new runtime that reads the file is refused by default.

**One registry name per Copilot session.** The name is canonicalised: a
`--runtime copilot-vscode` resolution whose artifact is under
`session-state/<id>/events.jsonl` (the Copilot CLI runtime) files as
`copilot-cli-<id>`, the record the
CLI hook config auto-registers. A twin record would own the work item under the
other name and refuse the same chat's next `register` as `owner_live`. VS Code's
Local harness (a workspaceStorage `chatSessions` artifact) stays `copilot-vscode`,
even with a leaked `COPILOT_AGENT_SESSION_ID` in its environment.

`stop_hook_active` guards every turn-end hook so a hook-continued turn never
sends a second SIGTERM. Support matrix (a mode is supported once its probe has
passed on the runtime): Claude Code — attended and supervised, verified;
codex — supervised, verified live (V9d; the first run needs the hook-trust and
command approvals); copilot-cli — supervised, verified live (V9d; the launcher starts Copilot
with an `--allow-tool shell(scripts/<name>:*)` rule per workspace script, plus `printf` and
`exit` (agents chain them to report exit codes), for that run only; start Copilot by hand with `scripts/copilot.sh [copilot args]` to get
the same rules (`scripts/lib/copilot-rules.sh`; probed live: a `script; printf … "$?"` chain
ran under the wrapper and was denied under plain `copilot -p`). Every Copilot CLI session in
the workspace, plain `copilot` too, also gets `.github/hooks/workspace-scripts.json`, a
`preToolUse` hook that answers `allow` for a lone `scripts/<name>` call — Copilot documents
only `deny`/`ask` there, `allow` was probed live — and stays silent on chains, pipes and
redirects: a hook `allow` approves the whole command with no per-part check, so the hook
never parses chains. Anything else, file writes included, still prompts — live, a session
with both asked once, for `script; printf … "$?"`, which the `printf` rule now covers).
Copilot in VS Code ignores `chat.tools.terminal.autoApprove` in workspace settings (live
check s16: both parts of a `scripts/plan.sh …; printf …` chain prompted), so
`.vscode/settings.json` carries that block as a reference copy — one anchored regex per
script plus `printf`/`exit`, checked per part of a chain — for User settings, where
`scripts/setup-vscode-rules.py` adds the missing ones (`scripts/setup.sh` offers it, y/N: User
settings cover every folder, so a same-named script in another repo is approved too; no auto-approve rule or hook covers the helper itself, `scripts/copilot.sh`, `scripts/remote-ide.sh` (its `up --accept-license` accepts a licence), or `scripts/vscode-chat-session.sh` (it starts a chat that may run unprompted) — `copilot_no_rule` in `scripts/lib/copilot-rules.sh` — so an agent that runs it is always asked first)
(live check s17: pasted there, the same chain ran with no prompt; those User settings also held
plain "always allow" entries for `scripts/plan.sh` and `printf`, so which rule matched is unproven);
answering "always allow" once per command saves the same kind of rule there; for both, the logout shape is not
captured (a logout reads as a plain quit, and reopening is one command); copilot-vscode —
supervised on macOS in a local VS Code window (the session driver, "VS Code chats in a chain"
above; probes P1–P14 and chained acceptance L2 live), Linux desktop untested, remote
windows (WSL, Dev Container, SSH, `code serve-web`) unsupported; gemini and
antigravity (`.agents/hooks.json`, no turn-end hook) — attended only. Codex
covers the CLI and the VS Code extension; Copilot covers the CLI and VS Code
agent mode. Of the committed hook configs, codex `SessionStart` and agy `PreInvocation`
are fixture-tested only, with no live run yet; copilot's turn-end hook ran live
in V9d, but whether its `sessionStart` hook or the agent's own `register` call
registered those sessions was not recorded.

### Hook trust

Codex and Copilot skip untrusted hooks **silently**: no prompt in headless
runs, no warning, no registration, no measurement. Until trust lands, only the
agent-side `register` and `record` measure the session. Antigravity has no trust
step.

- **Codex CLI:** trust is per hook command hash, stored in `~/.codex/config.toml`
  (`[hooks.state."<repo>/.codex/config.toml:<event>:0:0"] trusted_hash`). An
  interactive session prompts once; editing a hook command re-prompts.
  `codex exec` never prompts and skips the hooks unless run with
  `--dangerously-bypass-hook-trust`. Hook trust sits on top of **project
  trust** (`[projects."<repo>"] trust_level = "trusted"`, set by the first
  interactive run or `codex exec --trust`): an untrusted project's
  `.codex/config.toml` is never loaded, so even the bypass flag runs no repo
  hook. A new clone path needs both. Once both hold, the `SessionStart`
  `additionalContext` (e.g. the `sync:` line) reaches the agent — seen live,
  codex-cli 0.169.0.
- **Codex VS Code extension:** the same trust store, but the extension asks
  only *after* the turn that fired the hooks, so the first turns of a new repo
  run unhooked. Once granted, trust applies to chats already open; no restart.
- **Copilot CLI and VS Code agent mode:** folder trust. The CLI loads repo hooks
  only when the workspace is in `~/.copilot/config.json` `trustedFolders`
  (`scripts/setup.sh` seeds it); VS Code needs the workspace trusted.

**Migrating an existing workspace (pre-2026-08-29):** `.claude/settings.json`
used to be a gitignored per-user copy of the example. Pulling the commit that
tracks it silently overwrites the untracked local file. Save yours first
(`mv .claude/settings.json .claude/settings.json.bak`), pull, then fold
personal bits (permissions, MCP servers) into `.claude/settings.local.json` —
never the hook or statusLine blocks.

## Session registration

`register` writes `.context-budget/sessions/<runtime>-<session-id>.json`
(`runtime, session_id, artifact, project, registered_at, user`, plus `pid`,
`pid_start` and `supervisor_pid` when the process walk finds the runtime, and
`parent_session_id`, `depth`, `agent_id` for a child registered by its parent),
pinning the exact artifact — newest-mtime discovery is ambiguous under
concurrent sessions. The session id comes from the runtime's own env var first
(`CLAUDE_CODE_SESSION_ID`, `CODEX_THREAD_ID`, `COPILOT_AGENT_SESSION_ID`,
`OPENCODE_SESSION_ID`, `ANTIGRAVITY_CONVERSATION_ID`, `VSCODE_TARGET_SESSION_LOG`
basename; gemini has none → fixed id `workspace`), else from the artifact path. `check`/`record`
resolve-self: they read only their *own* registry record, never another
session's, and fall back to discovery. Precedence in every command: explicit
`--transcript` > own record > discovery. The Claude Code hook receives the
exact transcript path on stdin, bypassing both.

With no id var set, a command cannot tell which record is its own. If more than
one registered top-level session of the runtime is live in the cwd (its
artifact names the cwd and was written in the last 2 minutes), every
command that resolves its own session refuses `ambiguous_artifact` and names
`--session-id <own id>` (or `--transcript`); it never guesses the newest. A
Claude Code agent reads its own id from the `SessionStart` line in its context:
`register` prints `artifact=<…>/<session-id>.jsonl`, and the basename is the id.

**Phantom records.** Claude Code's VS Code extension pre-spawns idle sessions
whose `SessionStart` registers a transcript that is never written. `register`
and `record` delete any record whose artifact is still missing 60 minutes after
the record was last written (never their own record; the pid is not
consulted). Only those two commands prune. Read-only `check`, `check
--session-id`, `fleet.sh` and `attach-session.sh` still see a phantom until some
session registers or records. A pre-spawned session first used more than an hour
later has lost its record by then and simply registers again.

When `register` can bind a work item (see "Who owns a work item") it also
fills the record's `session` block, stamps `project` on the registry record,
and — for a `/clear` binding — prints the pending prompt on stdout. `release`
(the `SessionEnd` hook, claude) ends the owner's block; `close` is the stop
door. For Claude Code registration is mechanical: the `SessionStart` hook in
the committed `.claude/settings.json` runs `register` with the transcript path
from the payload at every start, resume and clear, and hook stdout is added to
the session context.

### Asking about another session — `check --session-id <sid>`

`check --session-id <sid>` answers about the session **named**, reading its
artifact out of the registry record: exit code and output are that session's.
It never guesses (an unregistered id is refused, exit 3) and never writes. The
caller is the supervisor's watchdog, which asks whether the child it watches is
past STOP. `record --session-id <sid>` also takes the pin: it is how an agent
shell with no id var records its own session when discovery refuses as
ambiguous. `register`/`release`/`close` refuse it.

## Ledger

`record` appends one JSON line per measurement to
`.context-budget/context-ledger.jsonl` — the safety net doubles as research
data (token growth per workflow phase, hot workflows, estimate-mode accuracy):

```json
{"ts":"2026-07-22T12:00:00Z","runtime":"claude","session":"<file>","tokens":91000,
 "method":"exact","threshold":200000,"status":"OK","cache_read_share":0.93,
 "label":"onboard-repo: api-service done"}
```

`cache_read_share` is the share of the measured context read from the prompt
cache (two decimals) — the number behind "Cache the prefix, vary the tail".
It comes from the runtime's own count: Claude `cache_read_input_tokens`, Codex
`cached_input_tokens`, OpenCode `tokens.cache.read`, Antigravity
`cache_read_tokens`. Copilot and Gemini don't
expose one, so they write `null`; it is never estimated. Rows written before
the field existed lack it. `check`/`record` show the same number as `cache=NN%`
(`cache=-` when absent), just before `artifact=`, which stays last.

The ledger is **gitignored** (machine-local telemetry, same class as
`.gemini/telemetry.log` and the session record): hook appends would
otherwise dirty the tree every session. It is not regenerable — when mining it
for analysis, commit a deliberate dated snapshot, never the live append-file.

## Known limitations

- Copilot **VS Code** measurement (`copilot_vscode_measure`) was live-verified
  2026-08-06 (VS Code 1.132.0, chatSessions `promptTokens`), along with the
  agent-mode hooks and `code chat` seeded launch
  (`work/automatic-session-rollover/issues/01-vscode-agent-mode-hooks.md`).
  The CLI adapter was live-verified 2026-08-05 (template deployment; see the
  adapter table above).
- Gemini CLI: the tracked `.gemini/settings.json` enables local-file telemetry
  (`target: local`, no data leaves the machine, `logPrompts: false`), and the
  adapter reads the last response's input-token attribute from
  `.gemini/telemetry.log` (`input_token_count` legacy / `gen_ai.usage.input_tokens`
  semconv) as an exact count. Wiring verified live (a run in this workspace
  produced the log); the parser is fixture-verified for both spellings but not
  yet against a real *successful* Gemini response — blocked on auth on the
  origin machine (personal-OAuth tier discontinued for gemini-cli; needs a
  `GEMINI_API_KEY`, see `docs/operational-knowledge.md`); sessions outside this
  workspace still fall back to the bytes÷4 estimate. The log accumulates across sessions in the workspace,
  so under concurrent Gemini sessions the last entry may belong to the other one.
- Auto-detection (`--runtime auto`) prefers env-var evidence (order under
  "Per-runtime adapters") then newest artifact — with several runtimes active,
  `register` or pass `--runtime`.
- The hook checks at most once per minute — a single huge tool result can
  overshoot the threshold between checks.
- Estimates (bytes÷4) drift on binary-heavy or highly-compressed transcripts.
