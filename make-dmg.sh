#!/bin/bash
# Packages ShotShelf.app (Apple Silicon + Intel) into dist/ShotShelf-<version>.dmg
#
#   ./make-dmg.sh
#       Ad-hoc signed. Works anywhere, but each Mac must approve the first launch once
#       (System Settings → Privacy & Security → Open Anyway).
#
#   SIGN_IDENTITY="Developer ID Application: Name (TEAMID)" NOTARY_PROFILE=shotshelf ./make-dmg.sh
#       Signed + notarized + stapled: opens with a normal double-click on any Mac.
#       Needs an Apple Developer Program membership and a one-time
#       `xcrun notarytool store-credentials shotshelf --apple-id … --team-id …`.
set -euo pipefail
cd "$(dirname "$0")"

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
DMG="dist/ShotShelf-$VERSION.dmg"

UNIVERSAL=1 ./build.sh

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp -R dist/ShotShelf.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f "$DMG"
hdiutil create -quiet -volname "ShotShelf $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG"

if [ -n "${SIGN_IDENTITY:-}" ]; then
  codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG"
  if [ -n "${NOTARY_PROFILE:-}" ]; then
    xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$DMG"
  fi
fi

echo "dmg: $(pwd)/$DMG"
shasum -a 256 "$DMG"
