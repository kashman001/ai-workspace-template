<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 1 (2026-12-12): partial prompt audit of docs/, 14 findings, rolled over at STOP

**Summary.** Ran `/claude-api prompt-audit` on `docs/` (excluding `docs/archive/`), target Claude Opus 5.5. The session hit context STOP after reading 22 of 69 files. It saved a partial report and proposed diff to `audit/docs.md`, then created this work item so the audit could roll over.

**State.** `audit/docs.md` is written (PARTIAL banner) and uncommitted, as is `work/docs-prompt-audit/`. No doc under `docs/` was edited. The report holds the Step 0 assumptions, the inventory with a "Not yet audited" list, findings F1–F14 (all Group 2: stale facts, dead paths, history narratives), flags F15–F18, and one hunk per finding.

**Decisions.**
- Records (ADRs, `superpowers/` specs and plans) and HTML pages get greps only; history in them is correct.
- `context-budget.env` and `plan-tiers.env` are not read: they match the audit's `.env` exclusion.
- A suggested change to `CONTEXT.md` is flagged only (F18), because `CONTEXT.md` is outside the scope the user gave.

**Learnings:** Group 1 greps over the agent docs found nothing. Expect the rest to be Group 2 too, so check each named path and figure against the scripts and `work/`.

**Next.** Read the files on the "Not yet audited" list, add findings to `audit/docs.md`, and remove the PARTIAL banner.

**Suggested skills.** `claude-api` (subcommand `prompt-audit`; guide `shared/prompt-audit.md`).

Inbox: none closed
