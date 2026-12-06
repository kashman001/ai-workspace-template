<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 2026-12-06 (session 1: design, iPad hand test, v1 build)

Design written (design.html) and the go/no-go hand test passed on the iPad
(findings.md); the user's choices are in decisions.md. The v1 build (plan
steps 2–9) ran in a background agent on a worktree branch:
`scripts/remote-ide.sh`, `scripts/rcode`, `scripts/tests/test-remote-ide.sh`
(macOS + Linux container, both locales), runbook + concept page + indexes,
CONTEXT.md line, backlog card L127. Live on the MacBook: `up --accept-license`
ran, `doctor` passes all ten checks, and the service was left running for the
hand checklist (step 10), which is next. The hand-test server on :18002 and its
serve rule were removed; orphaned `server-main.js` processes from the hand tests
remain (findings.md).
