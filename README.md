# A.R.T. — Open-Source Retro Cassette iOS Music Player

**A.R.T.** is a native Swift & SwiftUI iOS music player combining a warm 90s desktop & cassette aesthetic with a local-first `AVFoundation` audio engine, real-time PCM visualizer, offline download manager, local playlist-cover designer, continuous radio mode, private listening statistics, and modular YouTube music discovery.

![A.R.T. Visual Design Preview](docs/preview/ART-Visual-Preview.png)

## Features

- **Retro 90s Analog Identity**: Custom window panels, analog grain texture, Light (cream/ivory/caramel/espresso) and Dark (deep black/espresso/warm white/muted caramel) themes, plus automatic/manual Light & Dark app icons.
- **Independent Local Audio Engine**: Plays imported MP3, M4A, WAV, AIFF, and FLAC files offline via `AVAudioEngine`, with Lock Screen & Control Center controls, AirPlay, Bluetooth routing, interruption recovery, headphone-disconnect pause, queue management, shuffle, repeat, and sleep timer.
- **Cassette Deck Experience**: Animated spinning reels while playing, 5 distinct cassette shell templates, and cassette playlist covers.
- **Real Audio-Reactive Visualizer**: Live 24-band Goertzel FFT spectrum and 64-sample oscilloscope trace driven directly by `AVAudioPCMBuffer` frames (Retro Bars, Oscilloscope, Spectrum, Cassette Scope).
- **Playlists & Local Cover Designer**: Unlimited local SwiftData playlists with reorder/remove, track count/duration, unavailable-track indicators, and a built-in PNG cover studio (6 templates, color swatches, 3 typography styles, vintage stamps, image import & crop/reposition).
- **Offline Download Manager**: Resumable `URLSession` downloads with progress, pause/resume, cancel, retry, Wi-Fi-only guard, storage breakdown, and temp cache cleanup.
- **Radio Mode**: Genre & mood stations (`Night Drive`, `Morning Coffee`, `Late Night`, `Summer`, `Focus`, `Relax`) plus custom radio stream URL support.
- **Strict YouTube Music Discovery**: Official YouTube Data API v3 integration with `videoCategories` Music filtering and confidence-based classification (`Original Songs`, `Covers`, `Remixes`) that excludes tutorials, reactions, reviews, vlogs, and gaming videos.
- **Private Listening Statistics**: On-device weekly/monthly charts, top songs/artists/albums/genres/playlists, and one-tap clear.
- **Cross-Platform Ready**: Portable JSON schema (`PortableLibraryArchive`) and documented contracts for future Android and Windows clients.

## Prerequisites & Compatibility

- **iOS Target**: iOS 17.0+ (tested architecture compatible with modern iOS releases including iOS 27.2.1)
- **Toolchain**: Xcode 15.2 / 16.x, Swift 5
- **Signing**: No paid Apple Developer account required for Simulator or unsigned CI builds

## Quick Setup

1. Open `ART.xcodeproj` in Xcode.
2. *(Optional)* Configure a YouTube Data API v3 key in **Settings > Integrations** or by copying `Configuration/Secrets.xcconfig.example` to `Configuration/Secrets.xcconfig`.
3. Select an iPhone Simulator or device and run (`Cmd + R`).

## Documentation

- [Architecture Overview](docs/ARCHITECTURE.md)
- [API Configuration](docs/API_CONFIGURATION.md)
- [Build Instructions](docs/BUILD_INSTRUCTIONS.md)
- [Cross-Platform Spec (Android & Windows)](docs/CROSS_PLATFORM_SPEC.md)
- [Privacy Policy](PRIVACY.md)
- [Third-Party Licenses](THIRD_PARTY_LICENSES.md)
- [Contributing](CONTRIBUTING.md)

## License

Original source code and assets are released under the [MIT License](LICENSE).
