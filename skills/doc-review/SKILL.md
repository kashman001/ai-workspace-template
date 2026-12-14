---
name: doc-review
description: >-
  Multi-perspective review of a technical document: audience gate first, six
  reviewer lenses each run blind in a fresh context, findings synthesized into
  prioritized recommendations.
disable-model-invocation: true
---

# doc-review — Documentation Review Orchestrator

Orchestrate a multi-perspective review of a technical document: run several
specialist reviewers, then synthesize their findings into one prioritized set
of recommendations.

**Document under review:** the path given as the argument, or content the user
pastes. If neither is given, ask for it before anything else.

---

## PHASE 0 — Gate: establish audience before reviewing anything

Review only against an audience model the user has confirmed. Read the document
first just far enough to fill in what it states about these points:

1. **Audience segments** — each reader group, its role and technical depth
   ("platform engineers authoring Rego policies", not "engineers").
2. **Job to be done, per segment** — the decision or task reading unblocks.
3. **Reading context** — start to finish, skim for one answer, follow along
   with a terminal open, or forward to someone else.
4. **Prior knowledge and vocabulary** — what is assumed known; which terms are
   house jargon.
5. **Document intent** — tutorial, how-to, reference, or explanation. "All of
   them" is likely the root problem: ask the user to pick a primary.
6. **Constraints and success criteria** — length, venue, style guide, and how
   the user will know the document worked.

Then send the user one message: a compact table of the model, each row marked
*stated in the doc* or *assumed*, and a question for each point the document
leaves open. The gate is passed when the user confirms the table or fills the
gaps.

---

## PHASE 1 — Run the reviewers

The six lenses below are the review's coverage; how many reviewers carry them
is your call. Fold related lenses into one reviewer for a short document (A
with F, D with E); give a lens its own reviewer when the document is long,
serves several segments, or the lens needs heavy legwork (Agent C's
walkthrough, Agent E's check against code).

Every reviewer works **blind**: it sees the document, the confirmed audience
model and its own mandate, and starts from nothing else, so no critique
anchors on another. Two steps keep it blind:

1. **Write every brief before any reviewer runs.** One file per reviewer under
   `.tmp/doc-review/<doc-slug>/` (git-ignored): the document's path (or the
   pasted text), the confirmed audience model, that reviewer's lens
   mandate(s) copied from below, the output contract, and the path its
   findings go to (`findings-<reviewer>.md` beside the brief). Done when every
   brief is on disk, before the first reviewer starts.
2. **Run each reviewer in a fresh context.** Start each from its brief alone:
   a subagent, or a headless call to your runtime's own CLI (`claude -p`,
   `codex exec`, `gemini "<prompt>"`, `opencode run`, `copilot -p`) with the
   prompt "Read `<brief>` and do what it says." Serial or parallel is your
   choice; each reviewer's input is its brief and nothing more. The findings
   files stay unread until Phase 2. Done when every findings file exists.

   **No fresh context available** (no subagent tool and no runtime CLI on
   `PATH`): run the reviewers yourself one after another, each from its
   brief, writing its findings file before starting the next, and put this
   line in the synthesis verdict: *"The lenses shared one context, so later
   lenses may echo earlier ones."*

### Agent A — Structure & mode integrity

Audit against the Diátaxis framework (tutorial / how-to / reference /
explanation). Identify where the document mixes modes — architecture rationale
wedged into a step-by-step, exhaustive parameter tables inside a narrative
walkthrough, and so on. Mode-mixing is the most common cause of "too much
detail" and "not enough detail" appearing in the same document. Propose a split
or a reordering. Assess whether headings form a scannable, self-describing
outline that stands alone.

### Agent B — Audience fit (one instance per segment)

Review once per confirmed audience segment, each pass reading *as* that
reader. Each reports:

- Where this reader stops caring, and why
- Content that is over-explained for them (their time wasted)
- Content that is under-explained or assumes knowledge they lack (their blocker)
- Undefined terms, unexpanded acronyms, unexplained internal references
- Whether the first 100 words tell them this document is for them

