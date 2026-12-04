#!/bin/bash
# Refreshes the profile README sections and assets/profile-stats.json with a token that can read
# private repositories (the signed-in `gh` account), then commits and pushes only if something
# changed. Run hourly by the launchd job com.vaporjawn.profile-stats (see docs/profile-stats-job.md).
set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO"
[ "$(git branch --show-current)" = "main" ] || { echo "not on main"; exit 1; }
git pull --ff-only --quiet
TOKEN="$(gh auth token)"
# A failing unrelated section (Steam, Last.fm) exits non-zero; the sections that did succeed still
# wrote their files, so carry on and publish them.
LINES_GITHUB_TOKEN="$TOKEN" GITHUB_TOKEN="$TOKEN" nice -n 19 node scripts/update-readme.mjs || echo "update-readme reported failures (see above)"
if [ -z "$(git status --porcelain -- README.md assets/)" ]; then
  echo "Nothing changed."
  exit 0
fi
git add -- README.md assets/
git -c commit.gpgsign=false commit --quiet -m "Update README sections and profile stats"
git push --quiet origin HEAD:main
echo "Pushed."
