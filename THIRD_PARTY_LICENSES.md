# Third-Party Licenses & Attribution

## Original A.R.T. Code & Assets (MIT License)

All Swift source code, SwiftUI views, cassette illustrations, cover designer templates, grain texture, demo synthesized audio (`ART_Sunset_Demo.wav`), and light/dark A.R.T. app icons in this repository are original open-source works licensed under the MIT License (see `LICENSE`).

## Apple System Frameworks

A.R.T. links only standard Apple iOS SDK frameworks:
- `SwiftUI`, `SwiftData`, `AVFoundation`, `AVKit`, `MediaPlayer`, `Network`, `PhotosUI`, `UniformTypeIdentifiers`, `Security`, `UIKit`.

## Optional Integrations & External Services

The core unsigned build compiles with **zero** third-party package dependencies. Optional integrations documented for advanced builds:
- **YouTube Data API v3** (`googleapis.com/youtube/v3`): Subject to Google API Terms of Service; requires user-supplied API key.
- **YouTubeKit** (optional SPM integration via `#if canImport(YouTubeKit)`): Separate open-source package on Swift Package Index; review its upstream license before bundling.
- **FFmpegKit** (optional transcoder hook via `#if canImport(ffmpegkit)`): Subject to LGPL/GPL build configuration depending on codecs (`libmp3lame`); review upstream licensing before distributing binaries with FFmpeg linked.
- **User-Configured Radio Streams**: Default radio stream entries and user-added stream URLs belong to their respective broadcasters and remain separate from A.R.T.'s original source code.
