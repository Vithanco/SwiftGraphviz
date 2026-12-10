# The package releases on its own; its version is the tag:
#   just release X.Y.Z   the changelog's unreleased entries get the version, pushed to main for CI to check
#   just publish         once CI has passed: tag and GitHub release

default:
    @just --list

# swift test, then every check CI runs on the repository itself.
test:
    #!/usr/bin/env bash
    set -uo pipefail
    swift test || exit 1
    FAILED=0
    for t in scripts/check-artifacts.sh scripts/*.test.sh; do
        echo "== $t"
        "./$t" || FAILED=1
    done
    exit $FAILED

# Give the unreleased changelog entries VERSION (X.Y.Z) and push them to main, so CI checks the release commit.
release version: _on-origin-main
    ./scripts/release.sh "{{version}}"

# Tag the release on main and make its GitHub release. Each step is skipped once done, so a failed run is simply run again.
publish: _on-origin-main
    ./scripts/publish.sh

_on-origin-main:
    #!/usr/bin/env bash
    set -euo pipefail
    git fetch -q --tags origin
    if [ "$(git branch --show-current)" != main ] || [ -n "$(git status --porcelain)" ] \
        || [ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]; then
        echo "Error: release from a clean main at origin/main — 'git switch main && git pull' first." >&2
        exit 1
    fi
