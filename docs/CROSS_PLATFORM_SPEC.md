# Cross-Platform Specification (iOS -> Android -> Windows)

This specification defines A.R.T.'s shared domain models, design tokens, audio engine behavior, and provider contracts so Stage 2 (Android / Kotlin + Jetpack Compose) and Stage 3 (Windows / .NET + WinUI 3) achieve full feature parity.

## 1. Visual Identity & Design Tokens

- **Aesthetic**: Poolside-inspired 90s retro desktop windows, subtle analog grain texture, pixel-sharp 1.5px espresso borders with hard 3px offset shadows, monospace technical labels, serif display headings, and animated cassette shells.
- **Forbidden Colors**: Never use purple, neon accents, or bright blue.
- **Light Palette**:
  - Background: `#F6EFE2` (creamy off-white)
  - Elevated Surface: `#FFFDF7` (ivory)
  - Panel Surface: `#EFE5D3`
  - Window Title Bar: `#E5D7BE`
  - Primary Text: `#16120F`
  - Secondary Text: `#5A4334`
  - Caramel Accent: `#C48A47`
  - Border: `#3D2A1E`
- **Dark Palette**:
  - Background: `#100D0B` (deep black)
  - Elevated Surface: `#1C1612` (espresso)
  - Panel Surface: `#261E18`
  - Window Title Bar: `#31261E`
  - Primary Text: `#F6EFE4` (warm white)
  - Secondary Text: `#BDA992`
  - Caramel Accent: `#C68F52` (muted caramel)
  - Border: `#5B4535`

## 2. Portable Data Schema (`PortableLibraryArchive` v1)

Defined in `ART/Core/Models/PortableLibraryCodec.swift`:
- `schemaVersion`: `1` (ISO-8601 dates, sorted JSON keys)
- `tracks[]`: `id`, `title`, `artist`, `album`, `genre`, `duration`, `fileRelativePath`, `sourceKind` (`imported` | `downloaded` | `sample`), `fileFormat`, `fileSizeBytes`, `isFavorite`, `playCount`, `dateAdded`
- `playlists[]`: `id`, `name`, `summary`, `createdAt`, `cassetteTemplate`, `trackIDs[]`, `coverDesign`
- `radioStations[]`: `id`, `name`, `tagline`, `streamURL`, `genre`, `mood`, `accentHex`, `isFavorite`, `isCustom`

## 3. Audio Engine Parity Contract

Every platform implementation must provide:
1. Independent local playback (MP3, M4A, WAV, FLAC) with accurate seek, shuffle, repeat (`off`, `all`, `one`), queue management (`playNext`, `append`, `reorder`, `remove`), and sleep timer.
2. System media controls (iOS `MPNowPlayingInfoCenter`, Android `MediaSession`, Windows SMTC).
3. Headphone disconnect pause & audio focus/interruption recovery.
4. Real-time PCM analysis exposing 24 logarithmic spectrum bands (`0.0...1.0`) and 64 waveform samples (`-1.0...1.0`) for the Visualizer.

## 4. Modular Provider Interfaces

- `MusicDiscoveryProvider`: `searchMusic(query, category, limit)` -> `[DiscoveredMusicItem]` with strict confidence-based `Original Song` / `Cover` / `Remix` classification.
- `AudioStreamExtractor`: `extractAudioStream(videoID, watchURL)` -> `ExtractedAudioStream`
- `AudioTranscoder`: `transcodeToPermanentFormat(sourceFileURL, preferredExtension, bitrateKbps)` -> permanent audio file URL.
