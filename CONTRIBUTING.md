# Contributing to A.R.T.

Thank you for contributing to **A.R.T.**, an open-source, local-first iOS music player with retro cassette aesthetics.

## Development Principles

1. **Local-First Reliability**: Core playback, playlists, library import, cover design, and listening statistics must always function without external API keys or user accounts.
2. **Modular Provider Boundaries**: Keep external integrations (such as YouTube Data API discovery or optional stream extractors) decoupled behind protocols in `ART/Core/Audio/MusicProviderProtocol.swift`.
3. **Design Integrity**: Preserve the warm 90s analog palette (cream, ivory, caramel, coffee brown, espresso, black). Avoid purple, neon, or bright blue accents.
4. **No Committed Secrets**: Never commit API keys, `.xcconfig` secret overrides, provisioning profiles, or signing certificates.

## Submitting Changes

1. Fork or clone the repository and create a feature branch.
2. Make focused, well-tested Swift/SwiftUI changes.
3. Add or update unit tests in `ARTTests/`.
4. Verify unsigned compilation and unit tests in Xcode or via the included GitHub Actions workflow.
5. Open a pull request describing the change, motivation, and test coverage.
