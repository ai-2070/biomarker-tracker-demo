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
BUN="$(command -v bun || true)"
if [ -z "$BUN" ] || [ "$("$BUN" --version)" != "$BUN_VERSION" ]; then
  echo "Installing Bun ${BUN_VERSION} (found: ${BUN:+$("$BUN" --version)}${BUN:-none})"
  export BUN_INSTALL="$PWD/.bun"
  curl -fsSL https://bun.sh/install | bash -s "bun-v${BUN_VERSION}" >/dev/null
  BUN="$BUN_INSTALL/bin/bun"
fi
echo "Using Bun $("$BUN" --version)"

# Fails, and so stops the deploy, if the app changed where the patch edits it.
echo "Applying the demo patch"
git -C app apply --whitespace=nowarn ../patches/online-demo.patch

echo "Installing the app's dependencies"
(cd app && "$BUN" install --frozen-lockfile)

echo "Building the static page"
(cd app/apps/web && VITE_BT_DEMO=1 "$BUN" run vite build --outDir ../../../dist --emptyOutDir)

echo "Built the online demo of Biomarker Tracker ${VERSION} into dist/."
