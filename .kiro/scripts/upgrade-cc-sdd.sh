#!/usr/bin/env bash
#
# Canonical upgrade path for cc-sdd. Runs the upstream installer in skills mode
# and then re-applies the local patch that re-enables model-invocation on
# kiro-discovery and kiro-impl.
#
# Use this instead of calling `npx cc-sdd@latest` directly — the raw upstream
# install would re-disable model invocation, breaking automated /plan chaining.
#
# Usage:
#   ./.kiro/scripts/upgrade-cc-sdd.sh             # latest, en
#   ./.kiro/scripts/upgrade-cc-sdd.sh --lang de   # any extra flags forwarded to cc-sdd

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${REPO_ROOT}"

echo "==> upgrading cc-sdd (skills mode)..."
npx cc-sdd@latest --claude-code-skills "$@"

echo "==> re-applying local kiro-skill patches..."
bash "${SCRIPT_DIR}/patch-kiro-skills.sh"

echo "==> cc-sdd upgrade complete. Review changes with: git diff"
