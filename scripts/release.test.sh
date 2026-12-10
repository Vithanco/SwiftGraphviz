#!/usr/bin/env bash
# A release is a commit (release.sh), then, once CI has passed on it, a tag and a GitHub
# release (publish.sh). SwiftPM users get whatever the tag names and a tag is not moved
# again, so what can be checked first is checked first, and a run that stopped half-way
# has to pick up where it stopped.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
FAILED=0
pass() { echo "ok   $1"; }
fail() { echo "FAIL $*" >&2; FAILED=1; }
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid

# A GitHub whose CI ended as $CI and that keeps a release's notes in $WORK/released.
mkdir "$TMP/bin"
cat > "$TMP/bin/gh" <<'STUB'
#!/usr/bin/env bash
case "$1 $2" in
    "run list") echo "$CI" ;;
    "release view") [ -f "$WORK/released" ] ;;
    "release create") [ ! -f "$WORK/released" ] && [[ " $* " == *" 0.9.10 "*" --notes-file - "* ]] && cat > "$WORK/released" ;;
    *) exit 1 ;;
esac
STUB
chmod +x "$TMP/bin/gh"
export PATH="$TMP/bin:$PATH"

given_main() { # a clone at origin/main, last released as 0.9.9, with the changelog lines given
    WORK=$(mktemp -d "$TMP/work.XXXXXX"); export WORK CI=success
    git init -q --bare -b main "$WORK/origin.git"
    git init -q -b main "$WORK/clone"
    cd "$WORK/clone" || exit 1
    git remote add origin "$WORK/origin.git"
    mkdir scripts
    cp "$ROOT"/scripts/{changelog,release,publish}.sh scripts/
    printf '%s\n' "$@" > CHANGELOG.md
    git add -A; git commit -q -m "feat: wider"; git tag 0.9.9
    git push -q origin main 0.9.9
}
given_release_commit() { given_main "## Unreleased" "" "## 0.9.10" "" "- Wider." "" "## 0.9.9" "" "- Older."; }
run() { "./scripts/$1" "${@:2}" > "$WORK/log" 2>&1; }
on_origin() { git ls-remote --exit-code --tags origin refs/tags/0.9.10 >/dev/null 2>&1; }
log() { cat "$WORK/log"; }

given_main "## Unreleased" "" "- Wider."
if run release.sh 0.9.10 && [ "$(git show origin/main:CHANGELOG.md)" = "$(printf '%s\n' "## Unreleased" "" "## 0.9.10" "" "- Wider.")" ] \
    && [ "$(git rev-parse HEAD)" = "$(git ls-remote origin refs/heads/main | cut -f1)" ]; then
    pass 'Given unreleased entries, when released, then origin/main carries them under the version'
else fail "release 0.9.10: $(log)"; fi

given_main "## Unreleased" "" "- Wider."
bad=""
for v in 0.9.9 0.9.8 0.10 v0.9.10 ""; do run release.sh "$v" && bad+=" '$v'"; done
if [ -z "$bad" ] && [ -z "$(git status --porcelain)" ]; then
    pass 'Given 0.9.9 is the last tag, when a version not above it or not X.Y.Z is released, then it is refused'
else fail "released$bad; $(git status --porcelain)"; fi

given_release_commit
if run publish.sh && on_origin && [ "$(cat "$WORK/released")" = "- Wider." ]; then
    pass 'Given a release commit, when published, then it is tagged and the GitHub release carries its entries'
else fail "publish: $(log)"; fi
if run publish.sh; then pass 'Given a published release, when published again, then nothing is made twice'
else fail "second publish: $(log)"; fi

for ended in failure ""; do
    given_release_commit; CI=$ended
    if ! run publish.sh && ! on_origin && [ ! -f "$WORK/released" ]; then
        pass "Given CI ended as '$ended' on the release commit, when published, then nothing is made"
    else fail "published with CI '$ended': $(log)"; fi
done

given_main "## Unreleased" "" "- Wider."
if ! run publish.sh && [ "$(git ls-remote --tags origin | wc -l | tr -d ' ')" = 1 ] && grep -q "just release" "$WORK/log"; then
    pass 'Given no version in the changelog, when published, then it refuses and names just release'
else fail "published without a release commit: $(log)"; fi

given_release_commit
git tag -a 0.9.10 -m 0.9.10
if run publish.sh && on_origin && [ -f "$WORK/released" ]; then
    pass 'Given a local tag whose push failed, when published, then it is pushed and released'
else fail "re-run after a failed push: $(log)"; fi

given_release_commit
git tag -a 0.9.10 -m 0.9.10; git commit -q --allow-empty -m later; git push -q origin main
if ! run publish.sh && ! on_origin && grep -q "another commit" "$WORK/log"; then
    pass 'Given a local tag on another commit, when published, then it is refused'
else fail "pushed a tag on another commit: $(log)"; fi

given_release_commit
git remote set-url origin "$WORK/nowhere.git"
if ! run publish.sh && ! git rev-parse -q --verify refs/tags/0.9.10 >/dev/null && [ ! -f "$WORK/released" ]; then
    pass 'Given origin is out of reach, when published, then nothing is made'
else fail "published without origin: $(log)"; fi

exit $FAILED
