<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 3 (2026-12-12)

**Summary.** I merged session 2's results into `audit/harness.md`, and the audit is done. Added: provenance commit IDs for F1–F7, F8 (Medium, `rewrite`, hunk 2), `attach-session.sh` under F3, ledger counts, and evidence from 5 transcripts (with the user's approval, jq only). Counts are now H4 2, Medium 4 and two hunks. `session2-findings.md` was deleted after the merge.

**Checks.** D1: `REC_JSON` loads unconditionally (`launch-next-session.sh:118-126`), so `--emit` reads it, and the prompt tests use contains, so none break. F8: no existing test re-registers with no binding input after a manual bind, and R3h still holds under the hunk.

**Decisions.** F3 replaced by F8 in the top three, because the sampled transcripts had a maximum gap of 182 s against the 900 s pager. That is a small sample with no `xhigh` turns.

Inbox: none closed

# Session Handoff — 2 (2026-12-12)

**Summary.** I ran the guide's git pre-checks (all passed) and its three git commands on all seven files, read the six skimmed files in full, and found F8 (the SessionStart `register` drops `project` on compaction or resume). Everything is in `session2-findings.md`; none of it is merged into `audit/harness.md` yet. WARN fired at about 190K, and the user asked to roll over.

**Skipped / partial.** Ledger counts, the transcript question (asked, not answered), the hunk checks and the report merge are all left for session 3.

**Decisions.** F3 is stronger: its "~60 min" basis is older than the raise to a 200K STOP. F8 is Medium; the matcher in settings.json was not readable.

Inbox: none closed

# Session Handoff — 1 (2026-12-12)

**Summary.** I ran `/claude-api harness-audit on scripts/` and wrote `audit/harness.md` (uncommitted). The context-budget STOP fired at about 204K tokens partway through, so I wrote the report, cut some steps short, and rolled over at the user's request.

**Done.** Scope and assumptions: target `claude-opus-5-5`. `jev.sh` calls TypeSafe, so it was not audited; the non-claude adapter rows were not audited either. The scripts make no Messages API calls: they drive the Claude Code CLI. Inventory written. Findings F1–F7:
- F1: session rotation at 200K. `measure`; the values were measured on Opus 5.5 in `work/context-decay/threshold-research.md`.
- F2: the chain cap is never shown to the model. `measure`, plus a behavioral hunk in `launch-next-session.sh:405`.
- F3: the stall/kill idle timer reads only transcript gaps. `measure`.
- F4 to F7: Low flags.
- Step 7 plan included.

**Skipped / partial.** Same list as in the report:
- Git provenance (the guide's fixed git commands) was not run.
- The budget ledger was not re-counted.
- The Claude transcripts were not read. They are under `~/.claude/projects/-Users-kashif-DevStuff-ai-workspace-template/`, outside the project; the user named the item, not that path.
- These files were only skimmed: `scripts/context-budget.sh` (read in parts), `scripts/inbox.sh`, `scripts/attach-session.sh`, `scripts/lib/session-lib.sh`, `scripts/statusline-context-budget.sh`, `scripts/import-session-seq.sh`.
- The proposed hunk is unchecked: `rec_q`/`REC_JSON` on the `--emit` path, and whether the launcher test asserts the exact prompt.

**Decisions.** The thresholds are kept: they are a recorded measurement on the target (keep-list item 4). No harness edits: the request asked only for the report.

**Key files.** `audit/harness.md` (deliverable); the bundled guide at `<claude-api skill dir>/shared/harness-audit.md`; `shared/model-migration.md` → "Migrating to Claude Opus 5.5".

**Suggested skills.** `/claude-api harness-audit` (re-read the guide; its path and git rules are strict).

Learnings: the guide is about 75KB and the migration section about 34KB. Read only the steps you need, so the audit does not hit STOP again.

Inbox: none closed
