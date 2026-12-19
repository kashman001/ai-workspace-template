---
name: session-rollover
description: 'Roll work over to a fresh session through a pruned handoff when the context budget hits WARN/STOP: reflect, flush, handoff.md, next-session.md, then stage or launch the successor.'
disable-model-invocation: true
---

# session-rollover

The session is approaching or past the **dumb zone** — the point
(`CONTEXT_DUMB_ZONE_TOKENS` in `context-budget.env`, currently 200K tokens)
where LLM quality degrades regardless of advertised window size. Roll the work
over to a fresh session *deliberately*: decide what the next session loads,
instead of letting automatic compaction decide.

Runtime-neutral: any agent runtime that can run shell commands and edit files
(Claude Code, Codex, Copilot CLI, Copilot in VS Code, Gemini CLI) can follow
these steps. Every load-bearing step is a script with an exit code: `0` pass,
`4` refused with `reason=<code>` and the one command that repairs it. You do
not need to remember the rules — run the script and read the code.
`docs/context-budget.md` is the reference for other occasions.

## When to invoke (trigger policy: WARN asks, STOP goes)

- **STOP** (tokens ≥ `CONTEXT_DUMB_ZONE_TOKENS`, exit code 2, or a hook STOP
  message): finish only the current *atomic step* — nothing new — then run this
  **without asking**. Mid-discussion, the atomic step is the current exchange:
  answer the user's message first, then roll over, carrying the live question
  verbatim into the launcher's START HERE so the successor re-poses it.
- **WARN** (exit code 1, or a hook WARN message): finish the current *work unit*
  **only if it is small** (a doc edit, a review pass, bookkeeping — not an
  implement+test+commit unit). Then: under `ROLLOVER_RELAUNCH=manual` or `off`
  ask the user "roll over now?"; under `auto` roll over without asking. If the
  user says not to, write ahead through the WARN→STOP grace window (the
  standing discipline below, at every natural pause) so the eventual STOP
  rollover is cheap. The rollover itself costs 10–20K tokens (TADR-0016), so
  WARN leaves room for one small closing unit at most.
- **Pre-flight at work-unit boundaries:** before *starting* a major unit
  (implement+test+commit-scale work — observed cost 50–130K tokens), run
  `record` and check headroom. If current tokens + the unit's likely cost
  exceed the STOP threshold, roll over **first**.
- The user asks to roll over / hand off to a fresh session.

**Write-ahead is the standing discipline, not a WARN-time fallback:** route
learnings and decisions to their disk homes at incident time, and bring the
ledger/launcher current at each work-unit boundary, so steps 2–3 below are a
sweep for what slipped, not the primary capture.

Never roll over mid-atomic-step (half-written file, unresolved merge, mid-migration).

**Hook-less cadence fallback:** in runtimes with no in-band WARN/STOP push, the
signal only arrives when you run `record` — in an extended discussion, run
`scripts/context-budget.sh record` every ~10 exchanges so STOP can't pass unnoticed.

## Which boundary skill? (first yes wins)

1. Context-budget WARN/STOP signal (hook message, or `context-budget.sh` exit code
   1/2)? → `session-rollover` (this skill).
2. Deliberate end of a work chunk, budget OK? → `checkpoint` (it ends the session
   through the stop door, `scripts/context-budget.sh close`).
3. Both true? → `session-rollover` — measurement wins; fold `checkpoint`'s step-1
   reconciliation (backlog, memory, docs, promotions) into steps 2–3 below.

## Steps

1. **Record the start, look at the state.**
   `scripts/context-budget.sh record --label "rollover start: <trigger>"`, then
   `git status --short` (untracked/uncommitted `work/` state that never gets
   committed silently strands the next session) and
   `grep -n '^# Session Handoff' work/<project>/handoff.md`. If the ledger holds
   more than one block, move all but the newest to the top of
   `work/<project>/handoff-archive.md` (newest-on-top there too; blocks only,
   no title line — the pre-commit ledger check refuses one) — you own the
   archive step. Your own session number is the one in your bootstrap prompt;
   the record (`work/<project>/session-state.json`, field `seq`) holds the same
   number, and `scripts/launch-next-session.sh <project> --check` will tell you
   if the two files you are about to write disagree with it.
   *Done when:* `handoff.md` holds at most one block before you add yours, so
   two stay live after.

