# TADR-0016: Set the shared context thresholds at WARN 160K / STOP 200K, bounded by the lowest auto-compact trigger

- Status: accepted
- Date: 2026-12-06
- Deciders: the user (decision), with an agent research pass and live probe

## Context

Every session in the workspace measures its context from disk. At WARN it asks whether to
roll over to a fresh session; at STOP it rolls over without asking. One shared pair of
absolute token counts in `context-budget.env` governs every runtime and role. Since August
2026 the pair was 120K/150K, for two reasons: quality was believed to drop past ~150K, and
STOP had to stay below Claude Code's auto-compact point (~200K). If compaction fires first,
it replaces the deliberate hand-off with a lossy summary.

By December 2026 both reasons had weakened:

- Claude Code 2.1.337 runs the current Claude models (Opus, Sonnet and Haiku 5.5, and
  Fable) on a 1M window by default and compacts them near 367K, not ~200K. The 200K
  point returns only with `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` or a gateway capped at 200K.
- A live probe tracked 200 facts scattered through filler at 50K–300K tokens. Opus 5.5
  scored 20/20 at every size, and Sonnet 5.5 scored 20/20 at 150K and 300K. Haiku 5.5 was
  the only model that slipped: 19/20 at 150K and 14/20 at 300K.
- Sessions in this workspace spend 50–58K tokens just starting, which left only ~65K of
  working room before the old WARN. Each rollover costs another ~52K to restart.

Against that, the evidence has limits. No vendor or benchmark publishes per-length quality
for the Claude 5 models. Every primary source describes a gradual decline, not a cliff. The
probe ran one sample per size, hit the ceiling for Opus and Sonnet, and was a static read
of a clean document, not an agent session full of tool output and old instructions.

## Decision

We set the shared pair to **WARN 160,000 / STOP 200,000**. The bound on STOP is restated:
**STOP plus a session's overshoot must stay below the lowest auto-compact trigger among the
runtimes in use** (today Claude Code ~367K on 1M-window models, Codex reportedly ~245K,
Gemini CLI ~524K). Where that bound or the model does not support 200K, a work item keeps
120K/150K in its own `context-budget.env`. That applies to Haiku-led sessions, and to
Claude Code with the 1M window off or behind a 200K gateway.

## Alternatives considered

- **Keep 120K/150K everywhere** — rejected: safe, but it spends a rollover (~52K to restart
  plus 10–20K to hand off) for no measured gain on the main models. The one recorded
  corruption incident happened at ~128K, below the old STOP, so the old line did not
  prevent it either.
- **Raise above 200K (e.g. STOP 300K, where the probe was still clean)** — rejected: the
  probe could not find the main models' limit, only show no drop on one task. Codex's
  reported ~245K compaction leaves little room past 200K, and larger contexts cost more
  on every turn.
- **Run more probes first (repeats, Fable 5.2, an agent-style task)** — rejected for now:
  another ~$10–20 for evidence that is unlikely to move the main-model answer; the user
  chose to act on the existing evidence.
- **Per-model or per-runtime thresholds in the scripts** — rejected: the per-item
  `context-budget.env` override already covers the exceptions without new machinery.
  This is consistent with the 2026-08-06 ruling that per-role thresholds are YAGNI.

## Consequences

- Sessions get ~105K of working room before WARN instead of ~65K, so fewer rollovers and
  fewer hand-off losses.
- The thresholds now rest on one probe. If agent-session quality turns out to drop between
  150K and 200K (repeated work, forgotten constraints, corrupted writes clustering in that
  band), lower the pair again. The ledgers under `work/*/handoff.md` and the
  context-budget ledger are where that shows.
- Fable 5.2, Codex, Gemini and Copilot were not probed; the shared pair is an assumption
  for them, not a finding.
- A runtime with a compaction point below ~220K (STOP plus worst recent overshoot) breaks
  the bound. Adopting such a runtime, or a Claude Code default change, means re-checking
  this decision.
- Re-measure when the workspace adopts a new model generation. The probe in
  `work/context-decay/threshold-probe/` reruns with `run.sh <model> <size>`.
- 2026-12-06: when this was written, no script read WARN/STOP from a work item's
  `context-budget.env`, so the per-item override named above did not yet work (PR #79
  review). It was made real afterwards: `context-budget.sh` reads the file of the item a
  session is bound to, and `fleet.sh` grades sub-agents on their parent's item.

## Provenance

- Promoted from: `work/context-decay/decisions.md#2026-12-06--context-thresholds-raised-to-warn-160k--stop-200k-s23`
- Commits: 7ef5271
- Refs: `work/context-decay/threshold-research.md` (sources, probe method and raw results,
  local-ledger findings); backlog L126; TADR-0003 (states the earlier ~150K figure as
  background).
