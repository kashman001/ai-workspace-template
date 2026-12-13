# Harness audit: `scripts/`

Produced by `/claude-api harness-audit` on 2026-12-12, across three sessions (work item `harness-audit-scripts`). Report only: no file other than this one was changed.

## Scope and assumptions

- **Project root:** `/Users/kashif/DevStuff/ai-workspace-template` (the working directory and git root). **Audited scope:** `scripts/`. Two files outside it were read because the scripts load them or because they record where a value came from: `context-budget.env`, which every budget script sources, and `work/context-decay/threshold-research.md`, the measurement behind the thresholds. No other file outside `scripts/` was audited.
- **Target model:** `claude-opus-5-5`. It is the default for new work, and the threshold research found that all 41 Claude transcripts kept for this repo used it. Per-model facts come from the skill's `shared/model-migration.md` → "Migrating to Claude Opus 5.5".
- **What kind of harness this is.** Nothing in `scripts/` calls the Messages API. The Claude route is **Claude Code driven from outside**: a supervisor (`session-loop.sh`) runs a chain of `claude` CLI sessions; a launcher (`launch-next-session.sh`) writes each successor's bootstrap prompt; a measurer (`context-budget.sh`) and hooks (`scripts/hooks/`) read token counts from the transcripts and inject WARN/STOP text; `fleet.sh` hands contracts to sub-agents. Request settings (thinking, `effort`, `max_tokens`, `tool_choice`, caching, retries, compaction trigger) belong to Claude Code, not to these scripts, so the rows of the guide that cover them do not apply.
- **Other providers (not audited):** `scripts/jev.sh` calls TypeSafe's Jev endpoint, which is not Anthropic. Its 60 s timeout and 32K-token request limit were not assessed. The adapter rows for codex, copilot, copilot-vscode, gemini, opencode and antigravity in `scripts/hooks/context-budget-adapters.conf` were also skipped. Only the `claude` row and the code shared by every runtime were audited.
- **Provenance:** taken from `git blame`, `git log` and `git log -1` on each location, run in a follow-up session after the guide's git pre-checks passed (`.git` is a real directory owned by the user, no symlinks inside it, no commondir/alternates/.mailmap; git 2.54.0). Commit IDs are given under each finding's **Tuned for**. The guide's fixed commands do not follow renames, so F4's and F5's code is traced only to the commit that moved it into its current file.
- **Logs:** the live ledger (`.context-budget/context-ledger.jsonl`) holds 18 rows from 9 sessions, 2026-12-07 to 2026-12-13, all `claude`, all at STOP 200K: 7 OK, 8 WARN, 3 STOP. The peak per session was 234K, 207K, 196K, 184K, 181K, 171K, 159K, 138K and 118K. Two of the 9 sessions passed STOP, and five more passed WARN. The older 774-row count in `threshold-research.md` (2026-12-06) came from before the ledger was rotated. Counted with `jq`; no line is quoted.
- **Transcripts:** with the user's approval, I measured the 5 most recent Claude Code transcripts under `~/.claude/projects/-Users-kashif-DevStuff-ai-workspace-template/`, leaving out this session's own. I used `jq` only and quote nothing. Each covered 2–7 minutes from first to last entry and reached a peak of 144K–237K tokens. The longest gap between consecutive entries was 182 s; no gap went over 300 s. None had sidechain (sub-agent) entries. The evidence appears under F3 and F4. Five short sessions are a small sample, and they include no long `xhigh`/`max` turns.
- Env, credential and key files, coding agents' settings files and MCP server entries were not audited, and any search match in them was discarded, so check any setting or model ID kept only there.
- This audit covers harness code. `/claude-api prompt-audit` covers prompt text: the WARN/STOP wording, the dispatch-contract prose, `CLAUDE.md`, and the skills.

## Highest-impact findings

