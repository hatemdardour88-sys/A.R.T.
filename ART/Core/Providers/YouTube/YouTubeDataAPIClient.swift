import Foundation

enum YouTubeAPIError: LocalizedError, Sendable {
    case missingAPIKey
    case invalidURL
    case httpError(statusCode: Int, message: String)
    case decodingError

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "YouTube Data API v3 key is not configured. Add one in Settings > Integrations or Configuration/Secrets.xcconfig."
        case .invalidURL:
            return "Failed to build YouTube API request URL."
        case .httpError(let code, let message):
            return "YouTube API error (\(code)): \(message)"
        case .decodingError:
            return "Unable to parse YouTube API response."
        }
    }
}

actor YouTubeDataAPIClient: MusicDiscoveryProvider {
    nonisolated let providerID = "youtube_data_v3"
    nonisolated let displayName = "YouTube Music Discovery"

    private static let keychainAccount = "art.youtube.apiKey"
    private let session: URLSession
    private var cachedMusicCategoryByRegion: [String: String] = [:]

    init(session: URLSession = .shared) {
        self.session = session
    }

    nonisolated var isConfigured: Bool {
        !Self.resolvedAPIKey().isEmpty
    }

    nonisolated static func resolvedAPIKey() -> String {
        if let stored = KeychainHelper.load(account: keychainAccount),
           !stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return stored.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let plistKey = Bundle.main.object(forInfoDictionaryKey: "ARTYouTubeAPIKey") as? String,
           !plistKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !plistKey.contains("$(") {
            return plistKey.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    nonisolated static func saveAPIKey(_ key: String) {
        KeychainHelper.save(key.trimmingCharacters(in: .whitespacesAndNewlines), account: keychainAccount)
    }

    func searchMusic(
        query: String,
        category: MusicSearchCategory,
        limit: Int = 25
    ) async throws -> [DiscoveredMusicItem] {
        let apiKey = Self.resolvedAPIKey()
        guard !apiKey.isEmpty else {
            throw YouTubeAPIError.missingAPIKey
        }

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let regionCode = Locale.current.region?.identifier ?? "US"
        let musicCategoryID = await fetchMusicCategoryID(regionCode: regionCode, apiKey: apiKey)

        let augmentedQuery = buildMusicQuery(base: trimmed, category: category)
        let videoIDs = try await fetchSearchVideoIDs(
            query: augmentedQuery,
            musicCategoryID: musicCategoryID,
            maxResults: min(max(limit, 10), 40),
            apiKey: apiKey
        )

        guard !videoIDs.isEmpty else { return [] }

        let candidates = try await fetchVideoDetails(videoIDs: videoIDs, apiKey: apiKey)
        let classified = candidates.compactMap { candidate in
            MusicDiscoveryClassifier.classify(
                candidate,
                requestedCategory: category,
                expectedMusicCategoryID: musicCategoryID
            )
        }

        return classified.sorted { $0.confidenceScore > $1.confidenceScore }
    }

    // MARK: - YouTube Data API v3 Endpoints

    private func fetchMusicCategoryID(regionCode: String, apiKey: String) async -> String {
        if let cached = cachedMusicCategoryByRegion[regionCode] {
            return cached
        }

        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/videoCategories")
        components?.queryItems = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "regionCode", value: regionCode),
            URLQueryItem(name: "key", value: apiKey)
        ]

        guard let url = components?.url else { return "10" }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                return "10"
            }
            let decoded = try JSONDecoder().decode(VideoCategoriesResponse.self, from: data)
            if let musicCategory = decoded.items.first(where: { $0.snippet.title.caseInsensitiveCompare("Music") == .orderedSame }) {
                cachedMusicCategoryByRegion[regionCode] = musicCategory.id
                return musicCategory.id
            }
        } catch {
            return "10"
        }
        return "10"
    }

    private func fetchSearchVideoIDs(
        query: String,
        musicCategoryID: String,
        maxResults: Int,
        apiKey: String
    ) async throws -> [String] {
        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/search")
        components?.queryItems = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "type", value: "video"),
            URLQueryItem(name: "videoCategoryId", value: musicCategoryID),
            URLQueryItem(name: "videoEmbeddable", value: "true"),
            URLQueryItem(name: "order", value: "relevance"),
            URLQueryItem(name: "safeSearch", value: "moderate"),
            URLQueryItem(name: "maxResults", value: "\(maxResults)"),
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "key", value: apiKey)
        ]

        guard let url = components?.url else { throw YouTubeAPIError.invalidURL }
        let (data, response) = try await session.data(from: url)
        try validateHTTPResponse(response, data: data)

        let decoded = try JSONDecoder().decode(SearchListResponse.self, from: data)
        return decoded.items.compactMap(\.id.videoId)
    }

    private func fetchVideoDetails(videoIDs: [String], apiKey: String) async throws -> [RawYouTubeCandidate] {
        var components = URLComponents(string: "https://www.googleapis.com/youtube/v3/videos")
        components?.queryItems = [
            URLQueryItem(name: "part", value: "snippet,contentDetails,status"),
            URLQueryItem(name: "id", value: videoIDs.joined(separator: ",")),
            URLQueryItem(name: "key", value: apiKey)
        ]

        guard let url = components?.url else { throw YouTubeAPIError.invalidURL }
        let (data, response) = try await session.data(from: url)
        try validateHTTPResponse(response, data: data)

        let decoded = try JSONDecoder().decode(VideoListResponse.self, from: data)
        return decoded.items.map { item in
            let thumb = item.snippet.thumbnails.high?.url
                ?? item.snippet.thumbnails.medium?.url
                ?? item.snippet.thumbnails.defaultThumb?.url
            return RawYouTubeCandidate(
                videoID: item.id,
                title: item.snippet.title,
                channelTitle: item.snippet.channelTitle,
                description: item.snippet.description,
                thumbnailURL: thumb.flatMap(URL.init(string:)),
                durationSeconds: ISODurationParser.parseSeconds(item.contentDetails.duration),
                categoryID: item.snippet.categoryId,
                isEmbeddable: item.status?.embeddable ?? true
            )
        }
    }

    private func buildMusicQuery(base: String, category: MusicSearchCategory) -> String {
        switch category {
        case .allMusic:
            return "\(base) music"
        case .originalSongs:
            return "\(base) official audio OR song"
        case .covers:
            return "\(base) cover"
        case .remixes:
            return "\(base) remix"
        }
    }

    private func validateHTTPResponse(_ response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard (200..<300).contains(http.statusCode) else {
            let apiError = (try? JSONDecoder().decode(YouTubeErrorEnvelope.self, from: data))?.error.message
            throw YouTubeAPIError.httpError(
                statusCode: http.statusCode,
                message: apiError ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            )
        }
    }
}

