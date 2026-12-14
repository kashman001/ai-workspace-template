<!--
File: docs/runbooks/copilot-cli.md
Purpose: Set up Copilot CLI for this workspace — footer status line, assisted
         approvals, and the repo's push guard hook.
See: docs/recommended-tooling.md §1a (what each piece is and why)
-->

# Copilot CLI setup

Needs: `copilot` (CLI 1.0.125 or newer), `jq`, `git`.

1. **Check:** `scripts/setup-copilot-cli.sh --check` — exit 1 lists what is missing.
2. **Apply:** `scripts/setup-copilot-cli.sh` — adds `statusLine`,
   `defaultPermissionMode: "assisted"` and `assistedApprovalInstructions` to
   `~/.copilot/settings.json`. Keys you already set are kept; `--force`
   replaces them. These keys are user-global (not repo-overridable).
3. **Trust the folder:** start `copilot` in the repo and trust it. Repo hooks
   (`.github/hooks/workspace-guard.json`) run only after that.
4. **Verify:** `/env` lists the `preToolUse` hook; the footer shows four rows;
   the top bar reads "Assisted Permissions". Asking Copilot to run
   `git push origin main` should be denied with a "open a PR" message.

Undo: delete the three keys from `~/.copilot/settings.json`, or
`/permissions manual` for the current session. Assisted mode is an LLM judge,
not a security boundary — see `docs/recommended-tooling.md` §1a.
