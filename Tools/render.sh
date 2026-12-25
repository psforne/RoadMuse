#!/bin/bash
source "$(dirname "$0")/mac-env.sh"
mkdir -p .build/render
cp Resources/Artwork/*.png Resources/Sounds/*.wav .build/render/
sources=()
for path in App/*.swift; do
    if [[ "$path" != App/RoadMuseApp.swift ]]; then sources+=("$path"); fi
done
"${compiler[@]}" Shared/*.swift "${sources[@]}" Tools/Render.swift -o .build/render/render
.build/render/render