// MARK: - API Response DTOs

private struct VideoCategoriesResponse: Decodable {
    let items: [CategoryItem]
    struct CategoryItem: Decodable {
        let id: String
        let snippet: CategorySnippet
    }
    struct CategorySnippet: Decodable {
        let title: String
    }
}

private struct SearchListResponse: Decodable {
    let items: [SearchItem]
    struct SearchItem: Decodable {
        let id: SearchID
    }
    struct SearchID: Decodable {
        let videoId: String?
    }
}

private struct VideoListResponse: Decodable {
    let items: [VideoItem]
    struct VideoItem: Decodable {
        let id: String
        let snippet: VideoSnippet
        let contentDetails: ContentDetails
        let status: VideoStatus?
    }
    struct VideoSnippet: Decodable {
        let title: String
        let channelTitle: String
        let description: String
        let categoryId: String?
        let thumbnails: Thumbnails
    }
    struct Thumbnails: Decodable {
        let defaultThumb: Thumbnail?
        let medium: Thumbnail?
        let high: Thumbnail?
        enum CodingKeys: String, CodingKey {
            case defaultThumb = "default"
            case medium
            case high
        }
    }
    struct Thumbnail: Decodable {
        let url: String
    }
    struct ContentDetails: Decodable {
        let duration: String
    }
    struct VideoStatus: Decodable {
        let embeddable: Bool?
    }
}

private struct YouTubeErrorEnvelope: Decodable {
    let error: InnerError
    struct InnerError: Decodable {
        let message: String
    }
}