1. **Session rotation at 200K on a 1M-window model (F1).** The supervisor ends sessions and starts fresh ones at a fixed context size. Each restart costs about 52K tokens to reload context plus 10–20K to write the handoff. The value is measured on Opus 5.5 (one probe, flat to 300K) and stays as it is. The open question is the mechanism: one long session that Claude Code compacts near 367K has never been compared with the rollover chain on real agent tasks. The research itself names this as its main gap. This audit session is an example: it got STOP at about 204K partway through a single task.
2. **Resume or compact silently unbinds a manually bound session (F8).** The SessionStart hook runs `register` for every start source. A session bound with `register --project` that is later resumed or compacted registers again with no project, and its registry record loses the work item. After that, per-item thresholds, the successor advisory and the status line stop applying, and `release` at SessionEnd does nothing. The diff proposes keeping the binding while the item still names this session as its open owner.
3. **Run-ending limits the model never sees (F2).** The chain cap (`SESSION_LOOP_MAX_SESSIONS=10`) and the stall limit end chains, but the bootstrap prompt never mentions them. The diff proposes showing the cap, as a change to test.

**Counts per group:** H1 1 · H2 0 · H3 4 · H4 2 · Group 4 (request settings / architecture) 1. Confidence: Medium 4 (3 `measure`, 1 `rewrite`), Low 4 (`flag`). Two diff hunks, both behavioral.

## Inventory

- **Loop:** `session-loop.sh`, the supervisor. Its limits: chain cap `MAX_SESSIONS=10`; `MIN_LIFETIME=60` s; `STALL_LIMIT=3` hands-off sessions without progress; `ALARM=900` s, doubling up to `ALARM_MAX=3600` s; `KILL_AFTER=14400` s of transcript silence. A logout is detected from the transcript. Exit verdicts: quit, cap, stall, plan_closed, broken.
- **Turn-end exit:** the `Stop` hook sends SIGTERM to the agent once the agent has staged a successor (`context-budget-hook-lib.sh:128-163`).
- **Context management:** fixed thresholds WARN 160K / STOP 200K (`context-budget.env:19-20`), measured from the last usage record in the transcript (`context-budget.sh:292-303`). The checks run at most once every 60 s and speak only when the status escalates. An opt-in PreCompact block (`CONTEXT_BLOCK_AUTOCOMPACT`, off by default).
- **Injected text:** WARN/STOP messages through PostToolUse exit 2 (`context-budget-hook-lib.sh:97-104`, `context-budget-hook.sh:162`); SessionStart registration output with a token count and the threshold (`context-budget.sh:1057`); the successor advisory on `record`/`register` (`context-budget.sh:639-660`); a one-time `/clear` seed prompt (`context-budget.sh:932-955`).
- **Sub-agents:** the `fleet.sh` dispatch contract (generation N, report file, return statuses including `ROLLOVER_NEEDED`); children are graded against the parent's thresholds (`fleet.sh:160-186, 194-238`).
- **Session start and resume:** `register` rewrites its own record and binds the work item with a compare-and-set update (`context-budget.sh:846-1064`). A second run keeps the slot, because an existing owner is "refreshed", but the session's own registry record is rewritten from that run's binding alone. See F8.
- **Bootstrap prompt:** `launch-next-session.sh:405` (a fixed sentence; TADR-0003 calls the wording load-bearing).
- **Request settings:** none in `scripts/`. `fleet.sh` records `--model`/`--effort` in dispatch records but does not send them.

## Findings

### F1 — Rotating sessions at a fixed context size (H1, context resets / session rotation) — Medium · `measure`

