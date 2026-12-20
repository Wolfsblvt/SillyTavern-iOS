#!/usr/bin/env bash
# Builds the app without signing and runs its unit and UI tests on an iPhone or an iPad simulator.
#
# Usage: scripts/ci-ios.sh [phone|pad]   (both, one after the other, without an argument)
#
# Runs on macOS with Xcode 27 (the GitHub `xcode-27` runner, see .github/workflows/ios.yml).
# Results land in artifacts/test/: the xcresult bundle, the logs and the UI tests' screenshots.
#
# Optional: ST_SERVER_URL=http://127.0.0.1:8011 runs the connected journey against that SillyTavern
# (start a disposable one with testing/fixtures/serve-sillytavern.sh). Without it the UI tests check
# only the connect screen. ST_OLD_SERVER_URL is the same for a release that is too old for the app.
set -euo pipefail

cd "$(dirname "$0")/.."
OUT="artifacts/test"
DERIVED="${RUNNER_TEMP:-$(mktemp -d)}/DerivedData"
rm -rf "$OUT"/*.xcresult "$OUT/screenshots"
mkdir -p "$OUT"

FAMILIES=("$@")
[ "$#" -gt 0 ] || FAMILIES=(phone pad)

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
device_for() {
    case "$1" in
        phone) newest "iPhone Duo" iPhone ;;
        pad) newest "iPad Pro 13" iPad ;;
        *) echo "Unknown device family: $1" >&2; return 1 ;;
    esac
}
for family in "${FAMILIES[@]}"; do
    device="$(device_for "$family")"
    [ -n "$device" ] || { echo "No $family simulator is available." >&2; exit 1; }
    xcrun simctl list devices | grep "$device"
done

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

# Services that take the processor from the app and do nothing for the tests. Logging (diagnosticd) alone used more
# than the app did. Only on a CI machine, which is thrown away afterwards; never on somebody's Mac.
quiet_host() {
    [ -n "${CI:-}" ] || return 0
    step "Turning off logging and Spotlight on this CI machine"
    sudo -n mdutil -a -i off > /dev/null || true
    sudo -n launchctl bootout system/com.apple.diagnosticd || true
}
quiet_simulator() {
    [ -n "${CI:-}" ] || return 0
    xcrun simctl spawn "$1" launchctl bootout system/com.apple.diagnosticd || true
    step "Logging services still running: $(pgrep -x diagnosticd | wc -l | tr -d ' ')"
}

# The first start of an app takes longest, and XCTest gives up on a start after a minute.
warm_up() {
    step "Starting the app once before the tests"
    limited 180 xcrun simctl install "$1" "$DERIVED/Build/Products/Debug-iphonesimulator/SillyTavern.app" || return 0
    limited 180 xcrun simctl launch "$1" com.wolfsblvt.sillytavern || return 0
    sleep 20
    xcrun simctl terminate "$1" com.wolfsblvt.sillytavern || true
}

# Booting first keeps a slow or stuck simulator apart from the tests.
boot() {
    step "Booting $1"
    xcrun simctl boot "$1" 2>/dev/null || true
    limited 600 xcrun simctl bootstatus "$1" -b
}

# A freshly booted simulator renders every widget and wallpaper and analyses media first. That took the
# runner's load to 600, where opening a chat timed out. Waits until the load is ordinary, 12 minutes at most.
settle() {
    local cores limit load
    cores="$(sysctl -n hw.ncpu)"
    limit=$((cores * 5))
    for _ in $(seq 1 72); do
        load="$(sysctl -n vm.loadavg | awk '{ print int($2) }')"
        [ "$load" -ge "$limit" ] || break
        sleep 10
    done
    step "Load $load on $cores cores, testing starts (waits for less than $limit)"
}

# Xcode hands TEST_RUNNER_-prefixed variables to the UI tests without the prefix.
export TEST_RUNNER_ST_SERVER_URL="${ST_SERVER_URL:-}"
export TEST_RUNNER_ST_OLD_SERVER_URL="${ST_OLD_SERVER_URL:-}"

# What keeps the machine busy, every 15 seconds. A test that ran out of time may have met a slow runner
# or a busy app, and its own log can't tell them apart.
record_load() {
    while true; do
        echo "$(date -u +%H:%M:%S) load $(sysctl -n vm.loadavg)"
        ps -Aro %cpu,comm | sed -n 2,6p | awk '{ cpu = $1; $1 = ""; n = split($0, path, "/"); printf "    %5s%% %s\n", cpu, path[n] }'
        sleep 15
    done > "$1" 2>&1
}

# After a failure: the recorded load, and where the app's main thread was when Xcode stopped a hung test.
explain_slowness() {
    local name="$1" dump
    echo "::group::What kept the machine busy on the $name"
    cat "$OUT/load-$name.log" || true
    echo "::endgroup::"
    # Xcode names the report "…-Spindump…" and keeps it with the attachments.
    grep -rlE "^(Duration|Steps|Process):" "$OUT/screenshots/$name" --include="*.txt" 2>/dev/null | head -n 2 | while read -r dump; do
        echo "::group::The hang report $(basename "$dump")"
        sed -n '1,/^$/p' "$dump" | head -n 25
        # The app's own threads, or else which processes the report has.
        awk '/^Process: /{ app = ($0 ~ /SillyTavern/ && $0 !~ /UITests/) } app' "$dump" | head -n 200 | grep . \
            || grep -E "^Process: " "$dump" | head -n 40
        echo "::endgroup::"
    done || true
}

# Why the app ended, from the crash reports Xcode keeps with the attachments.
explain_crash() {
    local name="$1" report
    find "$OUT/screenshots/$name" -name "*.ips" 2>/dev/null | head -n 3 | while read -r report; do
        echo "::group::The crash report $(basename "$report")"
        python3 - "$report" <<'PY' || head -c 4000 "$report"
import json, sys
# The first line is a header of its own, the report follows.
report = json.loads(open(sys.argv[1], encoding="utf-8").read().split("\n", 1)[1])
images = report.get("usedImages", [])
def show(title, frames):
    print(title)
    for frame in frames[:30]:
        index = frame.get("imageIndex", -1)
        image = images[index].get("name", "?") if 0 <= index < len(images) else "?"
        print(f"    {image}  {frame.get('symbol', '?')}")
print(report.get("procName"), report.get("captureTime"))
for key in ("exception", "termination", "asi"):
    if key in report: print(f"{key}: {json.dumps(report[key])[:1500]}")
if report.get("lastExceptionBacktrace"): show("Exception thrown at:", report["lastExceptionBacktrace"])
threads, faulting = report.get("threads", []), report.get("faultingThread")
if faulting is not None and faulting < len(threads):
    show(f"Thread {faulting} ({threads[faulting].get('queue', 'no queue')}):", threads[faulting].get("frames", []))
PY
        echo "::endgroup::"
    done || true
}

# Neither XCTest nor simctl can fold or turn the iPhone Duo. The UI tests ask this helper on the Mac to do it.
POSE_PORT=8141
export TEST_RUNNER_ST_POSE_URL=""
start_pose_helper() {
    xcrun simctl list devices | grep "$1" | grep -q "iPhone Duo" || return 0
    python3 testing/simulator/pose.py "$1" "$POSE_PORT" > "$OUT/pose.log" 2>&1 &
    POSE_HELPER=$!
    for _ in $(seq 1 60); do
        if grep -q "can be folded" "$OUT/pose.log"; then
            export TEST_RUNNER_ST_POSE_URL="http://127.0.0.1:$POSE_PORT"
            step "The tests can fold and turn the iPhone Duo"
            return 0
        fi
        kill -0 "$POSE_HELPER" 2>/dev/null || break
        sleep 1
    done
    echo "::warning::The iPhone Duo can't be folded or turned, so the tests that need it are skipped."
    cat "$OUT/pose.log"
}
stop_pose_helper() {
    [ -z "${POSE_HELPER:-}" ] || kill "$POSE_HELPER" 2>/dev/null || true
    POSE_HELPER=""
    export TEST_RUNNER_ST_POSE_URL=""
}

# One device at a time: with several destinations xcodebuild holds back all test output until every
# device is done, so a hang on one shows nothing. Each device gets its own time limit and result bundle.
test_on() {
    local name="$1" device="$2" seconds="$3"
    step "Testing on the $name"
    record_load "$OUT/load-$name.log" &
    local recorder=$!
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
    kill "$recorder" 2>/dev/null
    set -e
    step "Tests on the $name finished with status $status, highest load $(awk '/ load /{ if ($4 + 0 > max) max = $4 + 0 } END { print max + 0 }' "$OUT/load-$name.log")"
    if [ "$status" -ne 0 ] && [ -f "$OUT/sillytavern.log" ]; then
        echo "::group::The test SillyTavern's last messages"
        tail -n 60 "$OUT/sillytavern.log"
        echo "::endgroup::"
    fi

    # The UI tests' screenshots, as plain files next to the result bundle.
    if [ -f "$OUT/$name.xcresult/Info.plist" ]; then
        mkdir -p "$OUT/screenshots/$name"
        xcrun xcresulttool export attachments --path "$OUT/$name.xcresult" --output-path "$OUT/screenshots/$name" \
            || echo "Could not export the $name screenshots; they are still in the result bundle."
    fi
    if [ "$status" -ne 0 ]; then
        explain_crash "$name"
        explain_slowness "$name"
    fi
    return "$status"
}

STATUS=0
quiet_host
for family in "${FAMILIES[@]}"; do
    device="$(device_for "$family")"
    boot "$device"
    quiet_simulator "$device"
    settle
    warm_up "$device"
    start_pose_helper "$device"
    test_on "$family" "$device" 1800 || STATUS=$?
    stop_pose_helper
    xcrun simctl shutdown "$device" || true
done
exit "$STATUS"
