# API Configuration — A.R.T.

A.R.T. functions completely offline as a local music player without any API keys.

## Optional YouTube Data API v3 Setup

To enable **YouTube Music Discovery** in the Search tab:

1. Create a project in Google Cloud Console and enable **YouTube Data API v3**.
2. Create an API key (optionally restricted to YouTube Data API v3).
3. Configure the key using either method:
   - **In-App (Recommended)**: Open A.R.T. -> **Settings** -> **Integrations** -> paste your key and tap **Save Key** (stored securely in iOS Keychain).
   - **Build-Time**: Duplicate `Configuration/Secrets.xcconfig.example` as `Configuration/Secrets.xcconfig` (git-ignored) and set:
     ```
     ART_YOUTUBE_API_KEY = YOUR_API_KEY_HERE
     ```

## Optional Extraction & Transcoding Packages

`ART/Core/Providers/YouTube/YouTubeAudioPipeline.swift` exposes conditional compilation hooks (`#if canImport(YouTubeKit)` and `#if canImport(ffmpegkit)`):
- Core unsigned builds compile with zero external SPM dependencies.
- If you attach `YouTubeKit` or `FFmpegKit` via Swift Package Manager in your own fork, the pipeline automatically activates those adapters while preserving temporary cache cleanup and permanent storage under `Documents/Downloads/`.
