// .opencode/plugins/secret-read-guard.js
// Refuses a shell command that prints a secret value (docs/service-access.md →
// "Secrets and agents"). The rule is scripts/hooks/secret-read-guard.sh, shared
// by every runtime; throwing here stops the tool call and shows the agent why.
// Listed first in opencode.json: graphify.js rewrites the command.
import { spawnSync } from "node:child_process";

export const SecretReadGuard = async ({ directory }) => ({
  "tool.execute.before": async (input, output) => {
    const command = output?.args?.command;
    if (typeof command !== "string") return;
    const r = spawnSync(`${directory}/scripts/hooks/secret-read-guard.sh`, ["opencode"], {
      input: JSON.stringify({ tool_input: { command } }),
      encoding: "utf8",
    });
    if (r.status === 2) throw new Error(r.stderr.trim());
  },
});
