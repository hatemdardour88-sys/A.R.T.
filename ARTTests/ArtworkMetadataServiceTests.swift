@testable import ART
import Foundation
import XCTest

final class ArtworkMetadataServiceTests: XCTestCase {
    func testMP3ArtworkEmbedderAddsFrontCoverFrameWithoutChangingAudioBytes() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ARTArtworkTests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("sample.mp3")
        let audioBytes = Data([0xFF, 0xFB, 0x90, 0x64, 0x11, 0x22, 0x33, 0x44])
        try audioBytes.write(to: fileURL)

        let jpegBytes = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02, 0xFF, 0xD9])
        try MP3ArtworkEmbedder.embedJPEG(jpegBytes, in: fileURL)

        let result = try Data(contentsOf: fileURL)
        XCTAssertEqual(result.prefix(3), Data("ID3".utf8))
        XCTAssertTrue(result.range(of: Data("APIC".utf8)) != nil)
        XCTAssertTrue(result.range(of: jpegBytes) != nil)
        XCTAssertTrue(result.range(of: audioBytes) != nil)
    }

    func testMP3ArtworkEmbedderReplacesExistingID3v2Tag() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ARTArtworkReplaceTests_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("existing.mp3")
        let audioBytes = Data([0xFF, 0xFB, 0x90, 0x64, 0x55, 0x66])
        var existingTag = Data("ID3".utf8)
        existingTag.append(contentsOf: [3, 0, 0, 0, 0, 0, 4])
        existingTag.append(Data([0x01, 0x02, 0x03, 0x04]))
        existingTag.append(audioBytes)
        try existingTag.write(to: fileURL)

        let jpegBytes = Data([0xFF, 0xD8, 0xFF, 0xD9])
        try MP3ArtworkEmbedder.embedJPEG(jpegBytes, in: fileURL)

        let result = try Data(contentsOf: fileURL)
        XCTAssertTrue(result.range(of: audioBytes) != nil)
        XCTAssertTrue(result.range(of: jpegBytes) != nil)
        XCTAssertEqual(result.range(of: Data("ID3".utf8))?.count, 3)
    }
}
