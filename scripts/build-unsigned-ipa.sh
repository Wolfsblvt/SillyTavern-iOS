#!/usr/bin/env bash
# Builds the Release app for devices without signing and packs it as an unsigned IPA.
#
# The Wolf Ops first-party signing lane fetches this IPA from the workflow's `sillytavern-unsigned`
# artifact, signs it for Wolf's registered devices and publishes it to his install page
# (docs/DEVELOPMENT.md, Device builds). Nothing here signs anything or holds a secret.
#
#   BUILD_NUMBER  the build number (CFBundleVersion); each signed build must be newer than the last.
#                 Default: 1. The workflow uses its run number.
set -euo pipefail

cd "$(dirname "$0")/.."
OUT="artifacts/ipa"
DERIVED="${RUNNER_TEMP:-$(mktemp -d)}/DeviceDerivedData"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
rm -rf "$OUT"
mkdir -p "$OUT"

xcodebuild -version
xcodebuild build -quiet \
    -project SillyTavern.xcodeproj \
    -scheme SillyTavern \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -derivedDataPath "$DERIVED" \
    CODE_SIGNING_ALLOWED=NO \
    "CURRENT_PROJECT_VERSION=$BUILD_NUMBER" \
    2>&1 | tee "$OUT/build.log"

APP="$DERIVED/Build/Products/Release-iphoneos/SillyTavern.app"
plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$2"; }

# What the signer and TestFlight expect of this build: the one app with no extensions, the pinned
# bundle ID, the build number, a privacy manifest declaring no tracking, and the export answer.
test "$(plist CFBundleIdentifier "$APP/Info.plist")" = com.wolfsblvt.sillytavern
test "$(plist CFBundleVersion "$APP/Info.plist")" = "$BUILD_NUMBER"
test ! -d "$APP/PlugIns"
test -s "$APP/companion.js"
test -s "$APP/companion.css"
plutil -lint "$APP/PrivacyInfo.xcprivacy"
test "$(plist NSPrivacyTracking "$APP/PrivacyInfo.xcprivacy")" = false
test "$(plist ITSAppUsesNonExemptEncryption "$APP/Info.plist")" = false

STAGE="$(mktemp -d)"
mkdir -p "$STAGE/Payload"
cp -R "$APP" "$STAGE/Payload/"
(cd "$STAGE" && zip --quiet --recurse-paths -X "$OLDPWD/$OUT/SillyTavern-unsigned.ipa" Payload)
rm -rf "$STAGE"

VERSION="$(plist CFBundleShortVersionString "$APP/Info.plist")"
DIGEST="$(shasum -a 256 "$OUT/SillyTavern-unsigned.ipa" | cut -d ' ' -f 1)"
echo "SillyTavern-unsigned.ipa  version $VERSION  build $BUILD_NUMBER  sha256 $DIGEST"
if [ -n "${GITHUB_OUTPUT:-}" ]; then
    { echo "sha256=$DIGEST"; echo "version=$VERSION"; } >> "$GITHUB_OUTPUT"
fi
