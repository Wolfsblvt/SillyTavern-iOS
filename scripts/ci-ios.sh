#!/usr/bin/env bash
# Builds the app without signing and runs its unit and UI tests on an iPhone and an iPad simulator.
#
# Runs on macOS with Xcode 27 (the GitHub `xcode-27` runner, see .github/workflows/ios.yml).
# Results land in artifacts/test/: the xcresult bundle, the logs and the UI tests' screenshots.
#
# Optional: ST_SERVER_URL=http://127.0.0.1:8011 runs the connected journey against that SillyTavern
# (start a disposable one with testing/fixtures/serve-sillytavern.sh). Without it the UI tests check
# only the connect screen.
set -euo pipefail

cd "$(dirname "$0")/.."
OUT="artifacts/test"
DERIVED="${RUNNER_TEMP:-$(mktemp -d)}/DerivedData"
rm -rf "$OUT"/*.xcresult "$OUT/screenshots"
mkdir -p "$OUT"

step() { echo "::notice::$(date -u +%H:%M:%S) $*"; }
# Runs a command for at most $1 seconds, so a stuck simulator fails the step with its log instead of
# running into the job's timeout, which keeps neither the log nor the results.
limited() { local seconds="$1"; shift; perl -e 'alarm shift @ARGV; exec @ARGV' "$seconds" "$@"; }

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

step "Building for testing"
set +e
limited 900 xcodebuild build-for-testing -quiet \
    -project SillyTavern.xcodeproj \
    -scheme SillyTavern \
    -destination "generic/platform=iOS Simulator" \
    -derivedDataPath "$DERIVED" \
    CODE_SIGNING_ALLOWED=NO \
    > "$OUT/build.log" 2>&1
STATUS=$?
set -e
if [ "$STATUS" -ne 0 ]; then
    grep -E "error:|BUILD FAILED" "$OUT/build.log" || tail -n 50 "$OUT/build.log"
    exit "$STATUS"
fi

# Booting first keeps a slow or stuck simulator apart from the tests.
for device in "$PHONE" "$PAD"; do
    step "Booting $device"
    xcrun simctl boot "$device" 2>/dev/null || true
    limited 600 xcrun simctl bootstatus "$device" -b
done

# Xcode hands TEST_RUNNER_-prefixed variables to the UI tests without the prefix.
export TEST_RUNNER_ST_SERVER_URL="${ST_SERVER_URL:-}"

# One device at a time: with several destinations xcodebuild holds back all test output until every
# device is done, so a hang on one shows nothing. Each device gets its own time limit and result bundle.
test_on() {
    local name="$1" device="$2" seconds="$3"
    step "Testing on the $name"
    set +e
    limited "$seconds" xcodebuild test-without-building \
        -project SillyTavern.xcodeproj \
        -scheme SillyTavern \
        -destination "id=$device" \
        -derivedDataPath "$DERIVED" \
        -resultBundlePath "$OUT/$name.xcresult" \
        -parallel-testing-enabled NO \
        -test-timeouts-enabled YES \
        -default-test-execution-time-allowance 300 \
        -maximum-test-execution-time-allowance 600 \
        2>&1 | tee "$OUT/xcodebuild-$name.log"
    local status=${PIPESTATUS[0]}
    set -e
    step "Tests on the $name finished with status $status"

    # The UI tests' screenshots, as plain files next to the result bundle.
    if [ -f "$OUT/$name.xcresult/Info.plist" ]; then
        mkdir -p "$OUT/screenshots/$name"
        xcrun xcresulttool export attachments --path "$OUT/$name.xcresult" --output-path "$OUT/screenshots/$name" \
            || echo "Could not export the $name screenshots; they are still in the result bundle."
    fi
    return "$status"
}

STATUS=0
test_on phone "$PHONE" 1200 || STATUS=$?
test_on pad "$PAD" 900 || STATUS=$?
exit "$STATUS"