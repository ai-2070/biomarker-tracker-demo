#!/usr/bin/env bash
# Builds the online demo into dist/: Biomarker Tracker at the version in
# app-version.txt, with patches/online-demo.patch applied, as a static page.
#
#   bash scripts/build.sh
#   APP_REPO=/path/to/local/biomarker-tracker bash scripts/build.sh   # try a local checkout
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$(tr -d '[:space:]' < app-version.txt)"
APP_REPO="${APP_REPO:-https://github.com/ai-2070/biomarker-tracker.git}"
BUN_VERSION="1.4.5" # the app's packageManager at that version

# Vercel's image and a fresh machine may not have Bun.
if ! command -v bun >/dev/null 2>&1; then
  echo "Installing Bun ${BUN_VERSION}"
  curl -fsSL https://bun.sh/install | bash -s "bun-v${BUN_VERSION}" >/dev/null
  export PATH="$HOME/.bun/bin:$PATH"
fi

echo "Fetching Biomarker Tracker ${VERSION}"
rm -rf app dist
git clone --quiet --depth 1 --branch "$VERSION" "$APP_REPO" app

# Fails, and so stops the deploy, if the app changed where the patch edits it.
echo "Applying the demo patch"
git -C app apply --whitespace=nowarn ../patches/online-demo.patch

echo "Installing the app's dependencies"
(cd app && bun install --frozen-lockfile)

echo "Building the static page"
(cd app/apps/web && VITE_BT_DEMO=1 bun run vite build --outDir ../../../dist --emptyOutDir)

echo "Built the online demo of Biomarker Tracker ${VERSION} into dist/."
