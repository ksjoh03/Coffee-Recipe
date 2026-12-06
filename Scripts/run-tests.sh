#!/bin/zsh
#
# Runs every test on four phones:
#   iPhone 18 Pro, newest iOS      unit tests and UI tests
#   iPhone SE (3rd generation)     UI tests: the smallest screen
#   iPhone Duo                     UI tests: the foldable, in whatever fold position the
#                                  simulator is in (closed shows the outer screen). There is
#                                  no command to fold it; set it in Simulator first.
#   iPhone 16 Pro, iOS 18.5        unit tests and UI tests: the oldest iOS the app supports
#                                  (18.0) behaves differently, and 18.5 is the oldest installed
# The App Store screenshot test and the speed test are left out; run those on their own.
#
# Usage: Scripts/run-tests.sh
# Other phones: LARGE_PHONE="iPhone 17 Pro" OLD_PHONE="iPhone 16e" OLD_IOS=18.4 Scripts/run-tests.sh
#
set -uo pipefail
cd "$(dirname "$0")/.."

LARGE=${LARGE_PHONE:-"iPhone 18 Pro"}
SMALL=${SMALL_PHONE:-"iPhone SE (3rd generation)"}
FOLDABLE=${FOLDABLE_PHONE:-"iPhone Duo"}
OLD=${OLD_PHONE:-"iPhone 16 Pro"}
OLD_OS=${OLD_IOS:-"18.5"}
RESULTS=$(mktemp -d)
SKIP=(
    -skip-testing:"Coffee RecipeUITests/CoffeeRecipeUITests/testScreenshots"
    -skip-testing:"Coffee RecipeUITests/CoffeeRecipeUITests/testSpeed"
)

# Xcode doesn't come with every phone; make a simulator on the newest iOS if needed.
# $1: phone name, $2: its device type.
ensure_simulator() {
    xcrun simctl list devices available | grep -qF "$1 (" && return 0
    local runtime=$(xcrun simctl list runtimes available \
        | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9]+(-[0-9]+)*$' | tail -1)
    echo "Making a \"$1\" simulator ($runtime)"
    xcrun simctl create "$1" "$2" "$runtime" > /dev/null
}

failed=0

# $1: phone, $2: iOS version, $3: result name, the rest: which tests.
run() {
    local phone=$1 os=$2 name=$3
    shift 3
    echo "\n▶ $name: $phone, iOS $os"
    xcodebuild test \
        -project "Coffee Recipe.xcodeproj" \
        -scheme "Coffee Recipe" \
        -destination "platform=iOS Simulator,name=$phone,OS=$os" \
        -resultBundlePath "$RESULTS/$name.xcresult" \
        "${SKIP[@]}" "$@" \
        -quiet > "$RESULTS/$name.log" 2>&1
    local result=$?
    xcrun xcresulttool get test-results summary --path "$RESULTS/$name.xcresult" 2> /dev/null \
        | python3 -c '
import json, sys
d = json.load(sys.stdin)
print("  %d passed, %d failed, %d skipped" % (d["passedTests"], d["failedTests"], d["skippedTests"]))
for f in d["testFailures"]:
    print("  ✗ %s: %s" % (f.get("testName"), f["failureText"][:300]))
' || echo "  No results; see $RESULTS/$name.log"
    [[ $result -eq 0 ]] || failed=1
}

ensure_simulator "$SMALL" com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation || failed=1
ensure_simulator "$FOLDABLE" com.apple.CoreSimulator.SimDeviceType.iPhone-Duo || failed=1

run "$LARGE" latest "large-phone"
run "$SMALL" latest "small-phone" -only-testing:"Coffee RecipeUITests"
run "$FOLDABLE" latest "foldable" -only-testing:"Coffee RecipeUITests"
if xcrun simctl list devices available | grep -A20 -- "-- iOS $OLD_OS --" | sed '/^-- /{1!q;}' | grep -qF "$OLD ("; then
    run "$OLD" "$OLD_OS" "older-ios"
else
    # Installing an iOS version is a large download, so it's left to you (Xcode > Settings > Components).
    echo "\n✗ older-ios: no \"$OLD\" simulator on iOS $OLD_OS; install that iOS in Xcode, then run again"
    failed=1
fi

echo "\nResults and logs: $RESULTS"
if [[ $failed -eq 0 ]]; then echo "All passed."; else echo "Some tests failed or didn't run."; fi
exit $failed
