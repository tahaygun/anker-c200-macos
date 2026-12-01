#!/bin/sh
set -eu
cd "$(dirname "$0")"

contents="$1/Anker C200 Controls.app/Contents"
mkdir -p "$contents/MacOS" "$contents/Helpers" "$contents/Resources"
cp Info.plist "$contents/Info.plist"
cp LICENSE LICENSE-camtint.txt "$contents/Resources/"

arch="$(uname -m)"
xcrun clang -O2 -Wall -Wno-deprecated-declarations -mmacosx-version-min=14.0 \
    uvcctl.c -framework IOKit -framework CoreFoundation -o "$contents/Helpers/uvcctl"
xcrun swiftc -O -parse-as-library -swift-version 6 -target "$arch-apple-macosx14.0" \
    -module-cache-path "$1/swift-cache" Camera.swift CameraSettingsApp.swift CameraPreview.swift PreviewCapture.swift \
    -o "$contents/MacOS/CameraSettings"

codesign --force --sign - "$contents/Helpers/uvcctl"
codesign --force --sign - "$contents/.."