- **Location:** `context-budget.env:19-20`; `scripts/hooks/context-budget-hook-lib.sh:97-104`; `scripts/session-loop.sh` (the whole chain); `scripts/launch-next-session.sh:404-405`.
- **Assumption:** the model's work degrades once context passes about 200K, so a fresh session that reads a handoff does better than continuing.
- **Tuned for:** Opus 5.5. The thresholds were raised from 120K/150K on 2026-12-06 (TADR-0016) after one probe run per size. Opus 5.5 scored 20/20 at every size from 50K to 300K; Haiku 5.5 dropped to 14/20 at 300K. The research notes that agentic quality by context size is unmeasured for every Claude 5 model. Provenance: 7ef5271 (2026-12-06, "Fix L126"). Its message says the old 150K STOP rested on Claude Code's auto-compact near 200K, and that on 1M models Claude Code compacts near 367K. Its `Decision:` trailer records two rejected alternatives: keeping 120K/150K, and going above 200K. 797fae5 (same day) added the per-item override comment. The STOP/WARN function dates from 39bc59c (2026-08-05). Its wording comes from 9628b78 (2026-09-13), written after "three rounds of prose countermeasures failed", and names no model.
- **Why it matters:** each rollover throws away working state and pays about 52K to restart plus 10–20K to hand off. Claude Code compacts Opus 5.5 near 367K and carries a summary forward. The guide's fix for this pattern is one continuous session with compaction.
- **Action:** keep the 160K/200K values. They are a recorded measurement on the target (keep list, item 4), and the per-item overrides for Haiku sessions and 200K windows stay. **Measure the mechanism:** run the same real tasks under the rollover chain and as one session left to Claude Code's auto-compaction near 367K. Compare task score, cost per completed task (counting the restart and handoff tokens), wall-clock time, and how often each arm repeats work or loses a constraint. No hunk.
- **Related:** the WARN/STOP text shows the model a token count and tells it to stop. That is the intended design here, not the compaction-countdown pattern, so it is not a separate finding. If the experiment favours compaction, the countdown and the "dumb zone" wording should go in the same change.

### F2 — Chain cap and stall limit end runs the model never sees (H3, caps) — Medium · `measure` + `add` (behavioral)

- **Location:** `context-budget.env:68-70`; `scripts/session-loop.sh:90-92, 138-141, 385, 494-501`; the prompt at `scripts/launch-next-session.sh:405`.
- **Assumption:** the number of sessions a task needs is predictable, and the model does not need to plan around the cap.
- **Tuned for:** no model and no measurement of how many sessions a task needs. The cap came in with 3ce1765 (2026-08-27), ported from a downstream instance "proven over 14 sessions" as a guard against runaway chains. a91c86c (2026-09-11, R2.19/D9) made the cap persist, after a restart reopened it and 16 sessions ran under a cap of 10. The `verdict=cap` line (`:139`) is from 4299159 (2026-09-18). The bootstrap prompt is from a901e31 (2026-08-29), and the TADR-0003 comment above it is from eab36a5 (2026-10-12).
- **Action:** class 3, so the values stay. Measure sessions per completed chain on Opus 5.5, and record a chain that hit the cap as "capped", not as finished or failed. The supervisor already writes a `verdict=cap` line, which can be reused. The proposed hunk (D1) tells each successor which session it is out of the cap, so it can scope its handoff.
- **Notes:** TADR-0003 treats the prompt wording as load-bearing. I checked the tests. `test-launch-next-session.sh` checks the prompt with `assert_contains` (P1b, M2b), and with `assert_eq` on `launch.pending.prompt` (L1e) only in fixtures that have no `chain.cap`. `test-emit-mode.sh` E5b also uses contains. Because the hunk adds a sentence only when a cap exists, none of these break. None of them covers the new sentence either, so add one case with `chain = {used:3, cap:10}` that expects "session 4 of 10", and one without a cap that expects the prompt unchanged. The stall limit cannot be shown in the same way, because it is a judgement the supervisor makes after the session ends. Leave it as it is.

### F3 — Stall pager and kill timer sized for older turn lengths (H3, timeouts / idle timer) — Medium · `measure`

