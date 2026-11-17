I will examine the design document, decision records, and relevant scripts to review the concurrent sessions design.

 MD Read work/concurrent-sessions/research.md too large, not read

 MD Read work/concurrent-sessions/decisions.md 24 lines read

I'm reviewing the concurrent sessions design document and related scripts. I'll read `work/concurrent-sessions/research.md` in sections.

 MD Read work/concurrent-sessions/research.md L1:120 (120 lines read)

 MD Read work/concurrent-sessions/research.md L121:240 (120 lines read)

 MD Read work/concurrent-sessions/research.md L241:end (93 lines read)

 SH Read scripts/context-budget.sh L780:910 (131 lines read)

 SH Read scripts/session-loop.sh L315:380 (66 lines read)

 SH Read scripts/session-loop.sh L480:500 (11 lines read)

 ● Read scripts/hooks/context-budget-adapters.conf 53 lines read

 SH Read scripts/context-budget.sh L20:50 (31 lines read)

 SH Read scripts/context-budget.sh L1020:1050 (30 lines read)

 SH Read scripts/lib/session-lib.sh L40:90 (51 lines read)

 SH Read scripts/hooks/context-budget-hook.sh L1:60 (60 lines read)

 SH Read scripts/hooks/context-budget-hook.sh L61:120 (60 lines read)

 / Search "**/*hook*" 27 files found

 {} Read .agents/hooks.json 11 lines read

 ● Checking my documentation "hooks"

 ● Checking my documentation setting:hooks.preToolUse, setting:hooks.postToolUse, setting:hooks.ses…

 ● Checking my documentation "session id environment variable"

 / Search "COPILOT_AGENT_SESSION_ID" 34 files found

 / Search "COPILOT" (scripts/context-budget.sh) 1 file found

 SH Read scripts/context-budget.sh L450:480 (31 lines read)

 ● Read .gitignore 81 lines read

 SH Read scripts/hooks/context-budget-hook.sh L121:170 (50 lines read)

 / Search "chain\.supervisor" (scripts/session-loop.sh) 1 file found

 SH Read scripts/session-loop.sh L120:160 (41 lines read)

 SH Read scripts/session-loop.sh L200:240 (41 lines read)

 SH Read scripts/session-loop.sh L240:280 (41 lines read)

 / Search "\.chain\.supervisor" (scripts/session-loop.sh) 1 file found

 SH Read scripts/session-loop.sh L490:530 (1 line read)

 / Search "supervisor" (scripts/session-loop.sh) 1 file found

 SH Read scripts/session-loop.sh L80:120 (41 lines read)

 SH Read scripts/session-loop.sh L280:315 (36 lines read)

 SH Read scripts/hooks/context-budget-claude-session-hook.sh 17 lines read

**Verdict:** Sound with changes.

### Top issues

1. **`register` supervisor-guard only checks `filled`, allowing helper adoption after child crash**
   - **Problem:** Section C's fix only gates `action="filled"`. If a child session crashes, is killed, or terminates abnormally under a live supervisor, `.session` is not null, but `owner_live "$owner"` returns false.
   - **Failure scenario:** Loop child #3 crashes. An unattended helper session runs `context-budget.sh register --project <p>`. Because `owner_live` is false and `.session` is not null, `action="adopted"` executes (`context-budget.sh:880`). The helper adopts sequence #3 under the running supervisor. When `session-loop.sh` attempts error handling or rollover, supervisor state is corrupted.
   - **Evidence:** `scripts/context-budget.sh:852-882`.
   - **Fix:** In `bind_record`, refuse *all* binding actions (`filled`, `adopted`, `minted`, `takeover`, `opened`) whenever `chain.supervisor` is live, unless `$TF_SESSION_PROJECT` and `$TF_SESSION_SEQ` match the record.

2. **No arbitration between an inbox steer and launcher instructions (`next-session.md`)**
   - **Problem:** At session start, the owner reads `inbox.md` and appends a `consumed` line, but then proceeds directly to `next-session.md`'s `START HERE` agenda written by the prior session.
   - **Failure scenario:** A helper writes: `### ... · steer · ... Halt work on API; write regression tests first`. Session N+1 starts, consumes the steer, but then reads `next-session.md` instructing it to implement API endpoints. The model executes `next-session.md`, ignoring or awkwardly blending the steer.
   - **Evidence:** `work/concurrent-sessions/research.md:143-149`, `scripts/launch-next-session.sh:388-412`.
   - **Fix:** Update `skills/session-rollover/SKILL.md` and `launch-next-session.sh` prompt to state that unread `steer` entries supersede `next-session.md` and require revising or replacing the session's task agenda.

