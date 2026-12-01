# Anker C200 Controls for macOS

Anker C200 Controls is an independent, single-window macOS utility for the Anker
PowerConf C200 (USB `291a:3369`). It controls zoom, pan, tilt, saturation,
brightness, contrast, sharpness, and outgoing horizontal mirroring.

This release selects only the C200. Other UVC webcams may expose standard
controls such as brightness and zoom. Outgoing mirroring uses a C200-specific
USB control.

## Install

Download and unzip the Apple Silicon build from the
[latest GitHub release](https://github.com/tahaygun/anker-c200-macos/releases/latest).
It targets macOS 14 or later. The app is locally signed without Apple
notarization. If macOS blocks the downloaded app, you can build it locally
from the tagged source.

![Anker C200 Controls showing a sample preview and controls for mirroring, zoom, pan, tilt, and saturation](docs/screenshot.png)

## Use

- **Read Settings** reads the camera's current settings.
- **Apply** writes the change for its row and reads the value back.
- **Show Preview** opens the live feed in the reserved area. macOS requests
  camera access on first use.
- **Mirror outgoing video** mirrors the camera output while it is streaming.
  Apply it while a call or the preview is using the camera. Pan and tilt
  have a visible effect when zoomed in.

The app uses a bundled UVC helper for hardware settings and AVFoundation for
the optional preview. It does not record video or send it over the network.
The helper gives up if the USB device cannot be opened normally.

## Build and test

Use Xcode with the macOS SDK and Swift 6. The packaging script builds for the
architecture of the Mac running it.

```sh
sh package.sh "$PWD/dist"
```

If your selected command-line tools lack SwiftUI macros, set `DEVELOPER_DIR`
to your Xcode installation's `Contents/Developer` directory for that command.

Both test suites use fake camera responses and can run without a webcam.

```sh
mkdir -p .build
xcrun swiftc -parse-as-library -swift-version 6 -module-cache-path .build/swift-cache \
  Camera.swift CameraTests.swift -o .build/camera-tests
.build/camera-tests "$PWD/fake-uvcctl.sh"
xcrun clang -Wno-deprecated-declarations CameraUVCtests.c -framework IOKit -framework CoreFoundation -o .build/uvc-tests
.build/uvc-tests
```

## License

[MIT](LICENSE). The bundled helper is adapted from [camtint](https://github.com/bornaware/camtint/tree/2952671fe58b84ac0d316c31ea586e76378ab53f),
with its [original MIT notice](LICENSE-camtint.txt) preserved. The C200 mirror
control is documented by the [C200 Linux tools](https://github.com/erans/anker-powerconf-c200-linux-tools)
and in [Debian bug #1147304](https://bugs.debian.org/1147304).
