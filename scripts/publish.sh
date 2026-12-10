#!/usr/bin/env bash
# Tag the release commit (HEAD) with the changelog's newest version, then make its GitHub
# release. A re-run skips each step already done.
#
#   scripts/publish.sh
set -euo pipefail
V=$(awk '/^## [0-9]/ {print $2; exit}' CHANGELOG.md)
[ -n "$V" ] || { echo "Error: CHANGELOG.md has no version to publish — run 'just release X.Y.Z' first." >&2; exit 1; }
NOTES=$("$(dirname "$0")/changelog.sh" notes "$V")

# CI also builds for Linux, which a Mac cannot check before the tag is out.
CI=$(gh run list --workflow ci.yml --commit "$(git rev-parse HEAD)" --limit 1 --json conclusion --jq '.[0].conclusion // ""')
[ "$CI" = success ] || { echo "Error: CI has not passed on the release commit (${CI:-no finished run})." >&2; exit 1; }

# --exit-code answers 2 for "no such tag"; anything else means origin was not reached.
REMOTE=0
git ls-remote --exit-code --tags origin "refs/tags/$V" >/dev/null || REMOTE=$?
case $REMOTE in
0) echo "· tag $V is on origin" ;;
2)
    if git rev-parse -q --verify "refs/tags/$V" >/dev/null; then
        if [ "$(git rev-parse "$V^{commit}")" != "$(git rev-parse HEAD)" ]; then
            echo "Error: the local tag $V names another commit than HEAD." >&2
            exit 1
        fi
    else
        git tag -a "$V" -m "$V"
    fi
    git push -q origin "refs/tags/$V" ;;
*)
    echo "Error: could not reach origin to look for tag $V." >&2
    exit 1 ;;
esac

if gh release view "$V" >/dev/null 2>&1; then
    echo "· GitHub release $V exists"
else
    gh release create "$V" --verify-tag --title "$V" --notes-file - <<< "$NOTES"
fi
