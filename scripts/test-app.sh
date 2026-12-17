#!/bin/bash
# Run from a checkout with Xcode and XcodeGen installed. No camera or signing account required.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
  macOS)
    scheme=GM1SyncMac
    destination=platform=macOS
    flags=(CODE_SIGNING_ALLOWED=NO)
    ;;
  iOS)
    scheme=GM1Sync
    # Simulator names and runtime versions vary across Xcode images.
    device=$(xcrun simctl list -j | python3 -c '
import json, sys
inventory = json.load(sys.stdin)
runtimes = [r for r in inventory["runtimes"] if r["isAvailable"] and r["platform"] == "iOS"]
for runtime in sorted(runtimes, key=lambda r: tuple(map(int, r["version"].split("."))), reverse=True):
    for device in inventory["devices"].get(runtime["identifier"], []):
        if device["isAvailable"] and "SimDeviceType.iPhone-" in device["deviceTypeIdentifier"]:
            print(device["udid"])
            sys.exit(0)
sys.exit("No available iPhone simulator. Install an iOS runtime and create an iPhone simulator.")
')
    xcrun simctl bootstatus "$device" -b
    destination="platform=iOS Simulator,id=$device"
    # Explicit demo flows only. The physical-camera test requires a real GM1S.
    flags=(-only-testing:LumixProbeTests
           -only-testing:LumixProbeUITests/LumixProbeUITests/testCameraDeletionRequiresConfirmationAndRefreshesTheCard
           -only-testing:LumixProbeUITests/LumixProbeUITests/testRemoteMeteringPhotoStyleAndFocusAssist)
    ;;
  *) echo "Usage: $0 iOS|macOS" >&2; exit 2 ;;
esac
xcodegen generate
xcodebuild -project LumixProbe.xcodeproj -scheme "$scheme" -destination "$destination" \
    -derivedDataPath "${DERIVED_DATA_PATH:-$PWD/DerivedData$1}" \
    -parallel-testing-enabled NO "${flags[@]}" test
