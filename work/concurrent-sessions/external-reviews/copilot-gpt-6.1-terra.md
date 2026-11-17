 ● skill(doc-review)

I’ll check the design against the session-loop code and the available Copilot CLI documentation, then prioritize practical failure modes.

 MD Read work/concurrent-sessions/research.md too large, not read

 MD Read work/concurrent-sessions/decisions.md 24 lines read

 ● Checking my documentation "Copilot CLI session ID environment variable, session start and per-tu…

 $ Shell Inspect sizes and locate hook files 20 lines…
   wc -l work/concurrent-sessions/research.md scripts/context-budget.sh
   scripts/launch-next-session.sh scripts/session-loop.sh scripts/lib/session-lib.sh
   docs/context-budget.md; ls scripts/hooks

 MD Read work/concurrent-sessions/research.md L1:112 (112 lines read)

 MD Read work/concurrent-sessions/research.md L113:225 (113 lines read)

 MD Read work/concurrent-sessions/research.md L226:333 (108 lines read)

 ● Checking my documentation "Hooks input JSON sessionId userPromptSubmitted preToolUse deny output…

 ● Checking my documentation setting:hooks.preToolUse, setting:hooks.sessionStart, setting:hooks.ag…

 $ Shell Inspect registration and locate loop, hooks and stall … output too large to show (24.2 KB)…
   nl -ba scripts/context-budget.sh | sed -n '750,920p'; rg -n
   'stall|inbox|supervisor|SESSION_ID|register|next-session|handoff|commit' scripts/session-loop.sh
   scripts/launch-next-session.sh scripts/lib/session-lib.sh
   scripts/hooks/context-budget-copilot-hook.sh scripts/hooks/context-budget-hook-lib.sh

 $ Shell Read loop progress, rollover and launching 299 lines…
   nl -ba scripts/session-loop.sh | sed -n '285,390p;400,490p'; nl -ba
   scripts/launch-next-session.sh | sed -n '250,280p;370,440p'

 $ Shell Read record binding and supervisor checks 152 lines…
   nl -ba scripts/context-budget.sh | sed -n '785,904p;1020,1051p'

 $ Shell Read design proposals with line numbers 167 lines…
   nl -ba work/concurrent-sessions/research.md | sed -n '65,102p;114,190p;206,257p'

 $ Shell Read lock implementation and Copilot hook wiring 157 lines…
   nl -ba scripts/lib/session-lib.sh | sed -n '1,100p'; nl -ba
   scripts/hooks/context-budget-copilot-hook.sh | sed -n '1,160p'; nl -ba
   scripts/hooks/context-budget-adapters.conf | sed -n '1,120p'

 $ Shell Locate launcher instructions, hooks and session identi… output too large to show (33.5 KB)…
   rg -n 'First actions|register|next-session|inbox|sessionStart|COPILOT_AGENT_SESSION_ID|hooks'
   skills/session-rollover/SKILL.md docs/context-budget.md scripts/hooks/context-budget-hook.sh
   scripts/context-budget.sh .github/hooks .claude/settings.json

 ● Checking my documentation setting:hooks.userPromptSubmitted, topic:config#claude-code-plugins-sk…

The main risks are at session startup and at the boundary between advisory helper rules and actual ownership. I’m checking those paths against the hook and registration implementations.

 $ Shell Inspect registration hook output and runtime identity 245 lines…
   nl -ba scripts/hooks/context-budget-hook.sh | sed -n '55,185p'; nl -ba
   scripts/hooks/context-budget-claude-session-hook.sh | sed -n '1,100p'; nl -ba
   .github/hooks/context-budget.json | sed -n '1,130p'; nl -ba scripts/context-budget.sh | sed -n
   '448,478p;905,965p'

 $ Shell Inspect supervisor locking and ownership mutations 238 lines…
   nl -ba scripts/session-loop.sh | sed -n '100,175p;210,285p'; nl -ba scripts/context-budget.sh |
   sed -n '1050,1135p'

 ● Checking my documentation "COPILOT_AGENT_SESSION_ID environment variable session identity hooks …

 $ Shell Inspect startup instructions and inbox tracking assumptions 119 lines…
   rg -n 'First actions|register|next-session|session-start|SessionStart|COPILOT_AGENT_SESSION_ID'
   skills/session-rollover/SKILL.md docs/context-budget.md | head -65; rg -n 'First
   actions|register|session-rollover' work/concurrent-sessions/next-session.md; nl -ba
   scripts/context-budget.sh | sed -n '20,45p'; nl -ba .gitignore | sed -n '20,45p'

 $ Shell Pin citations for helper guard and hook limits 131 lines…
   nl -ba work/concurrent-sessions/research.md | sed -n '17,26p;50,64p;185,202p;257,274p'; nl -ba
   scripts/hooks/context-budget-hook-lib.sh | sed -n '1,70p'

 $ Shell Confirm actual launcher instructions and automatic registration side effects 160 lines…
   nl -ba work/concurrent-sessions/next-session.md | sed -n '1,30p'; nl -ba
   skills/session-rollover/SKILL.md | sed -n '145,174p'; nl -ba docs/context-budget.md | sed -n
   '85,112p;188,202p'; nl -ba scripts/context-budget.sh | sed -n '950,1006p'

 ● Checking my documentation topic:environment#environment-variables-12, setting:hooks.userPromptSu…

