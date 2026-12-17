#!/bin/bash
set -e

APP_NAME="myTunes"
APP_BUNDLE="$APP_NAME.app"
BUILD_DIR=".build/release"
ICON_SRC="assets/myTunes_app_image_final.png"
ICONSET="AppIcon.iconset"
ICNS="AppIcon.icns"

cd "$(dirname "$0")"

# Free or Pro: Package.swift includes the private Pro package when ../myTunes-Pro
# exists (unless MYTUNES_FREE=1). This just reports which one you're building.
if [ -z "$MYTUNES_FREE" ] && [ -f "../myTunes-Pro/Package.swift" ]; then
    EDITION="Pro"
else
    EDITION="Free"
fi

echo "→ Building release ($EDITION edition)..."
if [ "$EDITION" = "Pro" ]; then
    # The build day decides which Pro licenses cover this version: a key with
    # "updates until" on or after this day unlocks it (see ProLicenseManager).
    # Compile it in, then set it back to nil, even if the build fails.
    DATE_FILE="../myTunes-Pro/Sources/MyTunesPro/BuildDate.swift"
    set_build_date() { sed -i '' "s/^\( *static let value: String? = \).*/\1$1/" "$DATE_FILE"; }
    BUILD_DAY="$(date -u +%Y-%m-%d)"
    trap 'set_build_date nil' EXIT
    set_build_date "\"$BUILD_DAY\""
    grep -q "= \"$BUILD_DAY\"" "$DATE_FILE" || { echo "✗ Couldn't set the build date in $DATE_FILE"; exit 1; }
fi
swift build -c release
if [ "$EDITION" = "Pro" ]; then
    set_build_date nil
    trap - EXIT
fi

echo "→ Creating $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp Info.plist "$APP_BUNDLE/Contents/Info.plist"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

if [ -f "$ICON_SRC" ]; then
    cp "$ICON_SRC" "$APP_BUNDLE/Contents/Resources/myTunes_app_image_final.png"
fi

if [ -f "$ICON_SRC" ]; then
    echo "→ Generating app icon from $ICON_SRC..."
    rm -rf "$ICONSET" "$ICNS"
    mkdir "$ICONSET"
    sips -z 16 16     "$ICON_SRC" --out "$ICONSET/icon_16x16.png"      > /dev/null
    sips -z 32 32     "$ICON_SRC" --out "$ICONSET/icon_16x16@2x.png"   > /dev/null
    sips -z 32 32     "$ICON_SRC" --out "$ICONSET/icon_32x32.png"      > /dev/null
    sips -z 64 64     "$ICON_SRC" --out "$ICONSET/icon_32x32@2x.png"   > /dev/null
    sips -z 128 128   "$ICON_SRC" --out "$ICONSET/icon_128x128.png"    > /dev/null
    sips -z 256 256   "$ICON_SRC" --out "$ICONSET/icon_128x128@2x.png" > /dev/null
    sips -z 256 256   "$ICON_SRC" --out "$ICONSET/icon_256x256.png"    > /dev/null
    sips -z 512 512   "$ICON_SRC" --out "$ICONSET/icon_256x256@2x.png" > /dev/null
    sips -z 512 512   "$ICON_SRC" --out "$ICONSET/icon_512x512.png"    > /dev/null
    cp "$ICON_SRC"                 "$ICONSET/icon_512x512@2x.png"
    iconutil -c icns "$ICONSET" -o "$ICNS"
    rm -rf "$ICONSET"
    cp "$ICNS" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
    touch "$APP_BUNDLE"
    echo "✓ Icon installed"
else
    echo "⚠ No icon found at $ICON_SRC — skipping"
fi

# Seal the whole bundle with an ad-hoc signature. Install and Relaunch refuses
# an update whose signature is missing or doesn't match its files.
echo "→ Signing (ad-hoc)..."
# macOS ties folder permissions to the app's "designated requirement". For ad-hoc
# signatures that defaults to a hash of this exact build, so every new build would
# ask for the music folder again. Naming the bundle id instead keeps it stable.
# (With a Developer ID, drop -r: the default requirement is then stable and stronger.)
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" Info.plist)
codesign --force --sign - -r "=designated => identifier \"$BUNDLE_ID\"" "$APP_BUNDLE"
codesign --verify --strict "$APP_BUNDLE"

echo "✓ Built $APP_BUNDLE ($EDITION edition)"
echo "  Run: open $APP_BUNDLE"
