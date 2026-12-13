# Source notes (read on demand; don't fetch the sources again)

## Anthropic — "Unhobbling agent harnesses" (Lance Martin, 2026-12-08)

URL: https://claude.dev/blog/unhobbling-agent-harnesses/ (summarized by a fetch subagent; quote-check before citing numbers)

Benchmark: a 44-ticket support desk on Opus 5.5. Anthropic planted the anti-patterns, so the numbers are illustrative.

| # | Anti-pattern | Measured effect | Instead |
|---|---|---|---|
| 1 | Verification rituals ("double-check your work") | +23% cost, no accuracy gain | Check finished work against completion criteria; bounded retries |
| 2 | Redundant review steps (a reviewer on every call or stage) | +89% cost, no gain | One final completion check (e.g. `/goal`) |
| 3 | Reasoning scaffolds (forced think-aloud, think tools) | — (may even cause a request to be declined) | Effort parameter |
| 4 | Fixed process guidance / hard-coded rules | Claude Code cut >80% of its system prompt with no eval loss | Goal + reasons + completion criteria; steps only when order matters; say when and why a rule applies |
| 5 | Narrow tools | — | General tools (shell, SQL); keep narrow tools that enforce a boundary |
| 6 | Mandated or fixed-role sub-agents | +55% cost (duplicate lookups) | Say when delegation is worthwhile; split by context, not org chart |
| 7 | Undersized token budgets / countdowns | 41% vs 100% late-shift resolution; the agent stopped early to write handoff notes | Show real limits; hard limits only as backstops |
| 8 | Invisible timeouts | — | Show the time budget and elapsed time |
| 9 | Boosters (IMPORTANT/MUST/CRITICAL) | +11% cost | Effort parameter |

Audit commands: `/doctor prompt-audit` (CLAUDE.md + skills; run `claude update` first), `/claude-api prompt-audit` and `/claude-api harness-audit` (custom harness prompts and code). The post advises running evals before and after changes and comparing score and cost.

## Video — "You Can Finally Stop Babysitting Claude" (The AI Automators, 2026-12-11, 15 min)

- He ran the audit in three zones on about 500K words of instructions. Each run took 5–7 minutes; all three together used about 2% of a 5-hour plan limit.
- He got 23 findings. Only 3 were the post's classic anti-patterns. About half were **drift**: files that contradict each other or the code, such as an instruction that says "retry until it passes" while the code stops after 2 attempts.
- The anti-patterns he did hit: an invisible 4-hour sandbox timeout, and "send almost every task to background subagents" (fix: soften it to optional).
- How the audit works: it lists files, greps for known patterns, and opens only the files that match. It's cheap but shallow. It misses quiet contradictions and only skims very large trees, so **scope it per zone**.
- Lessons: an audit is a snapshot, so run it on a schedule (weekly) and at commit time. If you keep repeating yourself to the agent, look for a broken link or stale instruction.

## First-pass mapping to this template (hypotheses, not verified findings)

- **Boosters:** rare. Only 2 NEVER, 2 MUST and 1 ALWAYS in `skills/`, `docs/` and `CONTEXT.md`. Low yield.
- **#7 Undersized budget:** the context-budget WARN/STOP rollover is the closest match. It's a real, measured signal (good), but STOP tells the agent to stop and hand off, which is the exact behaviour the post measured as harmful. Needs evidence, not a reflex cut.
- **#6 Mandated delegation:** check `doc-review` (six reviewers), `research-wave`, the fixed-role agents in `.claude/agents/`, and "tool-heavy work goes to a narrowed child".
- **#1/#2 Verification:** "Always re-read files before asserting facts", reconcile nodes that verify every claim, and review gates in skills. Judge each one: is it a final check or a per-step ritual?
- **#4 Fixed process:** `CONTEXT.md` is about 2K words and loads every session. Many skills are numbered procedures. Look for steps where the order doesn't actually matter.
- **Drift (the video's main finding):** 59 skills plus large docs, several vendored. Highest-yield area. Builds on the drift sweeps from `work/harness-engineering/`.
