#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/AppIcon.iconset Assets
swift Scripts/render_icon.swift build/AppIcon.png
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" build/AppIcon.png --out "build/AppIcon.iconset/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z "$double" "$double" build/AppIcon.png --out "build/AppIcon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
if [[ -f Assets/AppIcon.icns ]]; then cp Assets/AppIcon.icns build/AppIcon.previous.icns; fi
iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
mv build/AppIcon.icns Assets/AppIcon.icns
