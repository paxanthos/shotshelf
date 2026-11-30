#!/bin/bash
# Builds ShotShelf.app into ./dist
#
#   ./build.sh                      host architecture, ad-hoc signed (dev loop)
#   UNIVERSAL=1 ./build.sh          Apple Silicon + Intel
#   SIGN_IDENTITY="Developer ID Application: Name (TEAMID)" UNIVERSAL=1 ./build.sh
#                                   Developer ID + hardened runtime, ready to notarize
set -euo pipefail
cd "$(dirname "$0")"

if [ "${UNIVERSAL:-0}" = "1" ]; then
  SWIFT_ARGS=(-c release --arch arm64 --arch x86_64)
else
  SWIFT_ARGS=(-c release)
fi
swift build "${SWIFT_ARGS[@]}"
BIN="$(swift build "${SWIFT_ARGS[@]}" --show-bin-path)/ShotShelf"

APP="dist/ShotShelf.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/ShotShelf"
cp Resources/Info.plist "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"

if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
  /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$APP/Contents/Info.plist" 2>/dev/null || true
fi

if [ -n "${SIGN_IDENTITY:-}" ]; then
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" \
    --identifier com.pax.shotshelf "$APP"
else
  codesign --force --sign - --identifier com.pax.shotshelf "$APP" >/dev/null 2>&1 || true
fi

echo "built: $(pwd)/$APP ($(lipo -archs "$APP/Contents/MacOS/ShotShelf"))"