- **Location:** `context-budget.env:87-108`; `scripts/session-loop.sh:236-247, 257-286`; `scripts/attach-session.sh:54, 148-162` (a 3 h transcript-age liveness test, `CONTEXT_LOCK_STALE_SECS`, for owners with no pid). The last one belongs to the same family of idle timers.
- **Assumption:** a session that writes nothing to its transcript for 900 s is probably stuck, and one silent for 4 h is dead. The 4 h figure is described as "~4x the longest legitimate session (… ~60 min)".
- **Tuned for:** the session-loop-hardening incidents (R2.18, D7 item 3), with no model recorded. The timers come from a91c86c (2026-09-11). The modification-time liveness check comes from 4299159 and e5a4e2f. The comment's "~60 min, bounded by the context budget" basis was written when STOP was 150K. 7ef5271 raised STOP to 200K on 2026-12-06, so that basis is older than the current threshold.
- **Transcript evidence:** in the 5 sampled sessions, the longest gap between transcript writes was 182 s, well below the 900 s pager. The sessions lasted 2–7 minutes, also well below the "~60 min" basis. Nothing in the sample suggests the timers fire too early today. The sample has no long `xhigh`/`max` turns, though, and those are the case the timer cannot see.
- **Why it matters:** the timer reads only the transcript's modification time. A long thinking turn or a long tool run writes nothing until it ends. The Opus 5.5 section says turns at `xhigh`/`max` run longer than on Claude Opus 5. A longer session also changes the "~60 min" basis behind the kill timer.
- **Action:** measure the longest gap between transcript writes per turn, and session duration, on Opus 5.5 at the effort level the chains use. Record a killed session as "timed out". **Flag:** this is an idle timer that does not see in-turn progress. If the measured gaps come near 900 s, look for a liveness signal other than the transcript's modification time (child CPU time, for example). Values unchanged.

### F8 — SessionStart re-registration drops a manual binding on resume or compact (H4, start/resume side effect) — Medium · `rewrite` (behavioral)

- **Location:** `scripts/hooks/context-budget-claude-session-hook.sh:14` (cc1173e, 2026-10-18); `cmd_register` in `scripts/context-budget.sh:1035-1052` (d4fb3b6 2026-09-17, d11dc8b 2026-08-08).
- **Assumption:** each SessionStart is a new session. The hook runs `register` without checking the payload's `.source`, but Claude Code fires SessionStart on `startup`, `resume`, `clear` and `compact`.
- **Tuned for:** no model. This is a harness side effect, not tuning.
- **What happens:** `cmd_register` rewrites `.context-budget/sessions/claude-<sid>.json` with `project:$BOUND`. Take a session bound by a manual `register --project`: no `TF_SESSION_*` variables are set, and `launch.pending` has already been cleared. When that session is compacted or resumed, it registers again with `BOUND=""`. Its registry record loses `project`, even though `work/<item>/session-state.json` still names it as the owner. As a result, `apply_item_thresholds` stops applying the per-item thresholds, the successor advisory goes silent, and the status line shows "no work item". The SessionEnd `release` call does nothing ("no work item bound"), so `ended` is never set.
- **Tests:** `test-context-budget-registry.sh` R2 re-registers with `--project`, and R3 re-registers through the env pair. Neither covers a re-register with no binding input after a manual bind. R3h expects a session that was never bound to stay project-less, and the hunk keeps that behavior, because it carries a project forward only from a previous record.
- **Action:** `rewrite`. When `register` finds no binding, keep the previous record's project, but only if that item's record still names this session as its open owner (hunk 2). Add a test: `register --project testproj` as `aaa`, then a bare `register` as `aaa`, which must keep `project=testproj`. After `bbb` takes the slot over, a bare `register` as `aaa` must give `""`.
- **Assumption not checked:** under the guide's rules I did not read the SessionStart matcher in `.claude/settings.json`, so the hook may not be registered for every source. If its matcher excludes `resume` and `compact`, this finding drops to Low.

### F4 — WARN/STOP delivered inside a tool result (H3, reminder in `tool_result`) — Low · `flag`

- **Location:** `scripts/hooks/context-budget-hook.sh:162` (`stderr-exit2` envelope, `claude` row of `context-budget-adapters.conf:47`).
- **Assumption:** the model treats the hook's text as an instruction from the operator.
- **Tuned for:** unknown. The envelope dates from 67dc8a9 (2026-09-18), a byte-identical port of older wrappers into the adapter-table dispatcher. The original choice of exit 2 is older than this file and was not traced.
- **Why it matters:** PostToolUse exit 2 reaches the model as feedback attached to whichever tool happened to fire. Text inside a tool result carries the tool's trust level. Cost is not an issue: the message escalates at most twice per session.
- **Transcript evidence:** in the sample, Claude Code recorded each budget message as a `hook_blocking_error` attachment on PostToolUse. There were 5 such messages across 4 of the 5 sessions, at most 2 per session. After each one, the model made 1–12 more tool calls before the session ended and added 10K–29K tokens. The furthest any session ran past STOP was 237K. The model does act on the text. The sample cannot show whether a system-level channel would make it stop sooner.
- **Action:** flag only, because Claude Code owns the transport. If Claude Code's PostToolUse `hookSpecificOutput.additionalContext` reaches the model as a system-level note, switching the `claude` row to the `hso-event` envelope that the codex row already uses is a one-cell change worth testing. Confirm against the Claude Code hooks documentation first.

