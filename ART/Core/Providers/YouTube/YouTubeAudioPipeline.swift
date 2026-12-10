import AVFoundation
import Foundation

enum StreamPipelineError: LocalizedError, Sendable {
    case extractorNotConfigured(String)
    case transcodingFailed(String)

    var errorDescription: String? {
        switch self {
        case .extractorNotConfigured(let detail):
            return detail
        case .transcodingFailed(let detail):
            return "Audio transcoding failed: \(detail)"
        }
    }
}

/// Optional Swift Package bridge for `YouTubeKit` when linked into the target.
/// Keeps A.R.T.'s core iOS build dependency-free and stable while supporting drop-in YouTubeKit extraction.
struct PluggableYouTubeStreamExtractor: AudioStreamExtractor {
    let extractorName = "YouTubeKit Bridge"

    func extractAudioStream(for videoID: String, watchURL: URL) async throws -> ExtractedAudioStream {
        #if canImport(YouTubeKit)
        // When YouTubeKit is added via Swift Package Manager, resolve the highest-bitrate audio-only M4A stream here.
        let yt = YouTube(videoID: videoID)
        let streams = try await yt.streams
        let audioOnly = streams
            .filterAudioOnly()
            .filter { $0.fileExtension == .m4a }
            .sorted { ($0.bitrate ?? 0) > ($1.bitrate ?? 0) }
        guard let best = audioOnly.first else {
            throw StreamPipelineError.extractorNotConfigured("No audio-only M4A stream returned for video \(videoID).")
        }
        return ExtractedAudioStream(
            title: videoID,
            artist: "YouTube",
            streamURL: best.url,
            fileExtension: "m4a",
            durationSeconds: nil
        )
        #else
        throw StreamPipelineError.extractorNotConfigured(
            "YouTube audio extraction requires linking the optional YouTubeKit Swift package or using an authorized direct audio URL in Downloads. Use 'Open on YouTube' to view this discovery result."
        )
        #endif
    }
}

/// Optional FFmpeg 320 kbps MP3 transcoder bridge with native AVAssetExportSession fallback.
struct PluggableAudioTranscoder: AudioTranscoder {
    let transcoderName = "FFmpeg / AVFoundation Transcoder"

    func transcodeToPermanentFormat(
        sourceFileURL: URL,
        preferredExtension: String = "mp3",
        bitrateKbps: Int = 320
    ) async throws -> URL {
        let tempDir = FileStorageManager.shared.temporaryDirectory
        let outputURL = tempDir.appendingPathComponent("art_out_\(UUID().uuidString.prefix(8)).\(preferredExtension)")

        #if canImport(ffmpegkit)
        let command = "-y -i \"\(sourceFileURL.path)\" -vn -codec:a libmp3lame -b:a \(bitrateKbps)k \"\(outputURL.path)\""
        let session = FFmpegKit.execute(command)
        guard ReturnCode.isSuccess(session?.getReturnCode()) else {
            throw StreamPipelineError.transcodingFailed("FFmpeg exited with non-zero status.")
        }
        return outputURL
        #else
        // Native AVFoundation fallback preserves M4A/MP3 cleanly without external binary dependencies.
        if sourceFileURL.pathExtension.lowercased() == "mp3" || sourceFileURL.pathExtension.lowercased() == "m4a" {
            return sourceFileURL
        }
        let asset = AVURLAsset(url: sourceFileURL)
        guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            return sourceFileURL
        }
        let m4aOutput = tempDir.appendingPathComponent("art_out_\(UUID().uuidString.prefix(8)).m4a")
        exporter.outputURL = m4aOutput
        exporter.outputFileType = .m4a
        await exporter.export()
        if exporter.status == .completed {
            return m4aOutput
        }
        throw StreamPipelineError.transcodingFailed(exporter.error?.localizedDescription ?? "Unknown export failure.")
        #endif
    }
}

/// Implements the 5-stage extraction -> temp M4A download -> transcode -> Documents storage -> temp cleanup pipeline.
actor YouTubeAudioPipeline {
    private let extractor: AudioStreamExtractor
    private let transcoder: AudioTranscoder
    private let session: URLSession

    init(
        extractor: AudioStreamExtractor = PluggableYouTubeStreamExtractor(),
        transcoder: AudioTranscoder = PluggableAudioTranscoder(),
        session: URLSession = .shared
    ) {
        self.extractor = extractor
        self.transcoder = transcoder
        self.session = session
    }

    func executeDownloadPipeline(
        item: DiscoveredMusicItem,
        libraryRepository: LibraryRepository
    ) async throws -> TrackEntity {
        // Stage 2: Retrieve audio-only stream URL
        let stream = try await extractor.extractAudioStream(for: item.id, watchURL: item.originalURL)

        // Stage 3: Download M4A into temporary cache
        let (downloadedTempURL, _) = try await session.download(from: stream.streamURL)
        let stagedTempURL = FileStorageManager.shared.temporaryDirectory
            .appendingPathComponent("art_stage_\(UUID().uuidString.prefix(8)).\(stream.fileExtension)")
        if FileManager.default.fileExists(atPath: stagedTempURL.path) {
            try? FileManager.default.removeItem(at: stagedTempURL)
        }
        try FileManager.default.moveItem(at: downloadedTempURL, to: stagedTempURL)

        defer {
            // Stage 5b: Delete temporary source file
            try? FileManager.default.removeItem(at: stagedTempURL)
        }

        // Stage 4: Transcode to MP3 (when FFmpeg linked) or preserve M4A
        let finalTempURL = try await transcoder.transcodeToPermanentFormat(
            sourceFileURL: stagedTempURL,
            preferredExtension: "mp3",
            bitrateKbps: 320
        )

        // Stage 5a: Move permanent audio into Documents/Downloads
        let moved = try FileStorageManager.shared.moveDownloadedFile(
            from: finalTempURL,
            suggestedTitle: item.title,
            fileExtension: finalTempURL.pathExtension
        )

        return await libraryRepository.registerDownloadedTrack(
            title: item.title,
            artist: item.artistOrChannel,
            album: item.classification.rawValue,
            fileRelativePath: moved.relativePath,
            fileFormat: finalTempURL.pathExtension,
            fileSizeBytes: moved.fileSize
        )
    }
}
