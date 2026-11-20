#!/usr/bin/env bash
#
# Re-enable model-invocation for the cc-sdd v3 kiro-discovery and kiro-impl
# skills by commenting out the `disable-model-invocation: true` line in their
# SKILL.md frontmatter.
#
# Why: cc-sdd v3 ships these two skills with `disable-model-invocation: true`,
# which blocks programmatic invocation by Claude (e.g. /plan chaining into
# discovery). The flag is preserved as an HTML comment so the upstream origin
# stays visible in the file.
#
# Idempotent: matches only the active (uncommented) form. Safe to re-run.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

cd "${REPO_ROOT}"

patched=0
for skill in kiro-discovery kiro-impl; do
    f=".claude/skills/${skill}/SKILL.md"
    if [[ ! -f "$f" ]]; then
        echo "[skip] $f not found"
        continue
    fi

    # BSD sed (macOS) and GNU sed both accept `-i.bak`. We always specify the
    # backup suffix and remove the .bak afterwards for portability.
    sed -i.bak \
        's|^disable-model-invocation:[[:space:]]*true[[:space:]]*$|<!-- & -->|' \
        "$f"
    rm -f "${f}.bak"

    if grep -qE '^<!-- disable-model-invocation:[[:space:]]*true[[:space:]]*-->$' "$f"; then
        echo "[ok]   $f — model invocation enabled"
        patched=$((patched + 1))
    else
        echo "[warn] $f — flag line not found (already removed by upstream?)"
    fi
done

echo "patched ${patched} skill(s)"
