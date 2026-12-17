#!/usr/bin/env bash
# Builds the app without signing, runs its tests on an iPhone simulator, then launches the
# built app and keeps a screenshot of its first screen.
#
# Runs on macOS with Xcode 26 (the GitHub `macos-26` runner, see .github/workflows/ios.yml).
# Results land in artifacts/test/: the xcresult bundle, the build log and screenshots.
#
# Optional: ST_SERVER_URL=http://127.0.0.1:8011 connects the launched app to that SillyTavern
# before the screenshot, so the screenshot shows the connected app instead of the connect screen.
set -euo pipefail

cd "$(dirname "$0")/.."
OUT="artifacts/test"
DERIVED="${RUNNER_TEMP:-$(mktemp -d)}/DerivedData"
rm -rf "$OUT"
mkdir -p "$OUT"

xcodebuild -version

# The newest available iPhone simulator on the newest installed iOS runtime.
UDID="$(xcrun simctl list devices available --json | python3 -c '
import json, sys
data = json.load(sys.stdin)["devices"]
runtimes = sorted((r for r in data if "iOS" in r), key=lambda r: [int(p) for p in r.rsplit("iOS-", 1)[-1].split("-")])
for runtime in reversed(runtimes):
    phones = [d for d in data[runtime] if d["name"].startswith("iPhone")]
    if phones:
        print(phones[-1]["udid"])
        break
')"
if [ -z "$UDID" ]; then
    echo "No iPhone simulator is available." >&2
    exit 1
fi
echo "Simulator: $(xcrun simctl list devices | grep "$UDID")"

xcodebuild test \
    -project SillyTavern.xcodeproj \
    -scheme SillyTavern \
    -destination "id=$UDID" \
    -derivedDataPath "$DERIVED" \
    -resultBundlePath "$OUT/SillyTavern.xcresult" \
    CODE_SIGNING_ALLOWED=NO \
    2>&1 | tee "$OUT/xcodebuild.log"

APP="$(find "$DERIVED/Build/Products" -maxdepth 2 -path '*-iphonesimulator/SillyTavern.app' | head -n 1)"
if [ -z "$APP" ]; then
    echo "The built app was not found." >&2
    exit 1
fi

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl install "$UDID" "$APP"
LAUNCH_ARGS=()
if [ -n "${ST_SERVER_URL:-}" ]; then
    LAUNCH_ARGS=(-STServerURL "$ST_SERVER_URL")
fi
# The guarded expansion keeps macOS's bash 3.2 happy with an empty array under `set -u`.
xcrun simctl launch "$UDID" com.wolfsblvt.sillytavern ${LAUNCH_ARGS[@]+"${LAUNCH_ARGS[@]}"}
sleep "${SCREENSHOT_DELAY:-12}"
xcrun simctl io "$UDID" screenshot "$OUT/launch.png"
echo "Screenshot: $OUT/launch.png"
