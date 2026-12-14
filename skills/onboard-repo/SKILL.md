---
name: onboard-repo
description: Use when bringing a repository into the workspace — record its identity and auth in the registry, build/wire a graphify code index (with a manual-scan fallback), and derive committed code-structure / design / api docs under docs/repo-context/<repo>/ so agents and developers can pull repo knowledge on demand. Trigger when adding a repo, or when the user says "onboard this repo".
disable-model-invocation: true
---

# onboard-repo

You are **onboarding a repository** into this workspace. Capture its identity, build a
queryable index, and produce the committed reference docs other agents will pull on demand.

Vendor-neutral: any agent runtime can follow these steps. Claude Code also exposes this as
the `/onboard-repo` slash command (`.claude/commands/onboard-repo.md`, a thin wrapper around
this skill). Required input — the **repo name** (the registry key + `docs/repo-context/<name>/`
folder); optional second input — the **repo path** (defaults to the workspace root for a
single-repo workspace, else `repos/<name>/`).

## When to use
- Adding a new repo to the workspace (hosted or local).
- Refreshing an already-onboarded repo after material code change (`--refresh`).
- When the user says "onboard this repo".

## Prerequisites
- `scripts/onboard-repo.sh` (mechanical scaffolding) and the `docs/repo-context/_templates/`.
- graphify is **optional** — its absence triggers the manual-scan fallback, not a failure.
- Auth: `docs/runbooks/authentication.md` (verify-only; never log in or store secrets here).

## Steps

**Measured checkpoint (once per repo, after step 8):** run
`scripts/context-budget.sh record --label "onboard-repo: <repo> done"` — the ledger label,
and the only budget signal in a runtime where no hook has spoken — and act on the exit
code: `1` (WARN) — run `skills/session-rollover/SKILL.md` before the next repo; `2` (STOP)
— flush state and hand off immediately. Start the next repo only from an OK record.

Do these in order, concisely (reference artifacts by path — don't duplicate code):

1. **Record repo info.** Run `scripts/onboard-repo.sh <repo-name> [repo-path]`. Then open
   `docs/repos-registry.md` and fill the new entry's placeholders (Host/Clone URL/Auth
   method/Language-stack/Build-test-run/etc.). For a local repo use `Host: local`, `Clone
   URL: n/a`.
   For **Secret scan**, look without changing anything: a scanner in the repo's
   hooks (`.pre-commit-config.yaml`, `.husky/`, its `core.hooksPath`) or CI
   (gitleaks, trufflehog, GitHub secret scanning). Code at the workspace root
   has the workspace hook. Record what you found, or `none found`; never install
   a hook in the product repo.
   *Done when:* the entry has no `<…>` placeholders left, and its Location exists on disk. In a multi-repo workspace
   it is not the workspace root (`.`): `onboard-repo.sh` falls back to `.` when the repo is missing, so clone it first. The Location is a git repo (`git -C <path> rev-parse` succeeds), not an empty directory.
2. **Verify host auth.** Confirm access to the repo's host per `docs/runbooks/authentication.md`
   (e.g. `gh auth status`). Verify only — do not log in or write secrets. Local repos: skip.
   *Done when:* a host command succeeded against the repo's remote, or the repo is local and you skipped.
3. **Set up indexing.** Read the script's `Status:` line. If `graphify=fallback` and you want
   live queries, build the graph: run `/graphify` (Claude Code) or the graphify CLI in the repo
   path — this is an API-cost step, so do it deliberately. If graphify can't be used (not
   installed / unsupported), proceed with a manual scan; the committed docs below are produced
   either way.
   *Done when:* `graphify-out/graph.json` exists, or you have chosen the manual scan and said so.
4. **Write `code-structure.md`.** Fill `docs/repo-context/<repo>/code-structure.md` —
   directory map, modules & responsibilities, entrypoints, key flows. Use graphify queries
   (`graphify query/path/explain`, or the graphify MCP tools) when live; else a manual scan.
   Keep it high-level (not line-level) so it ages well.
   *Done when:* every template section has real content or is deleted, no `<…>` placeholder text remains, and each entrypoint named exists in the repo.
5. **Derive `design.md`.** Fill architecture overview, components & boundaries, data flow,
   key decisions/trade-offs, known constraints. This holds the "why" graphify can't recover —
   keep graphify-derivable facts in code-structure.md, not here.
   *Done when:* every template section has real content or is deleted, no `<…>` placeholder text remains, and each decision records its reason.
6. **Derive `api.md`.** Detect the repo type (service / library / CLI), fill the matching
   section(s), and delete the inapplicable ones.
   *Done when:* only the sections for the detected repo type remain, each filled.
7. **Wire discoverability.** Confirm the registry entry's "Covered by context docs" points at
   the folder; add the repo to `docs/repo-context/README.md`'s index; note it under
   `CONTEXT.md` → Covered Repos.
   *Done when:* the registry entry's "Covered by context docs" names the folder, and `docs/repo-context/README.md` and
   `CONTEXT.md` each list the repo as a line you added or confirmed this run.
8. **Flag for human review.** `design.md` and `api.md` are *your reading* of the code, not
   mechanically extracted — tell the user to review the three docs in the commit/PR diff
   before trusting them.
   If the registry says `Secret scan: none found`, say so and suggest gitleaks
   (`docs/runbooks/dependencies.md`); adding it is the repo owner's call.
   *Done when:* your final message names the three docs, says graphify is live or fallback, asks the user to
   review `design.md` and `api.md` before trusting them, and reports a `none found` secret scan.

To refresh later: `scripts/onboard-repo.sh <repo-name> --refresh` (re-stamps provenance +
runs `graphify update .`), then re-derive any docs whose content has drifted.

## Outputs
- A completed `docs/repos-registry.md` entry (identity + auth + stack + commands).
- A graphify graph (live query path) or a documented fallback.
- `docs/repo-context/<repo>/{code-structure,design,api}.md`, provenance-stamped.
- Discoverability wired (registry "covered", README index, CONTEXT.md) + a review nudge.

End by listing the three docs for the user to review, and whether graphify is live or fallback.
