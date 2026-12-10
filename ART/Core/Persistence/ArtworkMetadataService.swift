import Foundation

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
        let normalizedArtist = artist.lowercased()
        guard let best = results
            .sorted(by: { ($0.score ?? 0) > ($1.score ?? 0) })
            .first(where: { $0.title.lowercased() == normalizedTitle })
            ?? results.sorted(by: { ($0.score ?? 0) > ($1.score ?? 0) }).first
        else {
            throw ArtworkError.noMatchingRelease
        }

        // MusicBrainz relevance is used as a fallback, but never accept a zero-score result.
        if let score = best.score, score == 0 {
            throw ArtworkError.noMatchingRelease
        }
        _ = normalizedArtist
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
        return data
    }
}

/// Adds an ID3v2.3 APIC frame to an MP3 without re-encoding its audio frames.
/// Existing ID3v2 metadata is replaced; the MP3 audio payload and trailing ID3v1 tag are preserved.
enum MP3ArtworkEmbedder {
    static func embedJPEG(_ imageData: Data, in fileURL: URL) throws {
        var original = try Data(contentsOf: fileURL, options: .mappedIfSafe)
        let audioStart = id3v2PayloadEnd(in: original)
        if audioStart > 0 {
            original.removeSubrange(0..<audioStart)
        }

        var picturePayload = Data([0]) // ISO-8859-1 text encoding.
        picturePayload.append(Data("image/jpeg".utf8))
        picturePayload.append(0)
        picturePayload.append(3) // Front cover.
        picturePayload.append(0) // Empty description.
        picturePayload.append(imageData)

        var frame = Data("APIC".utf8)
        frame.append(bigEndianUInt32(UInt32(picturePayload.count)))
        frame.append(contentsOf: [0, 0]) // Frame flags.
        frame.append(picturePayload)

        var header = Data("ID3".utf8)
        header.append(contentsOf: [3, 0, 0]) // ID3v2.3.0, no flags.
        header.append(syncSafeUInt32(UInt32(frame.count)))
        header.append(frame)
        header.append(original)

        try header.write(to: fileURL, options: .atomic)
    }

    private static func id3v2PayloadEnd(in data: Data) -> Int {
        guard data.count >= 10,
              data.prefix(3) == Data("ID3".utf8) else { return 0 }
        let b = [UInt32](data[6..<10])
        guard b.allSatisfy({ $0 < 128 }) else { return 0 }
        let size = Int((b[0] << 21) | (b[1] << 14) | (b[2] << 7) | b[3])
        let footerSize = data[5] & 0x10 == 0x10 ? 10 : 0
        return min(data.count, 10 + size + footerSize)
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
