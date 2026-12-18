#!/usr/bin/env bash
#
# Freedium Android release script.
#
# Builds reproducible per-ABI split APKs (and a universal APK) inside the
# canonical `/var/tmp/com.bir.freedium` directory matching the F-Droid recipe,
# then creates/updates the GitHub release and uploads every APK as a release
# asset.
#
# Usage:
#   ./scripts/release.sh            # auto version from pubspec.yaml
#   ./scripts/release.sh v1.3.2     # explicit tag/version
#
# Prerequisites:
#   - Flutter SDK on PATH (or at /home/bir/Android/flutter/bin/flutter),
#     matching the version pinned in .flutter-version
#   - GitHub CLI (gh) authenticated
#   - android/key.properties with a valid signing config
#   - git branch and tag pushed before creating the release
#
# Requires network to publish to GitHub.

set -euo pipefail

# ── Config ──────────────────────────────────────────────────────────────────
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

if ! command -v flutter >/dev/null 2>&1; then
  if [[ -x "/home/bir/Android/flutter/bin/flutter" ]]; then
    export PATH="/home/bir/Android/flutter/bin:$PATH"
  fi
fi

VERSION_TAG="${1:-}"
if [[ -z "$VERSION_TAG" ]]; then
  VERSION_TAG="v$(grep '^version:' pubspec.yaml | sed 's/^version: *//' | cut -d'+' -f1)"
fi

DIST_DIR="$REPO_ROOT/release-apks"
NOTES_FILE="$REPO_ROOT/RELEASE_NOTES.md"
BUILD_WORKSPACE="/var/tmp/com.bir.freedium"

# ── Preflight ───────────────────────────────────────────────────────────────
command -v flutter >/dev/null 2>&1 || { echo "ERROR: flutter not found on PATH" >&2; exit 1; }
command -v gh >/dev/null 2>&1 || { echo "ERROR: gh (GitHub CLI) not found on PATH" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "ERROR: gh is not authenticated" >&2; exit 1; }
[[ -d "$REPO_ROOT/android" ]] || { echo "ERROR: android/ directory missing" >&2; exit 1; }
[[ -f "$REPO_ROOT/android/key.properties" ]] || { echo "ERROR: android/key.properties missing" >&2; exit 1; }

# F-Droid rebuilds from source with the version pinned in .flutter-version and
# compares the result against these release APKs. A different local SDK changes
# libflutter.so / libapp.so and fails verification, so refuse to build.
PINNED_FLUTTER_VERSION="$(tr -d '[:space:]' < "$REPO_ROOT/.flutter-version" 2>/dev/null || true)"
[[ -n "$PINNED_FLUTTER_VERSION" ]] || { echo "ERROR: .flutter-version is missing or empty" >&2; exit 1; }
INSTALLED_FLUTTER_VERSION="$(flutter --version --machine | sed -n 's/.*"frameworkVersion": *"\([^"]*\)".*/\1/p' | head -n1)"
if [[ "$INSTALLED_FLUTTER_VERSION" != "$PINNED_FLUTTER_VERSION" ]]; then
  echo "ERROR: Flutter $INSTALLED_FLUTTER_VERSION is on PATH, but .flutter-version pins $PINNED_FLUTTER_VERSION." >&2
  echo "       Switch to the pinned Flutter or update .flutter-version before releasing." >&2
  exit 1
fi

# ── Prepare canonical build workspace (matches F-Droid recipe) ──────────────
cleanup() {
  rm -rf "$BUILD_WORKSPACE"
}
trap cleanup EXIT

rm -rf "$BUILD_WORKSPACE"
mkdir -p "$BUILD_WORKSPACE"

git -C "$REPO_ROOT" archive HEAD | tar -x -C "$BUILD_WORKSPACE"
rm -rf "$BUILD_WORKSPACE/linux"
cp "$REPO_ROOT/android/key.properties" "$BUILD_WORKSPACE/android/key.properties"
if [[ -f "$REPO_ROOT/android/local.properties" ]]; then
  cp "$REPO_ROOT/android/local.properties" "$BUILD_WORKSPACE/android/local.properties"
fi

# ── Build APKs inside canonical path ────────────────────────────────────────
pushd "$BUILD_WORKSPACE" >/dev/null
export PUB_CACHE="$BUILD_WORKSPACE/.pub-cache"
flutter config --no-analytics
flutter pub get --enforce-lockfile

echo "==> Building per-ABI split APKs ($VERSION_TAG)"
flutter build apk --release --split-per-abi --target-platform=android-arm
flutter build apk --release --split-per-abi --target-platform=android-arm64
flutter build apk --release --split-per-abi --target-platform=android-x64

echo "==> Building universal APK ($VERSION_TAG)"
flutter build apk --release
popd >/dev/null

# ── Collect artifacts ───────────────────────────────────────────────────────
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

cp "$BUILD_WORKSPACE/build/app/outputs/flutter-apk/app-release.apk" \
   "$DIST_DIR/Freedium-$VERSION_TAG-universal.apk"
cp "$BUILD_WORKSPACE/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk" \
   "$DIST_DIR/Freedium-$VERSION_TAG-arm64-v8a.apk"
cp "$BUILD_WORKSPACE/build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk" \
   "$DIST_DIR/Freedium-$VERSION_TAG-armeabi-v7a.apk"
cp "$BUILD_WORKSPACE/build/app/outputs/flutter-apk/app-x86_64-release.apk" \
   "$DIST_DIR/Freedium-$VERSION_TAG-x86_64.apk"

echo "==> APKs prepared:"
ls -lh "$DIST_DIR"

# The dependency graph can be clean while a transitive SDK is not, so the built
# universal APK is checked as well before anything is uploaded.
"$REPO_ROOT/scripts/check_foss.sh" "$DIST_DIR/Freedium-$VERSION_TAG-universal.apk"

# ── Publish to GitHub ───────────────────────────────────────────────────────
if gh release view "$VERSION_TAG" >/dev/null 2>&1; then
  echo "==> Uploading APKs to existing release '$VERSION_TAG'"
  gh release upload "$VERSION_TAG" "$DIST_DIR"/*.apk --clobber
else
  echo "==> Creating release '$VERSION_TAG'"
  NOTES_ARG=()
  if [[ -f "$NOTES_FILE" ]]; then
    NOTES_ARG=(--notes-file "$NOTES_FILE")
  fi
  gh release create "$VERSION_TAG" \
    --title "$VERSION_TAG" \
    "${NOTES_ARG[@]}" \
    "$DIST_DIR"/*.apk
fi

echo
echo "==> Done. Release: https://github.com/birmehto/Freedium/releases/tag/$VERSION_TAG"
