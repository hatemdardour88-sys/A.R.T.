import Foundation
import SwiftData

@MainActor
enum BundledSampleSeeder {
    private static let seededKey = "art.seeded.initialDemoTrack"

    static func seedIfFirstLaunch(modelContext: ModelContext) async {
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }
        UserDefaults.standard.set(true, forKey: seededKey)

        guard let sampleURL = Bundle.main.url(forResource: "ART_Sunset_Demo", withExtension: "wav") else {
            return
        }

        do {
            let copied = try FileStorageManager.shared.copyImportedAudioFile(from: sampleURL)
            let metadata = await AudioMetadataExtractor.extract(from: sampleURL, fallbackTitle: "Sunset Tape (Demo)")
            let track = TrackEntity(
                title: "Sunset Tape (Demo)",
                artist: "A.R.T. Sound Lab",
                album: "Tape 01",
                genre: "Ambient",
                duration: metadata.duration > 0 ? metadata.duration : 10.0,
                fileRelativePath: copied.relativePath,
                sourceKind: .bundledSample,
                fileFormat: copied.fileExtension,
                fileSizeBytes: copied.fileSize
            )
            modelContext.insert(track)

            let playlist = PlaylistEntity(
                name: "Side A Starter",
                summary: "Default retro cassette demo",
                cassetteTemplateRaw: CassetteTemplate.creamClassic.rawValue
            )
            modelContext.insert(playlist)

            let entry = PlaylistEntryEntity(sortIndex: 0, playlist: playlist, track: track)
            modelContext.insert(entry)
            playlist.entries.append(entry)

            try? modelContext.save()
        } catch {
            // Non-fatal if sample cannot be copied
        }
    }
}
