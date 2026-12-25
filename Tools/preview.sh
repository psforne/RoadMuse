#!/bin/bash
source "$(dirname "$0")/mac-env.sh"
app=Preview/RoadMuse.app
mkdir -p "$app/Contents/"{MacOS,Resources}
"${compiler[@]}" Shared/*.swift App/*.swift -o "$app/Contents/MacOS/RoadMuse"
cp Resources/Artwork/*.png Resources/Sounds/*.wav "$app/Contents/Resources/"
cp Tools/MacInfo.plist "$app/Contents/Info.plist"
mkdir -p .build/RoadMuse.iconset
for s in 16 32 128 256 512; do
    sips -z "$s" "$s" Resources/Artwork/icon.png --out ".build/RoadMuse.iconset/icon_${s}x${s}.png" >/dev/null
    sips -z "$((s*2))" "$((s*2))" Resources/Artwork/icon.png --out ".build/RoadMuse.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns .build/RoadMuse.iconset -o "$app/Contents/Resources/RoadMuse.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$PWD/$app"
