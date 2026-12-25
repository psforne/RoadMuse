#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build Preview
sdk="$(xcrun --sdk macosx --show-sdk-path)"
# Standalone CLT 27 can lack SwiftUIMacros. Prefer its bundled 26.x SDK if present.
if [[ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk ]]; then
    sdk=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk
fi
compiler=(xcrun swiftc -swift-version 5 -sdk "$sdk" -target "$(uname -m)-apple-macos14.0" -parse-as-library)
