import Foundation

/// Portable, platform-agnostic JSON format designed for cross-platform parity
/// across iOS, future Android (Kotlin), and future Windows (.NET) A.R.T. clients.
struct PortableLibraryArchive: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var exportedAt: Date
    var appName: String
    var tracks: [PortableTrack]
    var playlists: [PortablePlaylist]
    var radioStations: [PortableRadioStation]

    init(
        schemaVersion: Int = PortableLibraryArchive.currentSchemaVersion,
        exportedAt: Date = Date(),
        appName: String = "A.R.T.",
        tracks: [PortableTrack],
        playlists: [PortablePlaylist],
        radioStations: [PortableRadioStation]
    ) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.appName = appName
        self.tracks = tracks
        self.playlists = playlists
        self.radioStations = radioStations
    }
}

struct PortableTrack: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var title: String
    var artist: String
    var album: String
    var genre: String
    var duration: Double
    var fileRelativePath: String
    var sourceKind: String
    var fileFormat: String
    var fileSizeBytes: Int64
    var isFavorite: Bool
    var playCount: Int
    var dateAdded: Date
}

struct PortablePlaylist: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var summary: String
    var createdAt: Date
    var cassetteTemplate: String
    var trackIDs: [UUID]
    var coverDesign: PlaylistCoverDesign?
}

struct PortableRadioStation: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var tagline: String
    var streamURL: String
    var genre: String
    var mood: String?
    var accentHex: String
    var isFavorite: Bool
    var isCustom: Bool
}

enum PortableLibraryCodec {
    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    static func encode(_ archive: PortableLibraryArchive) throws -> Data {
        try makeEncoder().encode(archive)
    }

    static func decode(_ data: Data) throws -> PortableLibraryArchive {
        try makeDecoder().decode(PortableLibraryArchive.self, from: data)
    }
}
