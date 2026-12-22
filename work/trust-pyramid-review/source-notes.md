# Source notes — "All Code Is Slop (Except Mine)"

Source: https://youtu.be/O_zcc6Xl12g (Lauren Tan, SpaceXSI; AI Engineer;
17:31; 2026-11-14). Read from YouTube auto-captions on 2026-12-18. The
caption track looks machine-translated: the speaker appears as "Potato",
the product as "Grokbot/Graph Bot/Grabot", the framework as "Dune". No
transcript is stored here. To re-read it:
`yt-dlp --skip-download --write-auto-subs --sub-langs en --sub-format vtt -o v "https://youtu.be/O_zcc6Xl12g"`
(run it in a scratch dir outside the workspace).

## The talk's ideas (speaker's claims, not verified)

1. **Inverted pyramid of effort.** Deterministic first (API design,
   architecture, refactoring; linters, type systems, compilers, tests), then
   verification (runtime and formal), and descriptive instructions (rules,
   skills, AGENTS.md: anything needing judgement) last.
2. **Correct with a check, not a rule.** "When you fix your agent, consider
   turning this into a deterministic check instead of adding a new line to
   your rules or agents.md." Lint errors should tell the agent to fix the root
   cause, not patch the symptom. Do this often enough and there is nothing
   left to review, so agents can merge most of their own PRs.
3. **Codebase as garden.** Code is the agents' largest input. Workarounds,
   anti-patterns, obsolete code and debt look like established patterns and
   get copied, so keep the codebase clean.
4. **Ban the subtle, and use directory structure as context.** Anything that
   takes nuance to use well gets misused (example: React `useEffect`), so ban
   it outside a sanctioned API. There are two top-level dirs (Electron main /
   renderer), and imports between them are blocked by a dependency analyzer
   plus lint.
5. **Markdown is a loophole.** Agents use docs, comments, rules and skills to
   justify not doing it properly, and they over-apply a small correction as a
   hard rule. Example: agents spread imperative timers as a quick fix, each
   with a comment defending it. Response: ban ~99% of code comments, since
   they go stale, nobody reads them, and they are not enforceable.
6. **Review means reviewing verification artifacts:** videos, screenshots,
   diagrams, formal proofs. The runtime-verification skill holds a *feature
   map* (a sitemap of user-visible features, a shared vocabulary) and its own
   reusable, testable CLI driver. They also use formal verification (TLA+ for
   cross-device flows, Lean for algorithms) and property-based UI testing.
   Claim: most tokens (one cited engineer: 70%) go to verification.
7. **Inner loop before outer loop.** Don't build a "software factory" on a
   loop that produces garbage: automating it only makes more garbage and
   burns tokens. Start with lint rules to stop new anti-patterns, then clean
   out the old ones and harden verification.

## Already in the template (don't re-recommend)

- Idea 6: pstack `create-verification-skill` / `maintain-verification-skill`
  (feature map included), `create-formal-verification-skill`,
  `maintain-formal-verification-skill`. Catalog: `skills/vendored-skills.md`.
- Idea 2: `skills/retro/SKILL.md` (mechanical → deterministic check;
  judgement → coding standard), `skills/checkpoint/SKILL.md` →
  "Promote a repeat to a check", the `**Enforced by:**` field in
  `docs/operational-knowledge.md` (backlog L60, `work/harness-engineering`).
- Idea 5, partly: pstack `unslop`, `why`.

## Candidate gaps (hypotheses for s1 to confirm or reject)

| # | Idea | Hypothesis | First evidence (2026-12-18) |
|---|---|---|---|
| A | 2 | Most gotchas are still prose, not checks | `docs/operational-knowledge.md`: 29 `## ` entries, 4 `Enforced by` lines |
| B | 1, 5 | Too much of the always-loaded guidance is rules that could be checks or are stale | `CONTEXT.md` is 276 lines; not yet classified |
| C | 2 | `scripts/check-*.sh` failure messages say what broke but not the root-cause fix | not yet audited |
| D | 6 | No PR template asks for verification evidence | `.github/` has no PR template |
| E | 3, 4, 5 | No guidance for *product* repos on comment policy, directory boundaries, or banning hard-to-use APIs | belongs with `work/quality-gates/` (G2/G3) |
| F | 7 | `session-loop.sh` will start an unattended chain while the checks are red | not yet checked |
