#!/usr/bin/env bash
# CHANGELOG.md is where release notes are written: `just release` gives the
# unreleased entries their version, `just publish` puts them on the GitHub release.
set -uo pipefail

REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd)
ROOT=$(mktemp -d) || exit 1
trap 'rm -rf "$ROOT"' EXIT
FAILED=0
fail() { echo "FAIL: $*" >&2; FAILED=1; }

given_changelog() {
    export CHANGELOG_FILE="$ROOT/CHANGELOG.md"
    printf '%s\n' "$@" > "$CHANGELOG_FILE"
}
changelog() { "$REPO_ROOT/scripts/changelog.sh" "$@" 2>"$ROOT/err"; }
expect() { [ "$2" = "$3" ] || fail "$1: expected '$3', got '$2' $(cat "$ROOT/err")"; }

given_changelog "# Changelog" "" "## Unreleased" "" "- Wider." "- Taller." "" "## 1.3.10" "" "- Older."
changelog release 1.3.11 || fail "could not release 1.3.11: $(cat "$ROOT/err")"
expect "a release gives the unreleased entries their version and leaves room for the next" "$(cat "$CHANGELOG_FILE")" \
    "$(printf '%s\n' "# Changelog" "" "## Unreleased" "" "## 1.3.11" "" "- Wider." "- Taller." "" "## 1.3.10" "" "- Older.")"

expect "the notes are the version's entries alone" "$(changelog notes 1.3.11)" "$(printf '%s\n' "- Wider." "- Taller.")"
expect "the notes of the oldest version end with the file" "$(changelog notes 1.3.10)" "- Older."

changelog notes 1.3.1 >/dev/null && fail "gave notes for 1.3.1, which has none, only 1.3.10 and 1.3.11"
grep -q "1.3.1 " "$ROOT/err" || fail "refused without naming the version: $(cat "$ROOT/err")"

cp "$CHANGELOG_FILE" "$ROOT/before"
changelog release 1.3.12 && fail "released 1.3.12 with nothing under Unreleased"
grep -q "Unreleased" "$ROOT/err" || fail "refused without saying where the entries go: $(cat "$ROOT/err")"
cmp -s "$ROOT/before" "$CHANGELOG_FILE" || fail "a refused release changed the changelog"

# The real file has to keep the heading `just release` looks for.
grep -qx "## Unreleased" "$REPO_ROOT/CHANGELOG.md" || fail "CHANGELOG.md has no '## Unreleased' heading"

[ "$FAILED" -eq 0 ] && echo "✓ changelog"
exit "$FAILED"
