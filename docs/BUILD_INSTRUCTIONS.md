# Build Instructions — A.R.T. iOS

## Prerequisites

- macOS 14 or newer
- Xcode 15.2 / Xcode 16.x (iOS 17.0+ SDK; compatible with modern iOS devices including iOS 17 through iOS 27.x)
- No Apple Developer Program membership or signing certificate is required for Simulator or unsigned builds.

## Opening in Xcode

1. Open `ART.xcodeproj` in Xcode (or regenerate it from `project.yml` using `xcodegen generate` if modifying project structure).
2. Select the `ART` scheme and an iPhone Simulator destination.
3. Press `Cmd + R` to build and launch, or `Cmd + U` to run `ARTTests`.

## Command-Line Unsigned Build & IPA Packaging

Run unit tests on Simulator:
```bash
xcodebuild test \
  -project ART.xcodeproj \
  -scheme ART \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  CODE_SIGNING_ALLOWED=NO
```

Build unsigned Release `.app` and package `ART-unsigned.ipa`:
```bash
xcodebuild build \
  -project ART.xcodeproj \
  -scheme ART \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=""

mkdir -p build/Payload
cp -R build/DerivedData/Build/Products/Release-iphoneos/ART.app build/Payload/
(cd build && zip -r ART-unsigned.ipa Payload)
```
