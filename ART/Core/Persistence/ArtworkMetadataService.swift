import Foundation
import UIKit

/// Looks up missing album artwork through MusicBrainz and the Cover Art Archive.
/// The service only retrieves public cover-art images; it does not download audio.
enum ArtworkMetadataService {
    private struct ReleaseSearchResponse: Decodable {
        let releases: [Release]
    }

    private struct Release: Decodable {
        let id: String
        let title: String
        let score: Int?
    }

    enum ArtworkError: LocalizedError {
        case invalidSearchURL
        case invalidResponse
        case noMatchingRelease
        case noCoverArt

        var errorDescription: String? {
            switch self {
            case .invalidSearchURL: return "Could not create the artwork search URL."
            case .invalidResponse: return "The artwork service returned an invalid response."
            case .noMatchingRelease: return "No confident album match was found."
            case .noCoverArt: return "No cover image is available for this release."
            }
        }
    }

    static func fetchArtwork(title: String, artist: String, album: String) async throws -> Data {
        let releaseName = album.trimmingCharacters(in: .whitespacesAndNewlines)
        let searchName = releaseName.isEmpty || releaseName == "Unknown Album" ? title : releaseName
        let release = try await findRelease(title: searchName, artist: artist)
        return try await fetchFrontCover(releaseID: release.id)
    }

    private static func findRelease(title: String, artist: String) async throws -> Release {
        func escaped(_ value: String) -> String {
            value
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let query = "release:\"\(escaped(title))\" AND artist:\"\(escaped(artist))\""
        var components = URLComponents(string: "https://musicbrainz.org/ws/2/release/")
        components?.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "fmt", value: "json"),
            URLQueryItem(name: "limit", value: "5")
        ]
        guard let url = components?.url else { throw ArtworkError.invalidSearchURL }

        var request = URLRequest(url: url)
        request.setValue("ARTMusicPlayer/1.0 (iOS artwork metadata lookup)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ArtworkError.invalidResponse
        }

