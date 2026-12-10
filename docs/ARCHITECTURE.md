# Architecture — A.R.T. iOS

A.R.T. uses a local-first, modular SwiftUI + SwiftData architecture designed so playback, persistence, and visual design remain isolated from external music providers.

## Layer Overview

```
ART/
├── App/
│   ├── ARTApp.swift            # SwiftData container, theme/icon sync, startup seeding
│   ├── AppState.swift          # Global tab & modal sheet coordination
│   └── Info.plist              # Audio background mode, alternate icons, ATS media
├── Core/
│   ├── Audio/
│   │   ├── ARTAudioEngine.swift          # AVAudioEngine + AVPlayer radio + MediaPlayer
│   │   ├── AudioVisualizerAnalyzer.swift # Goertzel 24-band DFT & 64-sample waveform
│   │   └── MusicProviderProtocol.swift   # Cross-platform provider & pipeline contracts
│   ├── DesignSystem/
│   │   ├── ARTTheme.swift                # Light/Dark palettes & typography
│   │   ├── RetroComponents.swift         # 90s windows, grain overlay, tactile buttons
│   │   └── AppIconManager.swift          # Automatic & manual alternate icon switching
│   ├── Downloads/
│   │   └── DownloadManager.swift         # URLSessionDownloadDelegate + pause/resume/Wi-Fi
│   ├── Models/
│   │   ├── ARTModels.swift               # SwiftData @Model entities & cover models
│   │   └── PortableLibraryCodec.swift    # Cross-platform JSON schema v1
│   ├── Persistence/
│   │   ├── FileStorageManager.swift      # Relative-path Documents container manager
│   │   ├── AudioMetadataExtractor.swift  # AVURLAsset tag & artwork extraction
│   │   ├── LibraryRepository.swift       # Track/playlist CRUD & portable export
│   │   ├── KeychainHelper.swift          # Secure API key storage
│   │   └── BundledSampleSeeder.swift     # First-launch demo track seeder
│   ├── Providers/YouTube/
│   │   ├── MusicDiscoveryClassifier.swift# Multi-layer music-only confidence filter
│   │   ├── YouTubeDataAPIClient.swift    # Official YouTube Data API v3 client
│   │   └── YouTubeAudioPipeline.swift    # Modular extraction -> temp -> permanent flow
│   └── Radio/
│       └── RadioCatalogService.swift     # Genre/mood stations & custom URL management
└── Features/
    ├── Root/MainTabView.swift
    ├── Home/HomeView.swift
    ├── Search/SearchView.swift
    ├── Library/LibraryView.swift
    ├── Playlists/{PlaylistsView, PlaylistDetailView, CoverDesignerView}.swift
    ├── Player/{MiniPlayerBar, FullPlayerView}.swift
    ├── Radio/RadioView.swift
    ├── Downloads/DownloadsView.swift
    ├── Stats/ListeningStatsView.swift
    ├── Settings/SettingsView.swift
    └── Shared/{CassetteView, VisualizerView, TrackRowView, AudioImportPicker}.swift
```

## Audio Engine Design

- **Local Files (`AVAudioEngine` + `AVAudioPlayerNode`)**: Enables real-time PCM tap inspection on `mainMixerNode` for genuine frequency/oscilloscope visualization, accurate frame-level seeking (`scheduleSegment`), and low-power decoding of MP3, M4A, WAV, AIFF, and FLAC.
- **Radio Streams (`AVPlayer`)**: Streams continuous HTTP/HTTPS Shoutcast/Icecast/HLS audio with stall buffering.
- **System Integration**: Configures `AVAudioSession` (`.playback`, AirPlay, Bluetooth A2DP), handles phone/Siri interruptions and headphone disconnects, and publishes metadata/artwork to `MPNowPlayingInfoCenter` and `MPRemoteCommandCenter`.
- **Persistence**: Files are stored inside `Documents/LibraryAudio/` and `Documents/Downloads/` using **relative paths** in SwiftData so iOS container UUID rotations on app updates never break library links.
