<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff — 2026-12-07 (session 2: P14/P5/P11/P12/P15 probes, build, live L2, PR #86)

- P14: both hook configs run in agent-host chats. P5: sessionEnd on delete/close; delete removes
  the session-state dir. P11/P12 (Dev Container proxy) and P15 (serve-web): no `code chat`, no
  hooks in remote windows → documented unsupported (user decision).
- Opus subagent built slices 5,1,2,3,4,6,7,8 on deliver/main-s02; s2 verified the suites on disk.
- Live L2 passed interactive and hands-off (VS Code 1.149.0, macOS): 4 chats, 0 approval prompts.
  Backlog: L131 resolved, L132 filed (Enter prompt offered at the cap).
- Quick start doc + PR guide added; PR #86 opened; CI fix (copilot rule) — which review finding 1
  shows is itself a bypass. Two reviews → review-findings.md. Rolled over at STOP.

# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 2026-12-07 (session 1: scope, design, decisions, Phase 0 probes)

- Scope: Copilot Chat agent mode in VS Code only. A Fable subagent wrote design.html. The
  user settled D1–D5, Q6 and the env-leak guard one by one (decisions.md).
- Phase 0 live probes P1–P4, P6–P8 and P13 were run with the user. Results and the gate
  status are in feasibility.md. Feasible via hooks. Major deltas from the design:
  - chats run on the Copilot CLI agent host;
  - identity comes from COPILOT_AGENT_SESSION_ID;
  - env leaks into a VS Code cold-started from a shell;
  - Stop blocks only with JSON {decision:block}, so the committed exit-2 hook is broken
    and slice 7 is in;
  - the hook allow works (D2);
  - a stall shows as permission.requested with no completion.
- Added vscode-copilot-explainer.html, a structure/env/identity diagram for the user.
- P5, plus P11/P12 via a Dev Container proxy, were deferred to s2 at the user's request.
- The user's VS Code User settings gained `"mkdir": true` (an "always allow" click
  during P6).
- The temporary probe hook was removed. The probe script lives in the s1 scratchpad (not
  durable). Its logic is described in feasibility.md P3/P7.
- Rolled over at WARN (169K).

# Session Handoff — 2026-12-06 (session 0: scaffolded from work/context-decay s23)

Item scaffolded at the user's request as context-decay closed. Nothing built yet. The
first session is interactive: settle scope (see `next-session.md`), then do the
feasibility research and probes.
