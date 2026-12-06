#!/usr/bin/env bash
# File: scripts/copilot.sh
# Purpose: Start Copilot CLI by hand with the same allow rules the rollover
#          launcher passes (scripts/lib/copilot-rules.sh), so chains such as
#          `scripts/x.sh ... && git status; printf 'rc=%s\n' "$?"` run without a
#          prompt. Copilot still checks each part of a chain itself. Plain
#          `copilot` keeps only the lone-script hook (.github/hooks/).
# Usage:   scripts/copilot.sh [copilot args...]   e.g. scripts/copilot.sh --resume
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=lib/copilot-rules.sh
. "$ROOT/scripts/lib/copilot-rules.sh"
copilot_allow_rules "$ROOT"
exec copilot "$@" --allow-tool "${COPILOT_ALLOW[@]}"
