# Context-decay thresholds — should WARN 120K / STOP 150K change?

Researched 2026-12-06. Recommendation only; nothing was changed.

## Short answer

**The evidence supports a modest raise for Opus 5.5 and Sonnet 5.5, and gives no reason to lower anything.** Three things changed since 150K was chosen. First, the reason STOP had to sit under 200K is gone on default Claude Code: Opus 5.5, Sonnet 5.5, Haiku 5.5 and Fable now run on a 1M window, and Claude Code compacts them at about **367K**, not ~200K (docs and changelog v2.1.334, 1 Dec 2026). Second, a live probe run for this report found **no measurable drop for Opus 5.5 between 50K and 300K, or for Sonnet 5.5 at the two sizes it ran (150K, 300K)** on a 200-scattered-fact state-tracking task (20/20 at every size), while **Haiku 5.5 did drop** (20/20 at 50K, 19/20 at 150K, 14/20 at 300K). Third, this workspace's own sessions start at 50–58K, so only about 65K of working room exists before WARN; sessions already finish at a median of ~158K with no recorded quality incident in that band. My recommendation is **WARN 160K / STOP 200K as the shared pair**, keeping 120K/150K as a per-item override for the cases listed below (Haiku-led sessions, any setup held to a 200K window). If you would rather not act on one probe with one sample per cell, keeping 120K/150K is safe and costs only extra rollovers. What nobody has — no vendor, no benchmark, not this probe — is a measurement of *agent-session* quality (tool calls, stale reads, superseded instructions) by context size for the Claude 5 models. That gap is why I stop at 200K and not 300K.

## Recommendation