        let results = try JSONDecoder().decode(ReleaseSearchResponse.self, from: data).releases
        let normalizedTitle = title.lowercased()
        guard let best = results
            .sorted(by: { ($0.score ?? 0) > ($1.score ?? 0) })
            .first(where: { $0.title.lowercased() == normalizedTitle && ($0.score ?? 0) >= 80 })
            ?? results.sorted(by: { ($0.score ?? 0) > ($1.score ?? 0) })
                .first(where: { ($0.score ?? 0) >= 90 })
        else {
            throw ArtworkError.noMatchingRelease
        }
        return best
    }

    private static func fetchFrontCover(releaseID: String) async throws -> Data {
        guard let url = URL(string: "https://coverartarchive.org/release/\(releaseID)/front-500") else {
            throw ArtworkError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.setValue("image/*", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let mime = http.mimeType?.lowercased(),
              mime.hasPrefix("image/"),
              !data.isEmpty,
              data.count <= 12 * 1024 * 1024 else {
            throw ArtworkError.noCoverArt
        }
        guard let image = UIImage(data: data),
              let jpegData = image.jpegData(compressionQuality: 0.92) else {
            throw ArtworkError.noCoverArt
        }
        return jpegData
    }
}

/// Adds an ID3v2.3 APIC frame to an MP3 without re-encoding its audio frames.
/// Existing ID3v2 metadata is replaced; the MP3 audio payload and trailing ID3v1 tag are preserved.
enum MP3ArtworkEmbedder {
    enum EmbedError: LocalizedError {
        case unsupportedID3Version
        case unsynchronizedTag

        var errorDescription: String? {
            switch self {
            case .unsupportedID3Version: return "This MP3 uses an unsupported ID3 tag version."
            case .unsynchronizedTag: return "This MP3 uses an uncommon unsynchronized ID3 tag."
            }
        }
    }

    static func embedJPEG(_ imageData: Data, in fileURL: URL) throws {
        let original = try Data(contentsOf: fileURL, options: .mappedIfSafe)
        var preservedFrames = Data()
        var majorVersion: UInt8 = 3
        var retainedFlags: UInt8 = 0
        var audioStart = 0

        if original.count >= 10, original.prefix(3) == Data("ID3".utf8) {
            majorVersion = original[3]
            guard majorVersion == 3 || majorVersion == 4 else {
                throw EmbedError.unsupportedID3Version
            }

            let flags = original[5]
            guard flags & 0x80 == 0 else { throw EmbedError.unsynchronizedTag }

            let tagSize = Int(readSyncSafeUInt32(original[6..<10]))
            let tagEnd = min(original.count, 10 + tagSize)
            let footerSize = majorVersion == 4 && flags & 0x10 != 0 ? 10 : 0
            let frameEnd = max(10, tagEnd - footerSize)
            var offset = 10

            // Extended headers are discarded; individual metadata frames are retained.
            if flags & 0x40 != 0, offset + 4 <= frameEnd {
                if majorVersion == 3 {
                    let extendedSize = Int(readBigEndianUInt32(original[offset..<(offset + 4)]))
                    offset = min(frameEnd, offset + 4 + extendedSize)
                } else {
                    let extendedSize = Int(readSyncSafeUInt32(original[offset..<(offset + 4)]))
                    offset = min(frameEnd, offset + extendedSize)
                }
            }

            while offset + 10 <= frameEnd {
                let frameIDData = original[offset..<(offset + 4)]
                if frameIDData.allSatisfy({ $0 == 0 }) { break }
                guard frameIDData.allSatisfy({ ($0 >= 48 && $0 <= 57) || ($0 >= 65 && $0 <= 90) }) else {
                    break
                }

                let frameSizeRange = (offset + 4)..<(offset + 8)
                let frameSize = majorVersion == 3
                    ? Int(readBigEndianUInt32(original[frameSizeRange]))
                    : Int(readSyncSafeUInt32(original[frameSizeRange]))
                let nextOffset = offset + 10 + frameSize
                guard frameSize >= 0, nextOffset <= frameEnd else { break }

                let frameID = String(decoding: frameIDData, as: UTF8.self)
                if frameID != "APIC" {
                    preservedFrames.append(original[offset..<nextOffset])
                }
                offset = nextOffset
            }

            audioStart = tagEnd
            retainedFlags = flags & 0x20 // Keep only the experimental indicator.
        }

        var picturePayload = Data([0]) // ISO-8859-1 text encoding.
        picturePayload.append(Data("image/jpeg".utf8))
        picturePayload.append(0)
        picturePayload.append(3) // Front cover.
        picturePayload.append(0) // Empty description.
        picturePayload.append(imageData)

        var pictureFrame = Data("APIC".utf8)
        let encodedFrameSize = majorVersion == 3
            ? bigEndianUInt32(UInt32(picturePayload.count))
            : syncSafeUInt32(UInt32(picturePayload.count))
        pictureFrame.append(contentsOf: encodedFrameSize)
        pictureFrame.append(contentsOf: [0, 0])
        pictureFrame.append(picturePayload)

        var tagPayload = preservedFrames
        tagPayload.append(pictureFrame)

        var output = Data("ID3".utf8)
        output.append(contentsOf: [majorVersion, 0, retainedFlags])
        output.append(contentsOf: syncSafeUInt32(UInt32(tagPayload.count)))
        output.append(tagPayload)
        if audioStart < original.count {
            output.append(original[audioStart..<original.count])
        }

        try output.write(to: fileURL, options: .atomic)
    }

    private static func readSyncSafeUInt32(_ bytes: Data.SubSequence) -> UInt32 {
        let b = bytes.map { UInt32($0) }
        guard b.count == 4 else { return 0 }
        return (b[0] << 21) | (b[1] << 14) | (b[2] << 7) | b[3]
    }

    private static func readBigEndianUInt32(_ bytes: Data.SubSequence) -> UInt32 {
        let b = bytes.map { UInt32($0) }
        guard b.count == 4 else { return 0 }
        return (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]
    }

    private static func syncSafeUInt32(_ value: UInt32) -> [UInt8] {
        [
            UInt8((value >> 21) & 0x7F),
            UInt8((value >> 14) & 0x7F),
            UInt8((value >> 7) & 0x7F),
            UInt8(value & 0x7F)
        ]
    }

    private static func bigEndianUInt32(_ value: UInt32) -> [UInt8] {
        [
            UInt8((value >> 24) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8(value & 0xFF)
        ]
    }
}
