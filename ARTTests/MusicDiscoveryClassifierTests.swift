@testable import ART
import XCTest

final class MusicDiscoveryClassifierTests: XCTestCase {
    func testClassifiesOfficialOriginalSong() {
        let candidate = RawYouTubeCandidate(
            videoID: "abc123",
            title: "Midnight Boulevard (Official Audio)",
            channelTitle: "Artist Name - Topic",
            description: "Provided to YouTube by Studio Records. Released on 2025-05-01.",
            thumbnailURL: URL(string: "https://i.ytimg.com/vi/abc123/hqdefault.jpg"),
            durationSeconds: 215,
            categoryID: "10",
            isEmbeddable: true
        )

        let result = MusicDiscoveryClassifier.classify(
            candidate,
            requestedCategory: .originalSongs,
            expectedMusicCategoryID: "10"
        )

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.classification, .originalSong)
        XCTAssertGreaterThanOrEqual(result?.confidenceScore ?? 0, 0.65)
    }

    func testClassifiesAcousticCoverAndDoesNotLabelAsOriginal() {
        let candidate = RawYouTubeCandidate(
            videoID: "cov456",
            title: "Sunset Drive (Acoustic Cover)",
            channelTitle: "Jane Sessions",
            description: "My acoustic guitar and vocal cover recorded in one take.",
            thumbnailURL: nil,
            durationSeconds: 190,
            categoryID: "10",
            isEmbeddable: true
        )

        XCTAssertNil(
            MusicDiscoveryClassifier.classify(
                candidate,
                requestedCategory: .originalSongs,
                expectedMusicCategoryID: "10"
            )
        )

        let coverResult = MusicDiscoveryClassifier.classify(
            candidate,
            requestedCategory: .covers,
            expectedMusicCategoryID: "10"
        )
        XCTAssertEqual(coverResult?.classification, .cover)
    }

    func testClassifiesExtendedRemix() {
        let candidate = RawYouTubeCandidate(
            videoID: "rem789",
            title: "Palm Breeze (Club Extended Mix Remix)",
            channelTitle: "Coastline Records",
            description: "Official club remix.",
            thumbnailURL: nil,
            durationSeconds: 365,
            categoryID: "10",
            isEmbeddable: true
        )

        XCTAssertNil(
            MusicDiscoveryClassifier.classify(
                candidate,
                requestedCategory: .originalSongs,
                expectedMusicCategoryID: "10"
            )
        )

        let remixResult = MusicDiscoveryClassifier.classify(
            candidate,
            requestedCategory: .remixes,
            expectedMusicCategoryID: "10"
        )
        XCTAssertEqual(remixResult?.classification, .remix)
    }

    func testExcludesTutorialsReactionsReviewsVlogsAndGaming() {
        let blockedTitles = [
            "Song Name Guitar Tutorial & Chords",
            "First Time Hearing Track Reaction",
            "Album Review & Breakdown",
            "Tour Daily Vlog Episode 4",
            "Best Soundtrack Gaming Walkthrough",
            "Artist Interview & Podcast"
        ]

        for title in blockedTitles {
            let candidate = RawYouTubeCandidate(
                videoID: "blk001",
                title: title,
                channelTitle: "Random Channel Music",
                description: "Official video commentary",
                thumbnailURL: nil,
                durationSeconds: 240,
                categoryID: "10",
                isEmbeddable: true
            )
            XCTAssertNil(
                MusicDiscoveryClassifier.classify(
                    candidate,
                    requestedCategory: .allMusic,
                    expectedMusicCategoryID: "10"
                ),
                "Expected '\(title)' to be excluded"
            )
        }
    }

    func testExcludesNonMusicCategoryID() {
        let candidate = RawYouTubeCandidate(
            videoID: "cat99",
            title: "Track Title (Official Audio)",
            channelTitle: "Artist - Topic",
            description: "Provided to YouTube by Label",
            thumbnailURL: nil,
            durationSeconds: 200,
            categoryID: "20", // Gaming
            isEmbeddable: true
        )

        XCTAssertNil(
            MusicDiscoveryClassifier.classify(
                candidate,
                requestedCategory: .allMusic,
                expectedMusicCategoryID: "10"
            )
        )
    }

    func testISODurationParsing() {
        XCTAssertEqual(ISODurationParser.parseSeconds("PT3M42S"), 222)
        XCTAssertEqual(ISODurationParser.parseSeconds("PT1H2M5S"), 3725)
        XCTAssertEqual(ISODurationParser.parseSeconds("PT45S"), 45)
        XCTAssertNil(ISODurationParser.parseSeconds("INVALID"))
    }
}
