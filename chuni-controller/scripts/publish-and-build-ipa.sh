#!/usr/bin/env bash
#
# Publishes this repo to GitHub and lets the "Release IPA" workflow build the
# unsigned IPA, then downloads the artifact next to this script.
#
# Requires a token in GH_TOKEN with, at minimum:
#   - Contents:      read & write   (push the commit)
#   - Workflows:     read & write   (the repo contains .github/workflows/*)
#   - Actions:       read & write   (dispatch the run, download the artifact)
#   - Administration: read & write  (only if the repo has to be created)
#
# Usage:
#   GH_TOKEN=... ./scripts/publish-and-build-ipa.sh [owner/repo]
#
# The token is never echoed. Nothing is written to disk except the IPA.
#
set -euo pipefail

# This script lives in chuni-controller/scripts; git commands need the repo root.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

: "${GH_TOKEN:?set GH_TOKEN to a GitHub token with Contents, Workflows and Actions write}"
REPO="${1:-}"

GH="${GH:-gh}"
if ! command -v "$GH" >/dev/null 2>&1; then
  echo "error: gh not found. Set GH=/path/to/gh or install the GitHub CLI." >&2
  exit 1
fi

if [[ -z "$REPO" ]]; then
  REPO="$("$GH" api user --jq .login)/chuni-controller"
fi
OWNER="${REPO%%/*}"
NAME="${REPO##*/}"

echo "Target repository: $REPO"

# 1. Create the repository if it does not exist yet.
if ! "$GH" repo view "$REPO" >/dev/null 2>&1; then
  echo "Creating $REPO (private)…"
  "$GH" repo create "$REPO" --private --disable-wiki --description "Chuni Control: Brokenithm-compatible iPad controller plus webcam air input"
fi

# 2. Push the current branch.
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "https://github.com/$REPO.git"
else
  git remote add origin "https://github.com/$REPO.git"
fi
git push -u origin "$BRANCH"

# 3. Kick off the unsigned IPA workflow.
echo "Dispatching Release IPA…"
"$GH" workflow run release-ipa.yml --repo "$REPO" --ref "$BRANCH"

RUN_ID=""
for _ in $(seq 1 30); do
  RUN_ID="$("$GH" run list --repo "$REPO" --workflow release-ipa.yml --limit 1 --json databaseId --jq '.[0].databaseId' 2>/dev/null || true)"
  [[ -n "$RUN_ID" && "$RUN_ID" != "null" ]] && break
  sleep 5
done
[[ -n "$RUN_ID" && "$RUN_ID" != "null" ]] || { echo "error: could not find the workflow run" >&2; exit 1; }

echo "Watching run $RUN_ID…"
"$GH" run watch "$RUN_ID" --repo "$REPO" --exit-status

# 4. Download the artifact and unpack the IPA.
DIST="$ROOT/dist"
rm -rf "$DIST" && mkdir -p "$DIST"
"$GH" run download "$RUN_ID" --repo "$REPO" --dir "$DIST"

IPA="$(find "$DIST" -name '*.ipa' -print -quit)"
[[ -n "$IPA" ]] || { echo "error: the run produced no .ipa" >&2; exit 1; }

echo
echo "IPA: $IPA"
echo "Size: $(du -h "$IPA" | cut -f1)"
echo
echo "Install it with iLoader: select the IPA, sign in with your Apple ID, install to the iPad."
