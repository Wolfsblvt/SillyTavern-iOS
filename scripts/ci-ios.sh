#!/usr/bin/env bash
# Builds the app without signing and runs its unit and UI tests on an iPhone and an iPad simulator.
#
# Runs on macOS with Xcode 26 (the GitHub `macos-26` runner, see .github/workflows/ios.yml).
# Results land in artifacts/test/: the xcresult bundle, the build log and the UI tests' screenshots.
#
# Optional: ST_SERVER_URL=http://127.0.0.1:8011 runs the connected journey against that SillyTavern
# (start a disposable one with testing/fixtures/serve-sillytavern.sh). Without it the UI tests check
# only the connect screen.
set -euo pipefail

cd "$(dirname "$0")/.."
OUT="artifacts/test"
DERIVED="${RUNNER_TEMP:-$(mktemp -d)}/DerivedData"
rm -rf "$OUT/SillyTavern.xcresult" "$OUT/screenshots"
mkdir -p "$OUT"

xcodebuild -version

# The newest available simulator whose name starts with the first matching prefix, on the newest
# iOS runtime that has one. A device family can ship in a runtime of its own.
newest() {
    xcrun simctl list devices available --json | python3 -c '
import itertools, json, sys
data = json.load(sys.stdin)["devices"]
# "...SimRuntime.iOS-27-1", or with a device suffix for a runtime of its own: "...iOS-27-1-iPhone19-1".
def version(runtime):
    parts = runtime.rsplit("iOS-", 1)[-1].split("-")
    return [int(p) for p in itertools.takewhile(str.isdigit, parts)]
runtimes = sorted((r for r in data if "iOS" in r), key=version)
for prefix in sys.argv[1:]:
    for runtime in reversed(runtimes):
        devices = [d for d in data[runtime] if d["name"].startswith(prefix)]
        if devices:
            print(devices[-1]["udid"])
            sys.exit(0)
' "$@"
}
# The iPhone Duo is Wolf's own phone and the layout the app has to get right first.
PHONE="$(newest "iPhone Duo" iPhone)"
PAD="$(newest "iPad Pro 13" iPad)"
if [ -z "$PHONE" ] || [ -z "$PAD" ]; then
    echo "An iPhone and an iPad simulator are needed." >&2
    exit 1
fi
xcrun simctl list devices | grep -E "$PHONE|$PAD"

# Xcode hands TEST_RUNNER_-prefixed variables to the UI tests without the prefix.
export TEST_RUNNER_ST_SERVER_URL="${ST_SERVER_URL:-}"

set +e
xcodebuild test \
    -project SillyTavern.xcodeproj \
    -scheme SillyTavern \
    -destination "id=$PHONE" \
    -destination "id=$PAD" \
    -derivedDataPath "$DERIVED" \
    -resultBundlePath "$OUT/SillyTavern.xcresult" \
    CODE_SIGNING_ALLOWED=NO \
    2>&1 | tee "$OUT/xcodebuild.log"
STATUS=${PIPESTATUS[0]}
set -e

# The UI tests' screenshots, as plain files next to the result bundle.
if [ -d "$OUT/SillyTavern.xcresult" ]; then
    mkdir -p "$OUT/screenshots"
    xcrun xcresulttool export attachments --path "$OUT/SillyTavern.xcresult" --output-path "$OUT/screenshots" \
        || echo "Could not export the screenshots; they are still in the result bundle."
fi
exit "$STATUS"
