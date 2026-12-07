#!/bin/bash
# Local universal build. Ad-hoc signing by default; no account or network needed.
set -euo pipefail
cd "$(dirname "$0")/.."
configuration="${CONFIGURATION:-Release}"
identity="${SIGNING_IDENTITY:--}"
python3 Scripts/generate_project.py
xcodebuild -project FinderKit.xcodeproj -scheme FinderKit \
    -configuration "$configuration" -derivedDataPath build/DerivedData \
    ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build
source="build/DerivedData/Build/Products/$configuration/FinderKit.app"
mkdir -p build
staging="$(mktemp -d "$PWD/build/staging.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
ditto "$source" "$staging/FinderKit.app"
app="$staging/FinderKit.app"
# Sign inside out. Avoid --deep signing; each component has explicit entitlements.
args=(--force --sign "$identity" --options runtime)
if [[ "$identity" != "-" ]]; then args+=(--timestamp); fi
codesign "${args[@]}" --entitlements Configuration/Extension.entitlements \
    "$app/Contents/PlugIns/FinderKitExtension.appex"
codesign "${args[@]}" "$app"
codesign --verify --deep --strict --verbose=2 "$app"
# Keep the last successful build available for rollback.
if [[ -e build/FinderKit.app ]]; then
    rm -rf build/FinderKit.previous.app
    mv build/FinderKit.app build/FinderKit.previous.app
fi
mv "$app" build/FinderKit.app
rm -f build/FinderKit-macOS.zip.tmp
# Output must have .zip extension for ditto's PKZip mode.
ditto -c -k --sequesterRsrc --keepParent build/FinderKit.app "$staging/FinderKit-macOS.zip"
mv "$staging/FinderKit-macOS.zip" build/FinderKit-macOS.zip
printf '\nBuilt: %s/build/FinderKit.app\nArchive: %s/build/FinderKit-macOS.zip\n' "$PWD" "$PWD"
if [[ "$identity" == "-" ]]; then
    echo '本机 ad-hoc 签名；不是 Developer ID 公证分发包。详见 README。'
fi