| Runtime / model | WARN | STOP | Why |
|---|---|---|---|
| **Shared default** (Claude Code on Opus 5.5 or Sonnet 5.5, 1M window — the main case) | **160K** | **200K** | Probe flat to 300K on both models. Claude Code compacts at ~367K, so a STOP at 200K plus the worst overshoot seen since September (+19K) or ever (+92K) still lands below it. Working room before WARN grows from ~65K to ~105K per session. |
| Claude Code with `CLAUDE_CODE_DISABLE_1M_CONTEXT=1`, a gateway capped at 200K, or a pre-4.7 model | 120K | 150K | Compaction is back at the 200K boundary. Today's values are the right ones; keep them with a per-item `context-budget.env` or the environment. |
| Haiku 5.5 as the *main* session model | 120K | 150K | The only model that degraded in the probe (19/20 at 150K, 14/20 at 300K). Haiku 5.5 also bills more per token above 100K. |
| Fable 5.2 | 160K | 200K (untested) | 1M window, same Claude Code compaction default. **No probe data and no published per-length data** — the shared pair is an assumption here, not a finding. |
| Codex | 160K | 200K (tight) | Reported window 272K with compaction near 245K (community sources only; OpenAI's reference says just "unset uses model defaults"). STOP 200K plus a typical overshoot (~+8K median, +19K worst since September) fits; the August-style +40K overshoot would not. If Codex leads long chains, use 150K/180K for those items. |
| Gemini CLI | 160K | 200K | Compresses at 0.5 of the window by default (about 524K on a 1M model). Not binding. No degradation data gathered for Gemini 3.x. |
| Copilot | 160K | 200K (unknown) | No public compaction threshold found. The repo's own docs record a ~936K window on copilot-vscode. Only 11 ledger rows exist for copilot-cli. |

Why not higher than 200K, given the probe was clean at 300K:

- The probe is one static read per size, one sample per cell. It saturated for Opus and Sonnet, so it shows "no drop on this task", not "no drop".
- Every primary source says quality falls as context grows, as a slope and not a cliff (Anthropic context-windows docs; Anthropic engineering post, Sep 2025; Chroma, Jul 2025). None gives a number.
- Anthropic itself moved Claude Code's default compaction *down* from ~1M to ~400K on 1 Dec 2026, stating cost as the reason. Larger contexts cost more on every turn.
- STOP overshoots. A session told to stop at 150K has finished as high as 242K.

Why a raise at all, when "keep" is the safe choice:

- A session here spends 50–58K before any work. With WARN at 120K the usable room is ~65K; each rollover then spends another ~52K to restart plus 10–20K to hand off (`docs/archive/rollover-cost-analysis-2026-08-11.md`).
- 15 of the 154 sessions measured since September already crossed 150K (to a maximum of 169K) with nothing in the ledgers tying a defect to that band.
- The one documented corruption incident (plans s15) happened at about 128K — *below* today's STOP — so the current line did not prevent it.

If you adopt the raise, the header comment in `context-budget.env` and the "150K < Claude Code's ~200K" sentence in `docs/context-budget.md` both need rewording: on current Claude Code the trigger is ~367K.

## The auto-compact constraint — is "STOP < ~200K" still true?

**No, not for default Claude Code on current models.** Checked against Claude Code 2.1.337 (installed here) and its docs:

- "Fable models, Sonnet 5 and later, Haiku 5.5, and Opus 4.7 and later run with the 1M window by default, with no `[1m]` suffix needed." (code.claude.com/docs/en/model-config)
- "Current models with a native 1M window compact near 400K tokens by default … On `auto` at 400K, compaction runs at about 367K tokens." `/autocompact 1M` moves it to about 967K. (same page, "Default auto-compact thresholds")
- Changelog v2.1.334, 1 Dec 2026: "Changed auto-compact's per-model auto setting to near 400K on most current 1M models, `-p` and SDK runs too (rolling out …)". Before that date these models compacted near the full 1M.
- The 200K boundary returns when `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` is set, when `autoCompactWindow`/`CLAUDE_CODE_AUTO_COMPACT_WINDOW` is set to 200000, or behind a gateway that rejects requests over 200K.
- Local check: all 41 retained Claude transcripts for this repo are `claude-opus-5-5`; none contains a compaction event; the highest peak is 164K.

So the constraint to keep is "STOP plus overshoot < the lowest compaction trigger among the runtimes in use". Today those triggers are roughly: Claude Code ~367K (default) or ~200K (1M disabled); Codex ~245K (unverified); Gemini CLI ~524K; Copilot unknown.

## Sources

Primary sources unless marked. "Secondary" rows are included only because no primary source exists for that fact.

| # | Source | Date | What it establishes | URL |
|---|---|---|---|---|
| 1 | Claude Code docs — Model configuration | read 2026-12-06 | 1M default on Fable, Sonnet 5+, Haiku 5.5, Opus 4.7+; `auto` = 400K, compaction at ~367K; `/autocompact 1M` → ~967K; 200K with `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` | https://code.claude.com/docs/en/model-config |
| 2 | Claude Code changelog v2.1.334–2.1.337 | 2026-12-01 to 12-04 | The move to ~400K; status line now counts against the auto-compact window | https://code.claude.com/docs/en/changelog |
| 3 | Claude API docs — Context windows | read 2026-12-06 | "As token count grows, accuracy and recall degrade, a phenomenon known as context rot." Lists 1M models (Opus 5.5, Sonnet 5.5, Haiku 5.5, Fable 5.2 …). Haiku 5.5 prompts over 100K cost more. No threshold given. | https://platform.claude.com/docs/en/build-with-claude/context-windows |
| 4 | Claude API docs — Compaction overview | read 2026-12-06 | Compaction "keeps the active context small, because response quality degrades as a conversation grows." (A default trigger of 150,000 tokens for threshold compaction appeared in a search snippet of these docs; I did not open that page.) | https://platform.claude.com/docs/en/build-with-claude/compaction |
| 5 | Anthropic engineering — Effective context engineering for AI agents | 2025-09-29 | "a performance gradient rather than a hard cliff"; attention budget; no number | https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents |
| 6 | Claude Opus 5.5 system card, §8.10 Long context | 2026-09-22 | Only long-context result is ProgramBench (91.2%; episodes "up to the full 1M token window"). **No MRCR, GraphWalks, or per-length breakdown.** | https://anthropic.com/claude-opus-5-5-system-card |
| 7 | Anthropic — Introducing Claude Opus 4.6 | 2026-02-05 | MRCR v2 8-needle at 1M: Opus 4.6 76% vs Sonnet 4.5 18.5%. Newest published Claude MRCR figure I found; three model generations old. | https://www.anthropic.com/news/claude-opus-4-6 |
| 8 | Chroma — Context Rot | 2025-07-14 | 18 models (newest Claude: Opus 4 / Sonnet 4): performance "consistently degrades with increasing input length"; worse with similar distractors. No absolute threshold. | https://www.trychroma.com/research/context-rot |
| 9 | NoLiMa (arXiv 2502.05167) | v1 2025-02-07, v3 2025-07-09 | "At 32K … 11 models drop below 50% of their strong short-length baselines." 13 models of the 2024–early-2025 generation. | https://arxiv.org/abs/2502.05167 |
| 10 | RULER (arXiv 2404.06654) | 2024 | Already the cited basis for "effective length is a model property". Not re-read; no results for 2026 models. | https://arxiv.org/abs/2404.06654 |
| 11 | Gemini CLI settings reference | read 2026-12-06 | `model.compressionThreshold` default `0.5` | https://geminicli.com/docs/cli/settings/ |
| 12 | Codex config reference | read 2026-12-06 | `model_auto_compact_token_limit`: "unset uses model defaults" — no number | https://learn.chatgpt.com/docs/config-file/config-reference.md |
| 13 | *Secondary:* OpenAI community threads / InfoWorld on Codex | 2026 | Codex window 258–272K for GPT-5.6, compaction capped at 90% (~245K). Unverified. | https://community.openai.com/t/why-does-codex-report-a-258-400-token-context-window-for-gpt-5-6-sol/1394346 |
| 14 | *Secondary:* llm-stats / benchmarklist MRCR pages | mid-2026 | GPT-5.5 87.5% at 128–256K; GPT-5.6 73.8% at 512K–1M (self-reported, aggregator). Not checked against an OpenAI page. | https://llm-stats.com/benchmarks/mrcr-v2-8-needle-512k-1m |

**Where no data exists.** I found no published per-context-length results (MRCR, GraphWalks, Fiction.LiveBench, NoLiMa, or RULER) for Opus 5.5, Sonnet 5.5, Haiku 5.5, or Fable 5.2. Fiction.LiveBench's own page would not load as text and the Epoch AI mirror shows no table, so I have **no** Fiction.LiveBench numbers at all — none are used here. I found nothing first-party for Gemini 3.x by length, and nothing on Copilot's compaction threshold.

## Live probe

**Method.** A synthetic change log of config operations (`[#00042] svc-amber-07.timeout_ms: increase by 15`). Twenty target variables each receive 10 operations spread across the whole log — 200 relevant lines — among thousands of look-alike distractor lines (same service with another key, same key on a neighbouring service number). Operations are set, increase, decrease, double, undo-last-change, and copy-from-another-target, so a correct final value needs every relevant line in order. The 200 target lines and the 20 answers are identical at every size; only the distractor count changes. Score = final values exactly right out of 20. One call per cell, via `claude -p` with no tools, no MCP, no project settings or hooks, a one-line system prompt, default effort, `--autocompact 1M`, run from outside the repo. Scripts: `threshold-probe/gen.py`, `run.sh`, `score.py`; fixtures in `threshold-probe/fixtures/`, raw model output in `threshold-probe/results/`. The pilot fixture was not kept; `OPS_PER=6 python3 gen.py 50000 <prefix> 17.0` regenerates it.

**Raw results** (input tokens are the measured request size):

| Model | Target size | Measured input tokens | Correct / 20 | Output tokens | Reported cost |
|---|---|---|---|---|---|
| Opus 5.5 (pilot, 6 ops per target = 120 lines) | — | 81,129 | 20 | 4,467 | $0.74 |
| Opus 5.5 | 50K | 50,306 | 20 | 5,309 | $0.51 |
| Opus 5.5 | 120K | 119,928 | 20 | 6,184 | $1.08 |
| Opus 5.5 | 150K | 148,955 | 20 | 5,591 | $1.30 |
| Opus 5.5 | 200K | 199,618 | 20 | 5,558 | $1.71 |
| Opus 5.5 | 300K | 297,678 | 20 | 6,407 | $2.51 |
| Sonnet 5.5 | 150K | 148,959 | 20 | 5,670 | $0.65 |
| Sonnet 5.5 | 300K | 297,682 | 20 | 6,683 | $1.26 |
| Haiku 5.5 | 50K | 50,331 | 20 | 22,371 | $0.02 |
| Haiku 5.5 | 150K | 148,980 | 19 | 22,516 | $0.21 |
| Haiku 5.5 | 300K | 297,703 | 14 | 43,533 | $0.41 |

**Spend.** 11 model calls (cap was 15). About 1.84M input tokens and 0.13M output tokens; the CLI reported about $10.40 in total.

**What it shows and what it does not.**

- Opus 5.5 and Sonnet 5.5 hit the ceiling everywhere, including after I made the task harder (120 → 200 relevant lines). A ceiling result means the task could not find their limit below 300K; it does not show there is none.
- Haiku 5.5 shows a real slope, with the first miss at 150K. It is the only evidence in this report of degradation on a current Claude model.
- Not run: Fable 5.2 (cost), sizes above 300K, Sonnet at 50K/120K/200K, any repeat (so no variance estimate), Codex, Gemini, Copilot. Those are skips, not passes.
- The probe is a single read of a clean, ordered document. A real session at 150K is tool output, superseded file reads, and instructions given 100K tokens ago. The probe says nothing direct about that.

## Local evidence

**Budget ledger** (`.context-budget/context-ledger.jsonl`, 774 rows, 239 sessions, 22 Jul – 6 Dec 2026; 753 rows Claude, 11 copilot-cli, 10 Codex):

| Measure | Jul–Aug | Sep–Dec |
|---|---|---|
| Sessions | 85 | 154 |
| Median peak per session | 147K | 133K |
| Sessions peaking ≥150K | 35 | 15 |
| STOP records: median / p90 / max | 161K / 194K / 242K | 158K / 163K / 169K |

- Since September, sessions told to stop at 150K finish at about 158K, at most 169K. In August they ran to 175–242K (nine sessions over 175K). Overshoot is now small and steady.
- Rows whose label mentions a redo, correction, corruption, or stale state: 1 of 185 below 100K, 2 of 174 at 100–120K, 4 of 330 at 120–150K, 0 of 85 above 150K. No trend. Labels are free text written by the agent, so this is a weak signal either way.

**Session-start cost** (first assistant turn in the 41 retained Claude transcripts, all `claude-opus-5-5`, Nov–Dec 2026): minimum 50.3K, median 55.1K, maximum 59.5K. November median 56.3K, December median 52.2K. So a session reaches WARN after ~65K of work and STOP after ~95K. The archived analysis found the same shape in August (~51K, "28–34% of the 150K STOP").

**Handoff ledgers** (`work/*/handoff.md` and `handoff-archive.md`, ~7,900 lines, searched for forgotten constraints, repeated work, corruption, re-asked questions):

- One clear quality incident with a token count: **plans session 15**. It left a stale duplicate block in `work/jev-integration/handoff.md` and spliced its own block into the header comment of the plans ledger. Its own handoff records "WARN at ~128K during the fix pass" (`work/plans/handoff-archive.md`). The next session found both defects. The same session was also working against a snapshot that a concurrent session had changed, so context size is not the only candidate cause.
- A second, similar incident (concurrent-sessions s7, a mid-word in-place edit) is recorded in project memory without a token count.
- No handoff ledger attributes a defect to being past 150K. One entry (template-improvement-review) records rolling over at 135K on purpose "so L45 is built with headroom, not in the dumb zone" — a choice, not an observed failure.
- No transcript shows auto-compaction pre-empting a rollover.

Reading: the local record neither shows degradation above 150K nor proves its absence. It does show that the only dated incident fell under the current STOP, and that the fixed ~52K start cost is what makes the current window feel tight.

## Open uncertainties

1. **Agentic quality by context size is unmeasured** for every Claude 5 model. A proper test would replay a real task at controlled starting sizes and grade the output. This is the main gap.
2. **Probe sample size is one per cell.** Haiku's 19/20 at 150K could be noise; its 14/20 at 300K is unlikely to be.
3. **Fable 5.2 has no data here at all.**
4. **Codex's compaction point (~245K) rests on community reports.** Run `/status` in Codex to confirm before relying on STOP 200K there.
5. **Copilot's compaction threshold is unknown.**
6. **Claude Code's `auto` window can move again.** The docs say Anthropic "continues to evaluate `auto` for future models"; the 1 Dec change was described as rolling out. Re-check `/autocompact` after upgrades.
7. **Cost was not modelled.** A higher STOP means fewer rollovers but larger requests on every turn; with ~98% cache-read share the second effect is small, but I did not price it.
8. **The per-model split needs a mechanism.** Thresholds can be overridden per work item (`work/<item>/context-budget.env`) or by environment variable, but nothing selects them by model or runtime automatically. Whether to build that is a separate decision.
9. **Fiction.LiveBench and current MRCR tables could not be read from a primary page.** If you have access to them, the 120K/192K columns for current models would be the best outside check on this recommendation.

## Progress log


- [gen 1] 2026-12-06 — Read context-budget.env, docs/context-budget.md (Thresholds, Ledger), work item README + launcher. Next: local ledger mining, web research, live probe. Open: all sections.
- [gen 1] 2026-12-06 — Local ledger + transcript mining done (numbers held for the write-up: session start 50–58K; STOP overshoot median 159K; one corruption incident at ~128K). Web research done: Claude Code auto-compact is now ~367K on 1M models (docs + changelog v2.1.334, 2026-12-01), Opus 5.5 system card has no per-length data. Probe: generator/runner in `threshold-probe/`; 4 of ≤15 calls used (Opus 5.5 at 81K pilot, 50K, 120K, 150K: all 20/20). Next: Opus 200K/300K/400K, Sonnet 150K/300K, Haiku 150K; then write the report. Open: all report sections still to be written.
- [gen 1] 2026-12-06 — Probe finished (11 calls: Opus 5.5 flat to 300K, Sonnet 5.5 flat at 150K/300K, Haiku 5.5 20→19→14). Report written in full. Next: nothing. Open: see "Open uncertainties".