### F5 — Sub-agent generations restart from scratch on the parent's scale (H3, shown budget / H1 reset) — Low · `flag`

- **Location:** `scripts/fleet.sh:160-186` (children graded on the parent's THRESHOLD/WARN); `fleet.sh:194-238` (dispatch contract: `ROLLOVER_NEEDED`, then a fresh generation N+1 that re-reads CONTEXT.md, GLOSSARY.md and the item files).
- **Tuned for:** unknown. The code arrived in f07f5ea (2026-09-17) as a "pure move" from `context-budget.sh`, and its earlier origin was not traced.
- **Why it matters:** a sub-agent that is shown WARN/STOP stops, and its successor starts cold. The guide asks for a way to continue instead. Claude Code can resume an existing sub-agent with its context intact (SendMessage), and the contract never mentions that.
- **Action:** flag. Measure the share of children that reach WARN/STOP and how often a parent re-dispatches. If re-dispatches are common, offer resuming the child as the first option in the parent's procedure (in `docs/context-budget.md` and the skills, outside this scope).

### F6 — STOP tells unbound sessions to stage a successor (H4, what the model is told differs from what the harness does) — Low · `flag`

- **Location:** `scripts/hooks/context-budget-hook-lib.sh:97-101`.
- **What happens:** the STOP text always says to run session-rollover and stage a successor with `--emit`. A session that owns no work item, such as this ad-hoc audit, has nothing to roll over, and the launcher refuses `--emit` without a project. The comment at lines 90-96 records the related case of a session that is deliberately ending its chain, and calls a project-aware hook "not worth a new dependency". The PreCompact hook already reads `.project` from `$BUDGET_STATE_DIR/sessions/claude-$sid.json` with jq (`context-budget-precompact-hook.sh:21`), so making STOP project-aware needs no new dependency.
- **Action:** flag for the owner. Under an unbound session the message could say "save your state to disk and tell the user" instead of "stage your successor". The wording belongs to the owner and to prompt-audit.

### F7 — Ledger records context size, not usage by billing class (Group 4, "No token accounting") — Low · `flag`

- **Location:** `scripts/context-budget.sh:292-303` (`claude_measure` prints total input and cache-read only); `cmd_record` at `:1066-1090` writes `tokens` and `cache_read_share`.
- **Tuned for:** measuring context size, not cost. `claude_measure` comes from 21039b3 (2026-07-22, D4: "measure from on-disk artifacts, never ask the model"). The cache-read field was added in 0e489b5 (2026-10-07).
- **Why it matters:** F1 and F2 are judged on cost per completed task, which needs uncached input, cache writes, cache reads and output counted separately, over every request in a session and its sub-agents. The ledger holds one snapshot per `record` call.
- **Action:** flag, not a hunk. The `"<total> exact <cache_read>"` output of `measure_for` is parsed by `emit_check`, `fleet.sh` and the status line, so adding fields there is not a mechanical change. A separate pass (for example, a `context-inspect.sh` mode that sums `message.usage` by class across a transcript and its `subagents/` files) would supply the F1 metrics without touching the live format.

## Proposed diff

Not applied. Two hunks, both **behavioral**, each to be tested on its own.

**Hunk 1 (F2):**

```diff
--- a/scripts/launch-next-session.sh
+++ b/scripts/launch-next-session.sh
@@ -402,5 +402,12 @@
 # The canonical bootstrap prompt (TADR-0003: wording is load-bearing, verbatim).
 PROMPT="Work item $PROJECT - rollover session #$SEQ. Read \`work/$PROJECT/next-session.md\` and continue from **First actions**."
+# Harness audit F2: a supervised chain ends at chain.cap; show the successor
+# where it stands so it can scope its handoff. Unsupervised items carry no cap
+# and keep the prompt unchanged. chain.used counts sessions consumed so far;
+# the supervisor charges the successor's slot when it consumes this staging.
+_cap="$(rec_q '.chain.cap // empty' 2>/dev/null)"; _used="$(rec_q '.chain.used // 0' 2>/dev/null)"
+case "$_cap$_used" in *[!0-9]*|'') _cap="" ;; esac
+[ -n "$_cap" ] && PROMPT="$PROMPT Chain budget: this is session $((_used + 1)) of $_cap before the supervisor stops the chain."
 # The env pair leads the command: how an attached successor finds its number.
```

Checked: `REC_JSON` is loaded unconditionally at `launch-next-session.sh:118-124`, before any branch on mode, and `rec_q` is defined at `:126`. The hunk therefore reads the record on the `--emit` path as well. The supervisor writes `chain.used`/`chain.cap` and the launcher never does, so the copy loaded at `:118` is current at `:405`. The existing prompt tests still pass (see F2's notes). Add the two cases listed there.

**Hunk 2 (F8):** placed in `cmd_register` right after `bind_work_item`, inside its `else` branch. `record_owner` and `record_path` are defined before the dispatch `case`, so this code can call them.

```diff
--- a/scripts/context-budget.sh
+++ b/scripts/context-budget.sh
@@ -1035,2 +1035,10 @@ cmd_register()
     bind_work_item
+    # Harness audit F8: SessionStart also fires on resume/compact with no
+    # binding input; keep a manual binding while the item still names this
+    # session as its open owner.
+    if [ -z "$BOUND" ]; then
+      _prev=$(jq -r '.project // empty' "$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json" 2>/dev/null)
+      [ -n "$_prev" ] && [ "$(record_owner "$(record_path "$_prev")")" = "$RUNTIME-$SESSION_ID" ] \
+        && jq -e '.session.ended == null' "$(record_path "$_prev")" >/dev/null 2>&1 && BOUND="$_prev"
+    fi
   fi
```

Checked against the code: `BOUND`, `STATE_DIR`, `RUNTIME` and `SESSION_ID` are the names `cmd_register` uses, and the registry record is written right after this point at `:1040-1051`. `record_owner` (`:1137`) prints `<rt>-<sid>`, and `record_path` is at `:780`. Bash resolves function names when they are called, and the dispatch runs after both are defined. Add the test described under F8.

## Verification plan (Step 7)

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.

- **One finding at a time.** No eval of the agent chain exists in `scripts/` (`scripts/tests/` tests the shell mechanics, not agent quality). Start with `/claude-api build-eval`: 20–30 real work-item tasks of full length, plus the hardest ones chains fail today.
- **F1 first, and add the failure it guards against.** Include tasks where a constraint given early in the session must still hold late, and stale-read tasks, so a continuous session that forgets would fail. Run the rollover arm a few times to see its spread.
- **F8 needs no eval.** Its unit test (under F8) shows whether it works. Then check by hand: bind a session with `register --project`, run `/compact`, and confirm the status line still shows the item.
- **Keep model, effort and settings identical across arms**, run in the same week, and score more than the outcome: cost per completed task with each billing class priced separately (Opus 5.5: $4 input, $20 output, $0.20 cache reads, $5/$8 cache writes per MTok), sessions per task, wall-clock, and capped or timed-out runs. F7's accounting pass is a prerequisite.
- **Rough cost:** a 30-task, two-arm comparison with three repeats is about 180 sessions. At the 150–300K contexts these sessions reach, with about 98% of input read from cache, expect on the order of $1–3K. Nothing has been run; it needs your go-ahead.
- **If a change regresses, read the failing transcripts before reverting.** Re-audit at the next model release or when Claude Code moves its auto-compact threshold again (the research notes it is still rolling out).
