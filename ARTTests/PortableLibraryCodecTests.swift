@testable import ART
import XCTest

final class PortableLibraryCodecTests: XCTestCase {
    func testRoundTripEncodeAndDecode() throws {
        let trackID = UUID()
        let playlistID = UUID()
        let stationID = UUID()

        let archive = PortableLibraryArchive(
            tracks: [
                PortableTrack(
                    id: trackID,
                    title: "Sunset Tape",
                    artist: "A.R.T. Lab",
                    album: "Tape 01",
                    genre: "Ambient",
                    duration: 184.5,
                    fileRelativePath: "LibraryAudio/sunset.mp3",
                    sourceKind: "imported",
                    fileFormat: "mp3",
                    fileSizeBytes: 4_500_000,
                    isFavorite: true,
                    playCount: 7,
                    dateAdded: Date(timeIntervalSince1970: 1_700_000_000)
                )
            ],
            playlists: [
                PortablePlaylist(
                    id: playlistID,
                    name: "Night Drive",
                    summary: "Chrome 90",
                    createdAt: Date(timeIntervalSince1970: 1_700_000_000),
                    cassetteTemplate: CassetteTemplate.caramelChrome.rawValue,
                    trackIDs: [trackID],
                    coverDesign: PlaylistCoverDesign(titleText: "NIGHT DRIVE")
                )
            ],
            radioStations: [
                PortableRadioStation(
                    id: stationID,
                    name: "Sunset FM",
                    tagline: "Warm synths",
                    streamURL: "https://example.com/stream.mp3",
                    genre: "Chill",
                    mood: "Summer",
                    accentHex: "#C48A47",
                    isFavorite: true,
                    isCustom: false
                )
            ]
        )

        let encoded = try PortableLibraryCodec.encode(archive)
        let decoded = try PortableLibraryCodec.decode(encoded)

        XCTAssertEqual(decoded.schemaVersion, PortableLibraryArchive.currentSchemaVersion)
        XCTAssertEqual(decoded.tracks.count, 1)
        XCTAssertEqual(decoded.tracks.first?.title, "Sunset Tape")
        XCTAssertEqual(decoded.playlists.first?.trackIDs, [trackID])
        XCTAssertEqual(decoded.playlists.first?.coverDesign?.titleText, "NIGHT DRIVE")
        XCTAssertEqual(decoded.radioStations.first?.name, "Sunset FM")
    }
}
