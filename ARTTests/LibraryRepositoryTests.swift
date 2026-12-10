@testable import ART
import SwiftData
import XCTest

@MainActor
final class LibraryRepositoryTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!
    private var repository: LibraryRepository!
    private var tempRoot: URL!

    override func setUpWithError() throws {
        tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("ARTRepoTests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        let storage = FileStorageManager(documentsURLOverride: tempRoot)

        let schema = Schema([
            TrackEntity.self,
            PlaylistEntity.self,
            PlaylistEntryEntity.self,
            RadioStationEntity.self,
            DownloadTaskEntity.self,
            ListeningEventEntity.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [config])
        context = container.mainContext
        repository = LibraryRepository(modelContext: context, storage: storage)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempRoot)
    }

    func testPlaylistCreationAddReorderAndRemove() {
        let t1 = TrackEntity(title: "Track One", fileRelativePath: "LibraryAudio/one.mp3", duration: 120)
        let t2 = TrackEntity(title: "Track Two", fileRelativePath: "LibraryAudio/two.mp3", duration: 180)
        context.insert(t1)
        context.insert(t2)

        let playlist = repository.createPlaylist(name: "Poolside Tape")
        repository.addTracks([t1, t2], to: playlist)

        XCTAssertEqual(playlist.orderedTracks.map(\.title), ["Track One", "Track Two"])
        XCTAssertEqual(playlist.totalDuration, 300)

        repository.moveEntries(from: IndexSet(integer: 1), to: 0, in: playlist)
        XCTAssertEqual(playlist.orderedTracks.map(\.title), ["Track Two", "Track One"])

        repository.removeEntries(at: IndexSet(integer: 0), from: playlist)
        XCTAssertEqual(playlist.orderedTracks.map(\.title), ["Track One"])

        repository.renamePlaylist(playlist, to: "Renamed Tape")
        XCTAssertEqual(playlist.name, "Renamed Tape")
    }

    func testToggleFavoritePersists() {
        let track = TrackEntity(title: "Favorite Candidate", fileRelativePath: "LibraryAudio/fav.mp3")
        context.insert(track)
        XCTAssertFalse(track.isFavorite)

        repository.toggleFavorite(track: track)
        XCTAssertTrue(track.isFavorite)
    }
}
