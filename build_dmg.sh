#!/usr/bin/env bash
#
# build_dmg.sh — NEXUS DESKTOP — Tahoe Edition
#
# Builds NEXUS.app (Release, Intel x86_64, macOS 10.13+) and packages it as
# NEXUS-TAHOE-EDITION.dmg. Must be run on a Mac with Xcode installed.
#
# Usage:  ./build_dmg.sh            # clean Release build + DMG
#         ./build_dmg.sh --no-clean # reuse previous build products
#
set -euo pipefail

APP_NAME="NEXUS"
PROJECT="NEXUS.xcodeproj"
SCHEME="NEXUS"
CONFIGURATION="Release"
DEPLOYMENT_TARGET="10.13"
ARCH="x86_64"
VOLUME_NAME="NEXUS Tahoe Edition"
DMG_NAME="NEXUS-TAHOE-EDITION.dmg"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${ROOT_DIR}/build"
DERIVED_DATA="${BUILD_DIR}/DerivedData"
STAGING_DIR="${BUILD_DIR}/dmg-staging"
DIST_DIR="${ROOT_DIR}/dist"
DMG_PATH="${DIST_DIR}/${DMG_NAME}"

CLEAN=1
for arg in "$@"; do
  case "$arg" in
    --no-clean) CLEAN=0 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

step() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
fail() { printf '\033[1;31mError:\033[0m %s\n' "$*" >&2; exit 1; }

cd "$ROOT_DIR"

# 1–2. Required tools and Xcode -------------------------------------------------
step "Checking build tools"
[[ "$(uname -s)" == "Darwin" ]] || fail "This script must run on macOS (found $(uname -s))."
for tool in xcodebuild xcrun hdiutil ditto lipo /usr/libexec/PlistBuddy; do
  command -v "$tool" >/dev/null 2>&1 || [[ -x "$tool" ]] || fail "Required tool not found: $tool"
done
xcodebuild -version >/dev/null 2>&1 || fail "Xcode is not available. Install Xcode and run: sudo xcode-select -s /Applications/Xcode.app"
xcodebuild -version | sed 's/^/    /'
echo "    macOS $(sw_vers -productVersion)"

# 3. Project files --------------------------------------------------------------
step "Checking project files"
[[ -f "${PROJECT}/project.pbxproj" ]] || fail "Missing ${PROJECT}/project.pbxproj"
[[ -f "NEXUS/Info.plist" ]] || fail "Missing NEXUS/Info.plist"
ls NEXUS/*.swift >/dev/null 2>&1 || fail "No Swift sources found in NEXUS/"
echo "    $(ls NEXUS/*.swift | wc -l | tr -d ' ') Swift source files"

# 4. Clean ----------------------------------------------------------------------
if [[ $CLEAN -eq 1 ]]; then
  step "Cleaning previous build artifacts"
  rm -rf "$BUILD_DIR" "$DMG_PATH"
fi
mkdir -p "$BUILD_DIR" "$DIST_DIR"

# 5–8. Release build (x86_64, 10.13, optimized) -------------------------------
step "Building ${APP_NAME}.app (${CONFIGURATION}, ${ARCH}, macOS ${DEPLOYMENT_TARGET}+)"
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -derivedDataPath "$DERIVED_DATA" \
  -destination "generic/platform=macOS" \
  ARCHS="$ARCH" \
  ONLY_ACTIVE_ARCH=NO \
  MACOSX_DEPLOYMENT_TARGET="$DEPLOYMENT_TARGET" \
  SWIFT_OPTIMIZATION_LEVEL="-O" \
  SWIFT_COMPILATION_MODE="wholemodule" \
  DEAD_CODE_STRIPPING=YES \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_REQUIRED=NO \
  build 2>&1 | tee "${BUILD_DIR}/xcodebuild.log" | { command -v xcpretty >/dev/null 2>&1 && xcpretty || cat; }

APP_PATH="${DERIVED_DATA}/Build/Products/${CONFIGURATION}/${APP_NAME}.app"
[[ -d "$APP_PATH" ]] || fail "Build finished but ${APP_PATH} was not found."

step "Verifying the app bundle"
BINARY="${APP_PATH}/Contents/MacOS/${APP_NAME}"
ARCHS_FOUND="$(lipo -archs "$BINARY")"
echo "    Architectures:        ${ARCHS_FOUND}"
[[ "$ARCHS_FOUND" == *"$ARCH"* ]] || fail "Binary does not contain ${ARCH}."
MIN_OS="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "${APP_PATH}/Contents/Info.plist")"
echo "    LSMinimumSystemVersion: ${MIN_OS}"
[[ "$MIN_OS" == "$DEPLOYMENT_TARGET" ]] || fail "Minimum macOS is ${MIN_OS}, expected ${DEPLOYMENT_TARGET}."
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${APP_PATH}/Contents/Info.plist")"
echo "    Version:              ${VERSION}"
# On macOS < 10.14.4 the Swift runtime is not part of the OS, so it must be
# embedded in the app. Warn loudly if it is missing.
if ls "${APP_PATH}/Contents/Frameworks/"libswiftCore.dylib >/dev/null 2>&1; then
  echo "    Swift runtime:        embedded (required for High Sierra)"
else
  echo "    WARNING: libswiftCore.dylib is not embedded; the app will not launch on macOS 10.13." >&2
fi
codesign --verify --deep "$APP_PATH" 2>/dev/null && echo "    Code signature:       valid (ad-hoc)" || echo "    Code signature:       not verified"

# 9–11. Staging -----------------------------------------------------------------
step "Preparing DMG contents"
rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR"
ditto "$APP_PATH" "${STAGING_DIR}/${APP_NAME}.app"
ln -s /Applications "${STAGING_DIR}/Applications" || echo "    (Applications shortcut not created)"

# 12. Create DMG ----------------------------------------------------------------
step "Creating ${DMG_NAME}"
rm -f "$DMG_PATH"
# UDZO (zlib) images open on every macOS version, including High Sierra.
hdiutil create \
  -volname "$VOLUME_NAME" \
  -srcfolder "$STAGING_DIR" \
  -fs HFS+ \
  -format UDZO \
  -imagekey zlib-level=9 \
  -ov \
  "$DMG_PATH" >/dev/null

# 13. Verify --------------------------------------------------------------------
step "Verifying ${DMG_NAME}"
hdiutil verify "$DMG_PATH" >/dev/null || fail "hdiutil verify failed."
SIZE="$(du -h "$DMG_PATH" | cut -f1)"
SHA="$(shasum -a 256 "$DMG_PATH" | cut -d' ' -f1)"
echo "    Size:    ${SIZE}"
echo "    SHA-256: ${SHA}"

# 14. Output path ---------------------------------------------------------------
step "Done"
echo "    ${DMG_PATH}"
