#!/bin/bash
source "$(dirname "$0")/mac-env.sh"
echo "Checking shared code and widget with $sdk"
"${compiler[@]}" -typecheck -application-extension Shared/*.swift Widget/*.swift
"${compiler[@]}" -typecheck Shared/*.swift App/*.swift
# Cover the iOS branches on a Mac with the Catalyst compatibility headers.
if [[ -d "$sdk/System/iOSSupport/System/Library/Frameworks/UIKit.framework" ]]; then
  echo "Checking the iOS code paths against Mac Catalyst headers"
  flags=(-target "$(uname -m)-apple-ios17.0-macabi" -sdk "$sdk"
         -F "$sdk/System/iOSSupport/System/Library/Frameworks" -I "$sdk/System/iOSSupport/usr/include"
         -swift-version 5 -parse-as-library -typecheck)
  xcrun swiftc "${flags[@]}" Shared/*.swift App/*.swift
  xcrun swiftc "${flags[@]}" -application-extension Shared/*.swift Widget/*.swift
fi
mkdir -p .build/checks
cp Resources/Artwork/*.png Resources/Sounds/*.wav .build/checks/
"${compiler[@]}" -D ROADMUSE_TESTS Shared/*.swift Widget/*.swift App/Studio.swift App/SoundIntent.swift Tests/Smoke.swift -o .build/checks/check
.build/checks/check
plutil -lint RoadMuse.xcodeproj/project.pbxproj Config/*.plist Config/*.entitlements Resources/PrivacyInfo.xcprivacy
python3 Tools/inspect_project.py
if ! xcrun --sdk iphonesimulator --show-sdk-path >/dev/null 2>&1 && [[ -d /Applications/Xcode.app/Contents/Developer ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
if xcrun --sdk iphonesimulator --show-sdk-path >/dev/null 2>&1; then
  xcodebuild -project RoadMuse.xcodeproj -scheme RoadMuse -configuration Debug \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath .build/DerivedData \
    CODE_SIGNING_ALLOWED=NO build
else
  echo "SKIPPED iPhone simulator build (iOS simulator SDK unavailable)"
fi
