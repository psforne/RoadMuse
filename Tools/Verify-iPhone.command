#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -d /Applications/Xcode.app/Contents/Developer ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
source Tools/Simulator.command
mkdir -p Preview
sleep 3
xcrun simctl io "$udid" screenshot Preview/iPhone.png
xcodebuild -project RoadMuse.xcodeproj -scheme RoadMuse -configuration Debug \
  -destination "platform=iOS Simulator,id=$udid" -derivedDataPath "$derived" \
  -parallel-testing-enabled NO -only-testing:RoadMuseUITests test