**Verdict:** Sound with changes.

**Top issues:**

1. **The next session may never see a steer.** Copilot’s automatic hook discards registration output (`scripts/hooks/context-budget-hook.sh:138-141`), and an existing launcher can explicitly skip manual registration (`work/concurrent-sessions/next-session.md:17-18`). Changing the rollover skill affects future launchers, not that one (`skills/session-rollover/SKILL.md:150-167`). Put an unconditional inbox read in the actual bootstrap path and test existing launchers across runtimes.

2. **The ownership fix covers too little.** A dead recorded owner can be adopted even with a live supervisor, and the proposed `filled` check can race a supervisor change because the current compare-and-set checks only sequence and session ID (`scripts/context-budget.sh:864-889`). Gemini sessions also share `workspace` as their ID (`:464`). Gate *all* ownership transitions under a live supervisor, check supervisor state atomically, and fail closed when identity is ambiguous. Matching environment variables alone are not proof of ownership.

3. **Acknowledgement can lose work.** If the owner marks an entry consumed and then crashes before acting, the successor will skip it (`work/concurrent-sessions/research.md:81-83,234-235`). Define acknowledgement as a durable disposition, distinguish accepted from completed where needed, and make retries safe. Delivery after a loop stops is **unverified**; expose pending entries and the stopped state rather than implying delivery.

4. **The inbox format is ambiguous.** Two entries from the same session in one second have identical IDs; arbitrary message text can imitate headers or consumption lines (`research.md:71-83`). Use collision-resistant IDs and a well-defined escaped or structured format; validate duplicate consumption and malformed records. Test concurrent writers and interrupted writes. The reused lock also expires by age, not proven writer death (`scripts/lib/session-lib.sh:45-48,75-77`).

5. **The guard is advisory, not a write boundary.** A helper can write through shell commands, other runtimes, or plan verbs (`research.md:176-190`). Automatic registration also writes workspace state (`scripts/context-budget.sh:924-932,951-980`), contrary to a literal “writes only inbox” claim. State these limitations and administrative exceptions clearly; use an explicit helper launch instruction and enforce stronger isolation if the restriction must be guaranteed.

6. **Commit and stall semantics need clarity.** Excluding the inbox from both progress checks is correct (`scripts/session-loop.sh:318-337`), but an inbox-only session can then trigger a stall even after responding to a steer. Define that intended outcome. A concurrent append after `git add` is not included in that commit; coordinate staging with appends or explicitly accept a dirty, uncommitted tail and show it to the operator.

**Runtime notes:**

- **Verified, Copilot CLI:** `COPILOT_AGENT_SESSION_ID` is available in agent shell commands; native hook payloads use `sessionId`. This build’s CLI documentation confirms both.
- **Verified:** `sessionStart` is this repository’s *configured check hook*, not Copilot’s only available hook: `userPromptSubmitted`, `postToolUse`, and `agentStop` also exist. See `scripts/hooks/context-budget-adapters.conf:49` and this build’s CLI documentation.
- **Verified:** `preToolUse` can deny a tool call. Claude-style hooks are also loaded by Copilot and receive Claude-style fields, so “Claude hook” does not necessarily mean Claude-only. Coverage of shell-mediated writes is **unverified**.

**Simpler alternative:** Keep the single locked inbox and explicit next-session read, but defer the partial pre-tool hook and board integration. Start helpers with a clearly stated advisory role; prioritize reliable delivery, atomic ownership gating, and recovery first.



Changes    +0 -0
AI Credits 11.96 (53s)
Tokens     ↑ 298.8k (224.5k cached, 74.3k written) • ↓ 3.1k (656 reasoning)
Resume     copilot --resume=9de715ab-ce2c-40fc-853b-260b714a177f