Rate: would this reader finish it? Would they get their answer?

### Agent C — Task completion walkthrough

Attempt to actually complete the document's primary task using only the
document. Narrate each step and flag every point where you must guess, infer,
look elsewhere, or backtrack. Report missing prerequisites, unstated
assumptions, ordering errors, steps that silently require elevated access or
unnamed tooling, and any place where success or failure is not verifiable by
the reader. This is the empirical check — do not be charitable.

### Agent D — Language, clarity & consistency

Flag passive voice that hides the actor, nominalizations, buried subjects,
sentences over ~30 words, ambiguous pronouns, and inconsistent terminology for
the same concept (list every variant). Check that code samples, commands, and
outputs are complete, copy-pasteable, and consistently formatted.
**Do not report Flesch-Kincaid or grade-level scores** — they penalize
necessary domain vocabulary and measure nothing that matters here. Report
specific sentences instead.

### Agent E — Accuracy & completeness

Check internal consistency: do stated values, names, versions, and flags match
across the document? Flag claims that look stale, unverifiable, or contradicted
elsewhere in the doc. If you have access to the underlying code, config, or
repo, verify against it and report drift. Flag anything that reads as
accurate-sounding but unsupported.

### Agent F — Skim and forward test

Read only headings, first sentences of paragraphs, bold text, tables, and
callouts — nothing else. Report what a skimming reader walks away believing.
Then assess: if this document were forwarded to a decision-maker who reads the
first screen and nothing more, what would they conclude, and is that the
intended conclusion?

**Output contract for every reviewer** — so findings are comparable and
de-dupable:

| Field | Requirement |
|---|---|
| Location | Section heading and quoted anchor phrase |
| Finding | What is wrong, in one sentence |
| Affected segment(s) | From the confirmed audience model |
| Severity | Blocker / Major / Minor / Polish |
| Recommendation | Specific and actionable — not "clarify this" |
| Confidence | High / Medium / Low |

Severity definitions: **Blocker** — a target reader cannot complete their job.
**Major** — they can, but with wasted effort or a real chance of error.
**Minor** — friction or inconsistency. **Polish** — style preference.

**Phase 1 done when:** every lens has a findings file, Agent B one per audience segment,
each with findings in the output contract or a plain statement that it has nothing to report.

---

## PHASE 2 — Synthesize

Read every findings file now: this is the first point where the reviewers'
findings enter your context. Then produce:

1. **Verdict** — 3 sentences: does this document serve its named audiences,
   and what is the single highest-leverage change? Add the shared-context
   line from Phase 1 when the lenses ran in one context.
2. **Root cause** — is the core issue structural (wrong document shape,
   mode-mixing, serving too many audiences at once), a content gap, or
   surface-level writing? Say which. Do not hand the user a list of line edits
   if the real problem is that this is three documents.
3. **Prioritized findings** — merged and de-duplicated across reviewers,
   ordered by severity then by number of segments affected. Note explicitly
   where reviewers disagreed, and which view you find more credible.
4. **Audience coverage matrix** — segments as rows, sections as columns; mark
   each cell essential / useful / noise. This is where over- and under-detail
   becomes visible as a pattern rather than a complaint.
5. **Recommended restructure** — a proposed heading outline, including any
   split into separate documents, with a one-line rationale per document and
   its intended reader.
6. **What is already working** — be specific; the user needs to know what not
   to break.

**Phase 2 done when:** all six parts exist, and anything you were asked to assess but could
not is flagged with the reason.

## Rules

- Diagnose, then wait: rewrite the document only when the user asks.
- Judge the document against the user's stated audience, not against your own
  preferences.
- "Add more detail" is only a valid recommendation if you name the specific
  missing fact and the segment that needs it.
- A reviewer with nothing substantive to report says so plainly; an empty
  section is a valid result.
- Flag anything the user asked for that you could not assess, and say why.
