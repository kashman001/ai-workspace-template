# Input to `work/quality-gates/` — product-repo guidance from the trust-pyramid talk

From `work/trust-pyramid-review/` (gap E, `findings.md`). These are points for
the quality-gates effort to weigh when it writes gate guidance for **product
repos**. They are the speaker's claims (Lauren Tan, *All Code Is Slop (Except
Mine)*, AI Engineer, 2026-11-14, https://youtu.be/O_zcc6Xl12g), not measured
facts; apply the effort's evidence tiers before recommending any of them.

## Points

1. **Order of investment.** Deterministic constraints (types, lint,
   dependency rules, tests) before verification, and both before written
   instructions. Gate guidance can say which gates come first for a repo
   that has none.
2. **Directory structure as an enforced boundary.** Few top-level areas with
   import rules between them, blocked by a dependency analyzer plus lint
   (talk example: Electron main vs renderer). Candidate gate: a
   dependency-rule check in CI (e.g. dependency-cruiser, import-linter,
   ArchUnit — pick per stack).
3. **Ban hard-to-use APIs outside a sanctioned wrapper.** Anything that takes
   nuance to use well gets misused by agents (talk example: React
   `useEffect`, imperative timers). Candidate gate: lint rules
   (`no-restricted-imports` / `no-restricted-syntax` or the stack's
   equivalent) with an allowlist for the wrapper module.
4. **Lint messages name the root-cause fix**, not just the symptom, so an
   agent fixing the error does the right thing. Applies to custom rules.
5. **Comment policy.** The speaker bans ~99% of code comments: they go stale,
   aren't read, aren't enforceable, and agents use them to justify
   workarounds. A softer policy fits most teams: no comments that defend a
   workaround; the why goes in the commit `Decision:` trailer or an ADR.
6. **Codebase as garden.** Agents copy whatever is there, workarounds
   included. Guidance: new lint rules first (stop new instances), then clean
   out old instances, then harden verification ("inner loop before outer
   loop"). Pairs with the L38 suite-health scope already routed here.
7. **Review = review the verification artifacts** (screenshots, recordings,
   proofs). The template's PR-template proposal (`findings.md` → D) and the
   pstack verification skills are the hooks to point at.