3. **Untracked inbox lock files corrupt git hygiene and stall detection**
   - **Problem:** `_session_record_lock` creates `<path>.lock`. `.gitignore` ignores `work/*/session-state.json.lock/`, but not `work/*/inbox.md.lock`.
   - **Failure scenario:** A helper calls `inbox.sh add`. On branches with file-based locking (`fix/session-lock-noclobber`) or when a lock directory lingers, `git status` dirties. Because `session-loop.sh:work_fingerprint` scans untracked files (`git ls-files -co`), an untracked lock file changes the fingerprint, hiding a stalled session.
   - **Evidence:** `.gitignore:36-37`, `scripts/lib/session-lib.sh:58-62`, `scripts/session-loop.sh:322`.
   - **Fix:** Add `work/*/*.lock` and `work/*/*.lock/` to `.gitignore`.

4. **Worktree helpers suffer stale reads when watching or reviewing**
   - **Problem:** If a helper runs in a separate git worktree to avoid index collisions, its local working tree and branch do not automatically advance as the main checkout loop commits.
   - **Failure scenario:** The loop commits sessions #2 and #3 in the main checkout. A review helper in a worktree inspects `src/` or runs tests against its own worktree HEAD, reviewing stale code and logging irrelevant inbox findings.
   - **Evidence:** `work/concurrent-sessions/research.md:83-86`, `scripts/context-budget.sh:26-40`.
   - **Fix:** Document in `inbox.sh brief` that helpers in worktrees must review files directly in the main checkout (`$WORKSPACE_ROOT`) or pull before reviewing.

5. **Claude-only `PreToolUse` hook creates a false sense of enforcement**
   - **Problem:** Slice 1 (Section F) relies on a Claude `PreToolUse` hook to deny writes to owner files. On Codex, Copilot, Gemini, opencode, and Antigravity, no pre-write hook is wired; helpers rely solely on the advisory brief.
   - **Evidence:** `work/concurrent-sessions/research.md:188-212`.
   - **Fix:** Keep Slice 1 lean: make the advisory brief and the `register` supervisor-guard the core gates across all runtimes; treat runtime-specific deny hooks as optional hardening rather than required slice-1 scope.

---

### Runtime notes (Copilot CLI)

- **Session ID:** `COPILOT_AGENT_SESSION_ID` (env) and `.sessionId` (payload) are **verified** in `scripts/context-budget.sh:455` and `scripts/hooks/context-budget-adapters.conf:34`.
- **Mid-session surfacing:** The table states *"sessionStart only, so no"*. **Incorrect (verified via Copilot CLI documentation):** Copilot CLI 1.0.112 supports `postToolUse` (*"Hooks that run after a successful tool call, able to modify the result or add context"*) and `userPromptSubmitted`. Per-turn mid-session surfacing is technically possible in Copilot CLI.
- **Pre-write deny hook:** The table states *"unverified"*. **Verified via Copilot CLI documentation:** Copilot CLI 1.0.112 supports `preToolUse` (*"Hooks that run before a tool call, able to approve or deny it"*) and `permissionRequest`. Copilot CLI can deny file edits/writes before execution.

---

### Simpler alternative

Use an inbox directory (`work/<item>/inbox/`) instead of a single markdown file with parser conventions and lockfiles:
- Helpers write standalone files (`work/<item>/inbox/<timestamp>-<sid>.md`).
- Owner reads all files in `inbox/`, appends a one-line summary to `handoff.md`, and moves them to `inbox/consumed/` (or deletes them).
- **Why simpler:** Atomic POSIX file creation (`> file.tmp && mv file.tmp file`) eliminates lock contention, avoids parsing multi-line markdown headers or regex `- consumed` tags, and prevents git conflict on concurrent appends.



Changes    +0 -0
AI Credits 27.83 (3m 2s)
Tokens     ↑ 1.5m (1.3m cached) • ↓ 17.4k (14.4k reasoning)
Resume     copilot --resume=ec8be6f7-c1e7-4c4b-86c7-cc4003e22ae0
