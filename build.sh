#!/usr/bin/env bash
# Builds KeyLock.app (universal: Apple Silicon + Intel) and a .dmg installer.
# Needs only the Xcode Command Line Tools:  xcode-select --install
#
#   ./build.sh            -> build/KeyLock.app and build/KeyLock-<version>.dmg
#   VERSION=1.2.0 ./build.sh
set -euo pipefail
cd "$(dirname "$0")"

VERSION="${VERSION:-1.0.0}"
BUILD="build"
APP="$BUILD/KeyLock.app"
DMG="$BUILD/KeyLock-$VERSION.dmg"

rm -rf "$BUILD"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "==> Compiling"
for arch in arm64 x86_64; do
  # -file-prefix-map keeps the build machine's folder paths out of the binary.
  swiftc -O -swift-version 5 -parse-as-library \
    -target "$arch-apple-macos13.0" \
    -file-prefix-map "$PWD=." \
    App/*.swift -o "$BUILD/KeyLock-$arch"
done
lipo -create "$BUILD/KeyLock-arm64" "$BUILD/KeyLock-x86_64" -output "$APP/Contents/MacOS/KeyLock"
rm "$BUILD"/KeyLock-arm64 "$BUILD"/KeyLock-x86_64

echo "==> Info.plist"
sed "s/__VERSION__/$VERSION/g" App/Info.plist > "$APP/Contents/Info.plist"

echo "==> Icon"
ICONSET="$BUILD/AppIcon.iconset"
mkdir -p "$ICONSET"
swift tools/make-icon.swift "$BUILD/icon-1024.png"
for s in 16 32 128 256 512; do
  sips -z $s $s "$BUILD/icon-1024.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) "$BUILD/icon-1024.png" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET" "$BUILD/icon-1024.png"

echo "==> Signing (ad-hoc, hardened runtime)"
codesign --force --options runtime --sign - "$APP"
codesign --verify --strict "$APP"

echo "==> DMG"
STAGE="$BUILD/dmg"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "KeyLock" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"

( cd "$BUILD" && shasum -a 256 "$(basename "$DMG")" > "$(basename "$DMG").sha256" )

echo
echo "Done:"
echo "  $APP"
echo "  $DMG"
cat "$DMG.sha256"