2. **Reflect — route conversation-only learnings to disk.** Anything learned this
   session that lives only in conversation is unrecoverable after rollover. Route
   each item to one of three homes:
   setup-time/environment → `scripts/setup.sh` / `scripts/check-dependencies.sh` /
   `.env.example` / `docs/workspace-setup.md`; operational knowledge →
   `docs/operational-knowledge.md`, classified first per
   `skills/checkpoint/SKILL.md` → "Classify before you write" (distilled anchor
   in `CONTEXT.md` only if broadly load-bearing); code-pointer learnings → the relevant doc/skill WITH a
   `repo/path:line` (or symbol) pointer. Decisions with a rejected alternative →
   `work/<project>/decisions.md` (the `decision-log` skill). Also update, where
   the session produced them: glossary rows, skill corrections, repo-context
   docs. For observations not obviously durable, park each as a one-line entry
   under `Learnings:` in the handoff block. A parked learning is promoted to a
   durable home the *second* time it bites (grep `handoff*.md` for a prior
   strike); single events die in the archive — the right fate for them.

3. **Flush — make disk fully current.** Update state/tracker files the session was
   maintaining, including the `**Status:**` line in `work/<project>/README.md`
   (then `scripts/board.sh --write-readme` regenerates the `work/README.md`
   table); commit per convention or explicitly note uncommitted work in the
   handoff; verify any sub-agent-claimed outputs actually exist on disk
   (summaries are hints, not facts). (No-git workspace: saving the files IS the
   flush.)

   If a plan is open (`scripts/plan.sh status` exits 0 and says `open`), run
   `scripts/plan.sh sync` first so the launcher's Position block is fresh. Then,
   if the current node is unfinished (`doing`, or a `todo` you had begun), split
   it so the node stays the unit of accounting: the done part keeps the id, a
   remainder node `<id>-b` carries the rest in the same wave with the same
   edges and `sessions`. The split is existing verbs plus three file edits
   under `work/<project>/plans/<plan>/nodes/` — shown for node `07-spec` in
   wave 3; every write verb takes `--session <n>`:

   1. `scripts/plan.sh show 07-spec --json` — note `wave`, `kind`, `tier`,
      `blocked_by`, `sessions`, and `check`, `loop`, `parallel`, `leaf`,
      `isolated` where set.
   2. `scripts/plan.sh add spec-b --wave 3 --kind work --tier frontier
      --blocked-by 06-reconcile-write --title "Write the spec (remainder)"` —
      the same wave, kind, tier and blockers; pass `--check`, `--loop`,
      `--parallel`, `--leaf`, `--isolated` when the node has them (the
      acceptance check moves to the remainder).
   3. `add` numbers the new file after the wave's reconcile node, which
      `check` refuses (`reconcile-last`), so give it the origin's number:
      `mv nodes/10-spec-b.md nodes/07-spec-b.md`, set `id: 07-spec-b`, and set
      `sessions:` to the origin's list (`[2]`). Write its Goal and Acceptance
      from what is left.
   4. Every node whose `blocked_by` lists `07-spec` also gains `07-spec-b`
      (`grep -l '07-spec' nodes/*.md` finds them; edit the list).
   5. Delete the `check:` line from `07-spec` (its check now lives on the
      remainder), then `scripts/plan.sh done 07-spec` (`--force` if it was
      still `todo`) and append the Log line naming the split:
      `- s<n> · split at rollover: remainder in 07-spec-b`.
   6. `scripts/plan.sh check` (silent) and `scripts/plan.sh sync`.

   Reconcile and hitl nodes are never split — a reconcile node is the wave's
   join, a hitl node is one person's tick; leave them as they are.

