#!/bin/bash
# Builds KeyboardSwitcher.app — a ready-to-run application bundle.
# No Xcode project needed; just Swift + the command line tools.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

APP_NAME="KeyboardSwitcher"
BUILD_DIR="$ROOT/.build/release"
APP_DIR="$ROOT/dist/$APP_NAME.app"

echo "==> Building Swift binary (release)"
swift build -c release

echo "==> Assembling $APP_NAME.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/$APP_NAME"
cp "$ROOT/Resources/Info.plist" "$APP_DIR/Contents/Info.plist"
cp "$ROOT/Resources/en_words.txt" "$APP_DIR/Contents/Resources/en_words.txt"
cp "$ROOT/Resources/ru_words.txt" "$APP_DIR/Contents/Resources/ru_words.txt"
cp "$ROOT/Resources/exceptions_ru.txt" "$APP_DIR/Contents/Resources/exceptions_ru.txt"
cp "$ROOT/Resources/exceptions_en.txt" "$APP_DIR/Contents/Resources/exceptions_en.txt"
cp "$ROOT/Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"

# This project has no version numbers — the build's identity is the commit it
# came from. Stamp it (plus where the sources live) into Info.plist so the app
# can compare itself against GitHub and rebuild itself in place.
echo "==> Stamping git identity into Info.plist"
GIT_COMMIT="$(git -C "$ROOT" rev-parse HEAD)"
GIT_BRANCH="$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)"
GIT_COUNT="$(git -C "$ROOT" rev-list --count HEAD)"
REMOTE_URL="$(git -C "$ROOT" remote get-url origin 2>/dev/null || echo "")"
# git@github.com:owner/name.git | https://github.com/owner/name.git -> owner/name
REPO_SLUG="$(echo "$REMOTE_URL" | sed -E 's#^git@github\.com:##; s#^https://github\.com/##; s#\.git$##')"

PLIST="$APP_DIR/Contents/Info.plist"
plist_set() {
  /usr/libexec/PlistBuddy -c "Set :$1 $2" "$PLIST" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :$1 string $2" "$PLIST"
}
plist_set GitCommit "$GIT_COMMIT"
plist_set GitBranch "$GIT_BRANCH"
plist_set GitHubRepo "$REPO_SLUG"
plist_set SourceRepoPath "$ROOT"
plist_set CFBundleShortVersionString "${GIT_COUNT}.${GIT_COMMIT:0:7}"
plist_set CFBundleVersion "$GIT_COUNT"

echo "==> Ad-hoc code signing"
codesign --force --deep --sign - "$APP_DIR"

echo "==> Done: $APP_DIR (commit ${GIT_COMMIT:0:7} on $GIT_BRANCH)"
