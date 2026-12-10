import Foundation

/// Platform-agnostic playback item abstraction so local tracks, downloaded tracks,
/// and radio streams share a uniform transport interface across iOS and future platforms.
struct PlaybackItem: Identifiable, Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case localFile(url: URL, trackID: UUID)
        case radioStream(url: URL, stationID: UUID)
    }

    let id: UUID
    let title: String
    let artist: String
    let album: String
    let genre: String
    let duration: Double
    let artworkURL: URL?
    let kind: Kind
    let sourceLabel: String

    var isLiveStream: Bool {
        if case .radioStream = kind { return true }
        return false
    }
}

/// Modular provider contract for music discovery backends (e.g. YouTube Data API).
protocol MusicDiscoveryProvider: Sendable {
    var providerID: String { get }
    var displayName: String { get }
    var isConfigured: Bool { get }
    func searchMusic(
        query: String,
        category: MusicSearchCategory,
        limit: Int
    ) async throws -> [DiscoveredMusicItem]
}

/// Modular stream extractor contract for resolving downloadable audio-only streams
/// from authorized discovery sources or pluggable packages (e.g. YouTubeKit).
protocol AudioStreamExtractor: Sendable {
    var extractorName: String { get }
    func extractAudioStream(for videoID: String, watchURL: URL) async throws -> ExtractedAudioStream
}

/// Modular audio transcoder contract (e.g. FFmpeg 320 kbps MP3 bridge or native AVAssetExportSession).
protocol AudioTranscoder: Sendable {
    var transcoderName: String { get }
    func transcodeToPermanentFormat(
        sourceFileURL: URL,
        preferredExtension: String,
        bitrateKbps: Int
    ) async throws -> URL
}

struct ExtractedAudioStream: Sendable {
    let title: String
    let artist: String
    let streamURL: URL
    let fileExtension: String
    let durationSeconds: Double?
}

enum MusicSearchCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case allMusic = "All Music"
    case originalSongs = "Original Songs"
    case covers = "Covers"
    case remixes = "Remixes"

    var id: String { rawValue }
}

enum MusicClassificationLabel: String, Codable, Sendable {
    case originalSong = "Original Song"
    case cover = "Cover"
    case remix = "Remix"
}

struct DiscoveredMusicItem: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let artistOrChannel: String
    let description: String
    let thumbnailURL: URL?
    let durationSeconds: Double?
    let formattedDuration: String
    let originalURL: URL
    let classification: MusicClassificationLabel
    let confidenceScore: Double
    let classificationReason: String
}