4. **Write the new handoff block** in `work/<project>/handoff.md`, where
   `docs/work-directory-conventions.md` → "Writing a ledger block" says
   (directly below the PURPOSE comment's closing `-->`, above the blocks already
   there). Its heading carries **your own** session number:
   `# Session Handoff — <N> (<YYYY-MM-DD>): <one-line summary>`; the launcher
   refuses `ledger_seq_mismatch` if it does not.
   *Backward-looking*: what happened, what shipped, where things stand. Use the
   document structure from `skills/handoff/SKILL.md` (summary, repos worked on,
   decisions, current state, open questions, next steps, key files). Contract:
   reference artifacts by path/URL (never duplicate their content); a
   **suggested skills** section for the next session; optional `Learnings:`
   line-list (step 2); an `Inbox:` line naming each inbox entry this session
   closed and its disposition (`done` or `declined`, with the note), or
   `Inbox: none closed`; redact secrets/PII.
   *Done when:* `scripts/check-ledger.py work/<project>` exits 0 and the top
   block carries today's date and your own number.

5. **Write `work/<project>/next-session.md`** — *forward-looking and deliberately
   pruned*, REPLACING the old content (the launcher refuses `launcher_unchanged`
   if the file's hash is what it was when you registered):
   - **Mission** — the goal, one paragraph.
   - **Read these, in order** — the *smallest sufficient* set of file pointers.
   - **Do NOT reload** — settled side quests and dead ends, each with a one-line
     why, so the next session doesn't re-litigate them.
   - **State snapshot** — branch, uncommitted work, running processes, open items.
   - When the item has a plan, keep the `<!-- plan:begin position -->` …
     `<!-- plan:end position -->` block, even after the plan closes —
     `scripts/plan.sh sync` writes into it, and the next plan's sync refuses
     a launcher without it.
   - **>>> START HERE <<<** — the heading the bootstrap prompt names. Step 1
     is always `scripts/context-budget.sh register --project <project>`
     (the successor started by the launcher is already bound by the env pair; an explicit
     register is harmless and is the only way an ad-hoc start binds). Step 2,
     never skipped, is the inbox: run `scripts/inbox.sh list --project <project>`
     and handle every pending entry before the rest of START HERE. Write it as
     its own step, independent of `register` — the auto-register hook discards
     `register`'s output. Copy this rule into the step too: a pending `steer`
     overrides START HERE; the session changes its own work to match, and the
     next launcher it writes. Then the concrete next steps. **Anything
     mandatory goes here, not only in Mission** — the bootstrap prompt sends
     the successor to this block. What the loop does with each kind of entry,
     and when to close it: `docs/inbox.md` → "What the loop does with entries".

   Under `handsoff` mode the launcher must carry only **position** — "ticket 4 of
   9, 3 done" against a named spec, plan, or ticket path. Over a 10-session
   unattended chain a re-narrated mission is a telephone game; disk anchors facts
   but not intent.

   **If the mission needs the user, say what the successor does with nobody
   there.** Write both halves: a **no-human-in-the-loop** clause — what to do
   unattended (prepare the material, commit it, stop with the question still
   open) versus what must wait for a person — and, when the mission *is* the
   conversation, `ROLLOVER_RELAUNCH=off` in `work/<project>/context-budget.env`
   (or `manual` if a human is watching), so the rollover hands back a
   paste-ready prompt instead of launching a successor into a question only a
   person can answer.

   *Done when:* `next-session.md` describes only the next session's mission —
   replaced, not appended to — and its START HERE opens with the register and
   inbox steps.

6. **Run the launcher.** It checks both files, advances the number, and launches
   or stages the successor in one atomic write to the record. First:

   ```sh
   scripts/launch-next-session.sh <project> --check
   ```

   Exit 0 means every gate passes. Exit 4 prints `refused reason=<code>` and the
   fix; the codes you can meet here, in the order they are checked:

   | Code | Meaning | Fix |
   | --- | --- | --- |
   | `chain_closed` | a session ended this chain on purpose | `scripts/session-loop.sh <project> --reopen` (a human's call) |
   | `supervised_stage_only` | a supervisor is live — a supervised chain is staged, never launched | use `--emit` (below) |
   | `no_supervisor` | you were started by a supervisor but none is live now | start one, or roll over attached; from a sub-agent's shell, unset the four `WORKSPACE_SESSION_*` variables — they are inherited from the parent's chain |
   | `owner_live` | another live session owns the item | roll over from it, or `scripts/context-budget.sh register --project <project> --takeover` |
   | `not_owner` | you never registered against this item, or already rolled over | `scripts/context-budget.sh register --project <project>` |
   | `worktree_unsynced` | invoked from a worktree with uncommitted/unpushed `work/<project>/` changes | commit and push first |
   | `launcher_stale` | git holds a newer `next-session.md` than this checkout | merge/pull it, or `--skip-freshness` |
   | `launcher_unchanged` | step 5 not done | write the successor's launcher |
   | `ledger_shape` / `ledger_seq_mismatch` | step 4 not done, or the top block is not yours | fix the ledger block |
   | `launcher_shape` | the launcher has no `START HERE` heading | add one, e.g. `## >>> START HERE <<< — First actions` |

   Then decide whether you are supervised — **from disk, not from the
   environment** (a forked agent does not inherit the env; the query reads the
   record's `chain.supervisor` and checks the process is alive):

   ```sh
   scripts/context-budget.sh supervised --project <project>
   ```

   | Exit | Meaning | What you do |
   |---|---|---|
   | 0 | supervised | **stage** — `--emit`; do not launch |
   | 1 | not supervised | launch: `--clear` (same process, preferred) or a plain call (fresh process) |
   | 2 | ambiguous | **stage anyway** (a spurious staged command is harmless, a missing one strands the chain), and say so in the handoff |

   Exit 3 means the query itself was malformed; fix it and ask again. The
   launcher runs the same query and refuses `supervised_stage_only` on exit 0
   only, so getting this wrong costs one turn and a loud error, never a forked
   chain.

   **Supervised (stage).** Record completion first —
   `scripts/context-budget.sh record --label "rollover complete: <project>"` —
   because the turn-end hook ends your session at the end of the `--emit` turn,
   so nothing sequenced after staging would run. Then:

   ```sh
   scripts/launch-next-session.sh <project> --emit \
     --loop-mode <interactive|handsoff> --loop-reason "<why you rolled>"
   ```

   **This is the last thing you do.** `--emit` writes the successor's command
   into the record's `staged` block (and prints it as `cmd: …`); the supervisor
   consumes it, and your runtime's turn-end hook sees `staged.by` is you and
   ends your session at the turn boundary. There is no sentinel, no
   confirmation step, nothing to write afterwards. Choose `--loop-mode` by what
   the moment is: `interactive` — you were mid-conversation with a human; the
   successor re-poses the open question (carry it **verbatim** in the launcher)
   and the supervisor waits for Enter between sessions; `handsoff` — you were
   mid-execution; the launcher carries only *position*. A human `touch
   work/<project>/.hands-off` or `.interactive` overrides you; do not check for
   those files yourself; when one overrides your `--loop-mode`, `--emit`
   prints a notice naming it.

   **Not supervised — `--clear` (Claude Code only, same process).**
   `scripts/launch-next-session.sh <project> --clear` puts the bootstrap prompt
   into the record's `launch.pending` with this process's pid, and tells you to
   press `/clear`. **An agent cannot press `/clear`** — say so to the user; that
   keystroke is the one manual step. On `/clear` the `SessionStart` hook's
   `register` matches the pid, binds the new session id to the open launch, and
   prints the prompt into the cleared context: the human presses `/clear`, then
   types `go` — a cleared session does not start a turn on its own (probed
   2026-10-15, claude 2.1.300). Keeps the login and the connected MCP servers. Refused
   `runtime_path_unsupported` off claude or when your registration recorded no
   pid.

   **Not supervised — a fresh process.** `scripts/launch-next-session.sh <project>`
   (with `--runtime <rt>` to hand the work to another runtime, or when the
   successor needs a different MCP fragment — a running session cannot attach a
   new server). Under `ROLLOVER_RELAUNCH=off`, or from a tool shell (no
   terminal), it prints the ready-to-run line (`run: WORKSPACE_SESSION_PROJECT=<p>
   WORKSPACE_SESSION_SEQ=<n> claude …`) instead of executing it; tell the user where it
   is. **A committed `ROLLOVER_RELAUNCH=auto` IS your authorization to launch
   the successor. Do not ask for permission.** Before concluding you *cannot*
   launch, run `--dry-run` and read what it prints — a believed blocker is not a
   blocker until the dry-run confirms it. "I need input from the user" is
   expressed by rolling over (interactive mode under a supervisor; the question
   verbatim in the launcher's START HERE otherwise), never by declining to
   launch, which burns the handoff you just wrote.

   Either path prints the bootstrap prompt, which is the whole handoff if
   nothing was launched:

   > Work item <project> - rollover session #N+1. Read
   > `work/<project>/next-session.md` and continue from **>>> START HERE <<<**.

   A hands-off successor whose supervisor ends silent sessions also gets one
   sentence naming that limit; an interactive one never does.

   *Done when:* the successor is staged (`--emit` printed `cmd: …`), launched,
   pending a `/clear`, or its `run:` line / prompt is in front of the user.
   `--check` exiting 0 before that is the gate for the ledger block, the
   launcher file and ownership together.

### Signals you can meet while running this rollover

- **`successor: NOT STAGED` in your own `record` output** — you are under a
  live supervisor, at WARN or STOP, and step 6 has not staged. Stage with the
  command the message prints on the next line, or quit deliberately to end the
  chain (a correct ending, not a fault — but one-way: the supervisor refuses to
  run that item again until someone passes `--reopen`).
- **`refused reason=not_owner` at `--emit` after a resume** — a resumed
  conversation (IDE restart, `--resume`) gets a NEW session id, and if the old
  one already staged or launched, the record's owner slot is open. Whoever
  registers against it becomes that session (no number is spent): run
  `scripts/context-budget.sh register --project <project>` and continue from
  the launcher file, or let the staged successor run. Never re-roll on top.

Full signal list, including the pages a human gets while you are running:
`docs/context-budget.md` → "What the chain tells you".

## Guardrails

- **Specialized workflow state files win.** If a skill (onboard-repo, rlm, …) keeps
  its own state/handoff files, they stay authoritative — so **update THOSE as the
  source of truth** before you write the rollover artifacts, and keep
  `handoff.md`/`next-session.md` as thin pointers to them, never a fork of their
  content.
- Prefer **file pointers over content summaries** — a summary spends the next
  session's budget on possibly-stale prose; a pointer lets it demand-load.
- **No secrets** in any rollover artifact.
- If no `work/<project>/` directory fits the current work, ask the user where
  to persist rather than inventing a location (per CONTEXT.md content-boundary
  rules).
- **Never edit `work/<project>/session-state.json` by hand.** The launcher,
  `register`, `release`/`close` and the supervisor are its only writers; a
  hand edit is how a chain ends up refusing `staged_invalid`.

## Common rationalizations

Each of these has stranded or bloated a rollover in this workspace.

| Rationalization | Reality |
|---|---|
| "WARN is only a warning; I can fit one more unit" | The rollover needs its own room (its cost is under "When to invoke"). Rollovers put off until STOP finished at 170–190K, inside compaction range. Wrap up at WARN. |
| "The handoff is written, so the rollover is done" | It is done when the successor is staged or launched. One supervised session recorded completion, skipped the staging step, and its chain sat idle for about five hours with no notice. |
| "I'll add this session's progress to `next-session.md`" | The launcher is replaced each rollover, never appended to; what happened goes in the ledger. Mixing the two is the main reason context grew from session to session. |

## Outputs

- Ledger entries bracketing the rollover (`.context-budget/context-ledger.jsonl`);
  learnings routed; disk fully current.
- `work/<project>/handoff.md` and `next-session.md`; the record advanced
  (`seq` + 1, `launch.predecessor` = you, `rolled_over`).
- The successor: staged (`staged` in the record), pending a `/clear`, running
  attached, or a paste-ready prompt.

End by telling the user how the successor starts (don't `/compact` — rollover
replaces compaction): under a supervisor, that it starts on its own; for
`--clear`, that they press `/clear` and the prompt is seeded for them; for a
fresh process, the terminal it runs in, or the printed `run:` line / pasted
prompt if nothing was launched. Then run `scripts/sync-check.sh`; relay any
`AHEAD`/`DIVERGED` line with a reminder to push before the successor runs on
another machine — never push yourself.
