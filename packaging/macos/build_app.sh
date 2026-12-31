#!/usr/bin/env bash
# Puts the desktop helper inside the exported app and signs the two together (ad hoc). ELI VR's trial and licence
# are checked by that helper, and beside the app it was lost on a Mac: macOS runs a downloaded app from a copy of
# the app alone, and a user drags only the app to Applications. It then said it was missing its licence check.
#
#   packaging/macos/build_app.sh ELI-VR.zip eli-vr-desktop-bridge OUT.zip     (on a Mac)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

ditto -x -k "$1" "$WORK"
APP="$WORK/ELI VR.app"
HELPER="$APP/Contents/MacOS/$(basename "$2")"
cp "$2" "$HELPER"
chmod +x "$HELPER"
# macOS ends a program that listens without saying why in its Info.plist
plutil -extract NSMicrophoneUsageDescription raw "$APP/Contents/Info.plist" | grep -q .
codesign --force --sign - "$HELPER"
codesign --force --sign - --preserve-metadata=entitlements,flags "$APP"
codesign --verify --deep --strict "$APP"
python3 "$HERE/app_check.py" "$APP" --arch arm64 --macos 13.0
python3 "$HERE/app_check.py" "$APP" --arch x86_64 --macos 11.0
ditto -c -k --keepParent "$APP" "$3"
