#!/usr/bin/env bash
# SessionStart hook shared by every irmahs-labs app. The app's
# .claude/settings.json downloads this file and runs it; this file then:
#   1. downloads the other shared hooks next to itself, so they are up to date;
#   2. in Claude Code cloud sessions, installs the npm dependencies so tests,
#      lint and builds work.
set -uo pipefail

# The other shared hooks. A new one goes here and in the README.
hooks=(ultracite.sh)

dir=$(cd "$(dirname "$0")" && pwd) || exit 1
base="https://raw.githubusercontent.com/irmahs-labs/workflows/${IRMAHS_HOOKS_REF:-main}/hooks"

# Each one lands under a temporary name first, so a failed download leaves the
# last good copy in place and a hook that is running never sees half a file.
for hook in "${hooks[@]}"; do
  tmp=$(mktemp "$dir/.$hook.XXXXXX") || continue
  if curl -fsSL --max-time 15 "$base/$hook" -o "$tmp"; then
    mv -f "$tmp" "$dir/$hook"
  else
    rm -f "$tmp"
    echo "Could not update the shared hook $hook; the last downloaded copy, if any, stays in use." >&2
  fi
done

[[ "${CLAUDE_CODE_REMOTE:-}" == "true" ]] || exit 0

cd "$CLAUDE_PROJECT_DIR" || exit 1
npm ci --ignore-scripts --no-audit --no-fund
