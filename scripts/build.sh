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

echo "Fetching Biomarker Tracker ${VERSION}"
rm -rf app dist
git clone --quiet --depth 1 --branch "$VERSION" "$APP_REPO" app

# The app's lockfile can only be read by the Bun that wrote it, and hosts ship
# older ones (Vercel's can't read lockfile version 2). Use exactly the version
# in the app's packageManager, installing it when the one here differs.
BUN_VERSION="$(sed -n 's/.*"packageManager": *"bun@\([0-9.]*\)".*/\1/p' app/package.json)"
if [ -z "$BUN_VERSION" ]; then
  echo "No bun@ version in the app's package.json packageManager" >&2
  exit 1
fi
# From npm, which every Node host has, so the same step works on Vercel and on a
# laptop; the package fetches the right binary for the system.
# The package's install.js puts the right binary for this system in place. Newer
# npm versions skip install scripts by default, so it is run here directly.
BUN="$(command -v bun || true)"
FOUND="$([ -n "$BUN" ] && "$BUN" --version || echo none)"
if [ "$FOUND" != "$BUN_VERSION" ]; then
  echo "Installing Bun ${BUN_VERSION} (found: ${FOUND})"
  npm install --silent --no-save --no-audit --no-fund --ignore-scripts --prefix .bun "bun@${BUN_VERSION}"
  (cd .bun/node_modules/bun && node install.js)
  BUN="$PWD/.bun/node_modules/.bin/bun"
fi
USING="$("$BUN" --version)"
if [ "$USING" != "$BUN_VERSION" ]; then
  echo "Needed Bun ${BUN_VERSION}, got ${USING}" >&2
  exit 1
fi
echo "Using Bun ${USING}"

# Fails, and so stops the deploy, if the app changed where the patch edits it.
echo "Applying the demo patch"
git -C app apply --whitespace=nowarn ../patches/online-demo.patch

echo "Installing the app's dependencies"
(cd app && "$BUN" install --frozen-lockfile)

echo "Building the static page"
(cd app/apps/web && VITE_BT_DEMO=1 "$BUN" run vite build --outDir ../../../dist --emptyOutDir)

echo "Built the online demo of Biomarker Tracker ${VERSION} into dist/."
