**Verdict:** sound with changes — it meets watch/review and next-session steering, but first slice needs stronger delivery and ownership safeguards.

**Top issues:**

1. **A helper can still take over an active supervised loop.** `--takeover` bypasses the live-owner refusal and becomes `action=takeover`; the proposed fix only blocks `filled`. A helper accidentally running `register --project X --takeover` can replace the child owner and later break rollover. Evidence: `scripts/context-budget.sh:864-874`; proposal scope: `work/concurrent-sessions/research.md:155-159`. Fix: while `chain.supervisor` is live, refuse both `filled` *and* `takeover` unless the caller carries the matching supervisor `TF_SESSION_PROJECT`/`TF_SESSION_SEQ` pair. Keep takeover available only when unsupervised.

2. **“Consumed” can silently lose a steer.** If the new owner appends `consumed` and then crashes, runs out of context, or decides to defer it, the next session treats the instruction as complete. Evidence: proposed unread rule and consume record, `research.md:81-83`; first-action wording, `research.md:234-235`. Fix: consume only after the steer’s effect is durably reflected (for example, in the rewritten launcher/ledger). If early acknowledgement is needed, add an append-only `claimed by #N` state that remains actionable after an incomplete session.

3. **Inbox parsing is under-specified and IDs can collide.** Two entries from the same helper in one UTC second get the same timestamp-plus-8-char-session ID; one consume line then marks both read. Arbitrary multiline helper text can also imitate a header or `- consumed <id>` line unless constrained. Evidence: ID definition `research.md:74-83`; parser proposal `research.md:210-215`. Fix: generate a unique ID (UTC nanoseconds plus random suffix, or UUID), reject/control newlines and reserved prefixes for the first slice, and make the parser match a strict script-generated consume record.

4. **The helper write restriction is advisory on most runtimes.** The first slice’s only write guard is a Claude `PreToolUse` hook, which does not cover Bash writes and leaves every other runtime unguarded; `plan.sh` remains writable until later. A well-meaning Codex/Copilot helper can modify plan state or owner files directly. Evidence: `research.md:181-191, 237-240`; `scripts/plan.sh:502-523`. Fix: present this explicitly as a convention, not enforcement, or defer the claim that helpers “write only inbox” until a cross-runtime guard exists. At minimum, make `plan.sh` owner-gate part of the first slice if plan state is in scope.

The stall-guard change is correct and necessary: both the work-tree fingerprint and committed-file path must exclude `inbox.md` (`scripts/session-loop.sh:321-337`; `research.md:230-233`). The commit story is reasonable, but unverified operationally: owner instructions should explicitly stage `inbox.md` when it has changed; helpers must never stage or commit it.

**Runtime notes:**

- **Codex — verified in repository wiring:** `CODEX_THREAD_ID` is the configured runtime identity; `SessionStart` registers, and `UserPromptSubmit` is the only check event (`scripts/context-budget.sh:450-469`, `.codex/config.toml:3-16`, `scripts/hooks/context-budget-adapters.conf:48`). Thus “not hands-off” is right.
- **Codex — unverified first-hand:** this API session has no `CODEX_THREAD_ID` environment variable, and I did not run Codex CLI or vendor documentation. The table’s “pre-write deny hook: unverified” is appropriately conservative; no such hook is configured here.
- **Claude pre-write deny — unverified:** the repo’s committed settings have no `PreToolUse` entry (`.claude/settings.json:1-57`), so the claimed deny capability is not verified in this repository.

**Simpler alternative:** none that preserves durable, asynchronous steering without touching the replace-on-rollover launcher. The inbox is the right minimal primitive once the above semantics are tightened.