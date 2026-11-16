#!/usr/bin/env bash
#
# Pushes this repo (branch + v* tag) to an existing GitHub repository using the
# deploy key in ~/.ssh/brokenithm_deploy. Pushing the tag triggers the
# "Release IPA" workflow, which builds the unsigned IPA on a macOS runner.
#
# Usage:
#   ./scripts/push-to-repo.sh git@github.com:owner/repo.git
#   ./scripts/push-to-repo.sh owner/repo
#
set -euo pipefail

# This script lives in chuni-controller/scripts; git commands need the repo root.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

: "${1:?usage: $0 <git@github.com:owner/repo.git | owner/repo>}"
TARGET="$1"
if [[ "$TARGET" != *:* && "$TARGET" != http* ]]; then
  TARGET="git@github-brokenithm:$TARGET.git"
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
TAG="$(git describe --tags --abbrev=0 2>/dev/null || true)"

echo "Remote: $TARGET"
echo "Branch: $BRANCH${TAG:+  Tag: $TAG}"

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$TARGET"
else
  git remote add origin "$TARGET"
fi

git push -u origin "$BRANCH"
if [[ -n "$TAG" ]]; then
  git push origin "$TAG"
fi

SLUG="${TARGET#*:}"
SLUG="${SLUG%.git}"
cat <<EOF

Pushed. The "Release IPA" workflow runs on the branch push and on the v* tag push.

Watch it and download the artifact here:
  https://github.com/$SLUG/actions

Then install the .ipa with iLoader.
EOF
