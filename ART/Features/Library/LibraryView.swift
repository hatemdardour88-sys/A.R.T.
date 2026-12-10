import SwiftData
import SwiftUI

enum LibrarySegment: String, CaseIterable, Identifiable {
    case allSongs = "All Songs"
    case downloaded = "Downloaded"
    case imported = "Imported"
    case recentlyPlayed = "Recent"
    case favorites = "Favorites"
    case albums = "Albums"
    case artists = "Artists"
    case radioFavorites = "Radio"

    var id: String { rawValue }
}

struct LibraryView: View {
    @Environment(\.artPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @ObservedObject var audioEngine: ARTAudioEngine
    @ObservedObject var downloadManager: DownloadManager

    @Query(sort: \TrackEntity.dateAdded, order: .reverse) private var tracks: [TrackEntity]
    @Query(sort: \RadioStationEntity.name) private var stations: [RadioStationEntity]

    @State private var selectedSegment: LibrarySegment = .allSongs
    @State private var showImporter = false
    @State private var showDownloadsSheet = false
    @State private var showRadioSheet = false
    @State private var playlistTargetTrack: TrackEntity?
    @State private var importError: String?
    @State private var isScanningArtwork = false
    @State private var artworkScanProgress = 0
    @State private var artworkScanTotal = 0
    @State private var artworkScanMessage: String?

    private var displayedTracks: [TrackEntity] {
        switch selectedSegment {
        case .allSongs:
            return tracks
        case .downloaded:
            return tracks.filter { $0.sourceKind == .downloadedAudio }
        case .imported:
            return tracks.filter { $0.sourceKind == .importedFile }
        case .recentlyPlayed:
            return tracks
                .filter { $0.lastPlayedAt != nil }
                .sorted { ($0.lastPlayedAt ?? .distantPast) > ($1.lastPlayedAt ?? .distantPast) }
        case .favorites:
            return tracks.filter(\.isFavorite)
        case .albums, .artists, .radioFavorites:
            return []
        }
    }

    private var groupedAlbums: [(name: String, tracks: [TrackEntity])] {
        let grouped = Dictionary(grouping: tracks, by: \.album)
        return grouped.keys.sorted().map { ($0, grouped[$0] ?? []) }
    }

    private var groupedArtists: [(name: String, tracks: [TrackEntity])] {
        let grouped = Dictionary(grouping: tracks, by: \.artist)
        return grouped.keys.sorted().map { ($0, grouped[$0] ?? []) }
    }

    private var favoriteStations: [RadioStationEntity] {
        stations.filter(\.isFavorite)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()

                VStack(spacing: 10) {
                    // Horizontal category tabs
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(LibrarySegment.allCases) { segment in
                                Button {
                                    selectedSegment = segment
                                } label: {
                                    RetroBadge(text: segment.rawValue, highlighted: selectedSegment == segment)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.top, 8)

                    if let importError {
                        RetroWindowPanel(title: "Import Error") {
                            Text(importError)
                                .font(ARTFonts.mono(11))
                                .foregroundStyle(palette.errorTerracotta)
                        }
                        .padding(.horizontal)
                    }

                    if isScanningArtwork || artworkScanMessage != nil {
                        RetroWindowPanel(title: "Artwork Scanner", badge: isScanningArtwork ? "\(artworkScanProgress)/\(artworkScanTotal)" : "COMPLETE") {
                            VStack(alignment: .leading, spacing: 7) {
                                if isScanningArtwork {
                                    ProgressView(value: Double(artworkScanProgress), total: Double(max(artworkScanTotal, 1)))
                                        .tint(palette.caramelAccent)
                                    Text("Finding missing covers and updating track metadata…")
                                        .font(ARTFonts.body(11))
                                        .foregroundStyle(palette.secondaryText)
                                } else if let artworkScanMessage {
                                    Text(artworkScanMessage)
                                        .font(ARTFonts.body(11))
                                        .foregroundStyle(palette.primaryText)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    ScrollView {
                        VStack(spacing: 10) {
                            switch selectedSegment {
                            case .albums:
                                if groupedAlbums.isEmpty {
                                    emptyLibraryView
                                } else {
                                    ForEach(groupedAlbums, id: \.name) { album in
                                        RetroWindowPanel(title: album.name, badge: "\(album.tracks.count) tracks") {
                                            VStack(spacing: 8) {
                                                ForEach(album.tracks) { track in
                                                    row(for: track, contextList: album.tracks)
                                                }
                                            }
                                        }
                                    }
                                }
                            case .artists:
                                if groupedArtists.isEmpty {
                                    emptyLibraryView
                                } else {
                                    ForEach(groupedArtists, id: \.name) { artist in
                                        RetroWindowPanel(title: artist.name, badge: "\(artist.tracks.count) tracks") {
                                            VStack(spacing: 8) {
                                                ForEach(artist.tracks) { track in
                                                    row(for: track, contextList: artist.tracks)
                                                }
                                            }
                                        }
                                    }
                                }
                            case .radioFavorites:
                                if favoriteStations.isEmpty {
                                    RetroEmptyStateView(
                                        systemImage: "radio",
                                        title: "No Favorite Stations",
                                        message: "Star stations in Radio Mode to pin them here.",
                                        buttonTitle: "Open Radio Mode"
                                    ) {
                                        showRadioSheet = true
                                    }
                                } else {
                                    ForEach(favoriteStations) { station in
                                        Button {
                                            audioEngine.playRadioStation(station)
                                        } label: {
                                            RetroWindowPanel(title: station.genre.rawValue, badge: station.mood?.rawValue) {
                                                HStack {
                                                    Image(systemName: "radio")
                                                        .foregroundStyle(palette.caramelAccent)
                                                    VStack(alignment: .leading, spacing: 2) {
                                                        Text(station.name)
                                                            .font(ARTFonts.body(15, weight: .bold))
                                                            .foregroundStyle(palette.primaryText)
                                                        Text(station.tagline)
                                                            .font(ARTFonts.body(12))
                                                            .foregroundStyle(palette.secondaryText)
                                                    }
                                                    Spacer()
                                                    Image(systemName: "play.fill")
                                                        .foregroundStyle(palette.caramelAccent)
                                                }
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            default:
                                if displayedTracks.isEmpty {
                                    emptyLibraryView
                                } else {
                                    ForEach(displayedTracks) { track in
                                        row(for: track, contextList: displayedTracks)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 84)
                    }
                }
            }
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showDownloadsSheet = true
                    } label: {
                        Label("Downloads", systemImage: "arrow.down.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await scanMissingArtwork() }
                    } label: {
                        Label("Find Artwork", systemImage: "sparkles")
                    }
                    .disabled(isScanningArtwork || tracks.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showImporter = true
                    } label: {
                        Label("Import", systemImage: "folder.badge.plus")
                    }
                }
            }
            .artAudioFileImporter(isPresented: $showImporter) { urls in
                Task {
                    do {
                        importError = nil
                        let repo = LibraryRepository(modelContext: modelContext)
                        _ = try await repo.importAudioFiles(urls: urls)
                    } catch {
                        importError = error.localizedDescription
                    }
                }
            }
            .sheet(isPresented: $showDownloadsSheet) {
                DownloadsView(downloadManager: downloadManager)
            }
            .sheet(isPresented: $showRadioSheet) {
                RadioView(audioEngine: audioEngine)
            }
            .sheet(item: $playlistTargetTrack) { track in
                AddToPlaylistSheet(track: track)
            }
        }
    }

    @MainActor
    private func scanMissingArtwork() async {
        guard !isScanningArtwork else { return }

        let candidates = tracks.filter { track in
            guard let artworkURL = track.artworkURL else { return true }
            return !FileManager.default.fileExists(atPath: artworkURL.path)
        }

        guard !candidates.isEmpty else {
            artworkScanMessage = "Every track already has artwork."
            return
        }

        isScanningArtwork = true
        artworkScanMessage = nil
        artworkScanProgress = 0
        artworkScanTotal = candidates.count

        var updatedCount = 0
        var embeddedCount = 0
        var notFoundCount = 0

        for track in candidates {
            // MusicBrainz requests are intentionally spaced to respect its public API rate limit.
            try? await Task.sleep(nanoseconds: 1_100_000_000)

            do {
                let imageData = try await ArtworkMetadataService.fetchArtwork(
                    title: track.title,
                    artist: track.artist,
                    album: track.album
                )
                let relativePath = try FileStorageManager.shared.saveArtworkData(
                    imageData,
                    fileNamePrefix: "cover"
                )
                track.artworkRelativePath = relativePath
                updatedCount += 1

                if track.fileFormat.lowercased() == "mp3", let fileURL = track.fileURL {
                    do {
                        try MP3ArtworkEmbedder.embedJPEG(imageData, in: fileURL)
                        embeddedCount += 1
                    } catch {
                        // The in-app cover remains available even if the source file cannot be rewritten.
                    }
                }
            } catch {
                notFoundCount += 1
            }

            artworkScanProgress += 1
        }

        try? modelContext.save()
        isScanningArtwork = false
        artworkScanMessage = "Added artwork to \(updatedCount) tracks. Embedded it into \(embeddedCount) MP3 files. \(notFoundCount) had no confident match."
    }

    private var emptyLibraryView: some View {
        RetroEmptyStateView(
            systemImage: "music.note.house",
            title: "No Audio Tracks",
            message: "Use the Import button to pick MP3, M4A, WAV, or FLAC files from the iOS Files app.",
            buttonTitle: "Import from Files"
        ) {
            showImporter = true
        }
    }

    @ViewBuilder
    private func row(for track: TrackEntity, contextList: [TrackEntity]) -> some View {
        TrackRowView(
            track: track,
            isCurrent: audioEngine.currentItem?.id == track.id,
            onPlay: { audioEngine.playTrack(track, in: contextList) },
            onToggleFavorite: { LibraryRepository(modelContext: modelContext).toggleFavorite(track: track) },
            onPlayNext: { audioEngine.enqueueNext(track) },
            onAddToQueue: { audioEngine.appendToQueue(track) },
            onAddToPlaylist: { playlistTargetTrack = track },
            onDelete: {
                LibraryRepository(modelContext: modelContext).deleteTrack(track)
            }
        )
    }
}
