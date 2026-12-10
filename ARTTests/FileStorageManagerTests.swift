@testable import ART
import XCTest

final class FileStorageManagerTests: XCTestCase {
    private var tempRoot: URL!
    private var storage: FileStorageManager!

    override func setUpWithError() throws {
        tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("ARTStorageTests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        storage = FileStorageManager(documentsURLOverride: tempRoot)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempRoot)
    }

    func testCopyImportedAudioAndCalculateBreakdown() throws {
        let sourceFile = tempRoot.appendingPathComponent("source_track.mp3")
        let payload = Data(repeating: 0xAB, count: 2048)
        try payload.write(to: sourceFile)

        let copied = try storage.copyImportedAudioFile(from: sourceFile)
        XCTAssertEqual(copied.fileExtension, "mp3")
        XCTAssertEqual(copied.fileSize, 2048)

        let resolved = storage.resolveDocumentsURL(relativePath: copied.relativePath)
        XCTAssertNotNil(resolved)
        XCTAssertTrue(FileManager.default.fileExists(atPath: resolved!.path))

        let breakdown = storage.calculateStorageBreakdown()
        XCTAssertEqual(breakdown.libraryAudioBytes, 2048)

        storage.deleteFile(atRelativePath: copied.relativePath)
        XCTAssertFalse(FileManager.default.fileExists(atPath: resolved!.path))
    }

    func testMoveDownloadedFile() throws {
        let tempDownload = tempRoot.appendingPathComponent("dl.tmp")
        try Data(repeating: 0x42, count: 1024).write(to: tempDownload)

        let moved = try storage.moveDownloadedFile(from: tempDownload, suggestedTitle: "Cool Song", fileExtension: "m4a")
        XCTAssertTrue(moved.relativePath.hasPrefix("Downloads/"))
        XCTAssertEqual(moved.fileSize, 1024)
        XCTAssertFalse(FileManager.default.fileExists(atPath: tempDownload.path))
    }
}
