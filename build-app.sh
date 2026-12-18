#!/bin/zsh
# Builds Wise Dollar.app into ./build and copies in the lessons.
# Usage: ./build-app.sh        (then: open "build/Wise Dollar.app")
set -e
cd "$(dirname "$0")"
# The newest SDK needs Xcode for SwiftUI macros; use the 26.x SDK from Command Line Tools when present.
SDK26=$(ls -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.*.sdk 2>/dev/null | tail -1)
if [ -n "$SDK26" ] && [ ! -d /Applications/Xcode.app ]; then export SDKROOT="$SDK26"; fi
# Lessons: from $WISE_CONTENT_SRC if set, else ../Lessons (when this folder sits next to
# the lessons), else a fresh copy of the public repo PERDANA-LLC/wise.dollar, which holds the
# published lessons.
SRCDIR="${WISE_CONTENT_SRC:-}"
if [ -z "$SRCDIR" ]; then
  if [ -d ../Lessons ]; then SRCDIR=..
  else
    SRCDIR=.content-src; rm -rf "$SRCDIR"
    git clone --quiet --depth 1 https://github.com/PERDANA-LLC/wise.dollar.git "$SRCDIR"
  fi
fi
swift build -c release
APP="build/Wise Dollar.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Content"
cp .build/release/WiseDollar "$APP/Contents/MacOS/WiseDollar"
cp -R "$SRCDIR/Lessons" "$APP/Contents/Resources/Content/Lessons"
[ -d "$SRCDIR/MoneyNotes" ] && cp -R "$SRCDIR/MoneyNotes" "$APP/Contents/Resources/Content/MoneyNotes"
[ -f AppIcon.icns ] && cp AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Wise Dollar</string>
  <key>CFBundleDisplayName</key><string>Wise Dollar</string>
  <key>CFBundleIdentifier</key><string>com.perdana.wisedollar</string>
  <key>CFBundleExecutable</key><string>WiseDollar</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP" >/dev/null 2>&1 || true
echo "Built: $(pwd)/$APP"
