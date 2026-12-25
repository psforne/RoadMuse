#!/bin/bash
# Build and run on an installed iPhone simulator, leaving system developer settings unchanged.
set -euo pipefail
cd "$(dirname "$0")/.."
if ! xcrun --sdk iphonesimulator --show-sdk-path >/dev/null 2>&1 && [[ -d /Applications/Xcode.app/Contents/Developer ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
if ! xcrun --sdk iphonesimulator --show-sdk-path >/dev/null 2>&1; then
    echo '未找到 iOS 模拟器 SDK。请安装并首次打开完整版 Xcode，再运行本文件。'
    exit 2
fi
udid=$(xcrun simctl list devices available --json | python3 -c '
import json, re, sys
matches = []
for runtime, group in json.load(sys.stdin)["devices"].items():
    version = re.search(r"\.iOS-(\d+)-(\d+)", runtime)
    if not version or int(version[1]) < 17:
        continue
    for device in group:
        if device["name"].startswith("iPhone") and device.get("isAvailable"):
            matches.append((device["state"] == "Booted", int(version[1]), int(version[2]), device["udid"]))
if matches:
    print(max(matches)[-1])
')
if [[ -z "$udid" ]]; then
    echo "请在 Xcode 中安装 iOS 17 或更高版本的模拟器运行环境并创建一台 iPhone。"
    exit 3
fi
derived="$PWD/.build/Simulator"
xcodebuild -project RoadMuse.xcodeproj -scheme RoadMuse -configuration Debug \
    -destination "platform=iOS Simulator,id=$udid" -derivedDataPath "$derived" build
bundle="$derived/Build/Products/Debug-iphonesimulator/RoadMuse.app"
identifier=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$bundle/Info.plist")
xcrun simctl bootstatus "$udid" -b
simulator="${DEVELOPER_DIR:-$(xcode-select -p)}/Applications/Simulator.app"
if [[ -d "$simulator" ]]; then open "$simulator" --args -CurrentDeviceUDID "$udid" || true; fi
xcrun simctl install "$udid" "$bundle"
xcrun simctl launch "$udid" "$identifier"
