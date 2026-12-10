#!/usr/bin/env bash
# Give the unreleased changelog entries a version and push them to main, so CI checks the
# commit publish.sh tags.
#
#   scripts/release.sh X.Y.Z
set -euo pipefail
V=${1:-}
[[ "$V" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "usage: $0 X.Y.Z" >&2; exit 2; }
LAST=$(git for-each-ref --count=1 --sort=-v:refname --format='%(refname:short)' 'refs/tags/[0-9]*.[0-9]*.[0-9]*')
if [ "$(printf '%s\n' "$V" "$LAST" | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)" = "$LAST" ]; then
    echo "Error: $V is not above $LAST, the last release." >&2
    exit 1
fi
"$(dirname "$0")/changelog.sh" release "$V"
git commit -q -m "chore: release $V" CHANGELOG.md
git push -q origin main
echo "✓ main carries $V. Next, once CI has passed on it:  just publish"
