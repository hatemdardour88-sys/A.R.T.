import SwiftData
import SwiftUI

enum SearchScope: String, CaseIterable, Identifiable {
    case local = "Local Library"
    case youtubeDiscovery = "YouTube Music"

    var id: String { rawValue }
}

struct SearchView: View {
    @Environment(\.artPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @ObservedObject var audioEngine: ARTAudioEngine

    @Query(sort: \TrackEntity.title) private var tracks: [TrackEntity]
    @Query(sort: \PlaylistEntity.name) private var playlists: [PlaylistEntity]
    @Query(sort: \RadioStationEntity.name) private var stations: [RadioStationEntity]

    @State private var scope: SearchScope = .local
    @State private var query: String = ""
    @State private var ytCategory: MusicSearchCategory = .allMusic
    @State private var ytResults: [DiscoveredMusicItem] = []
    @State private var isSearching = false
    @State private var searchError: String?
    @State private var pipelineStatusByID: [String: String] = [:]

    private let youtubeClient = YouTubeDataAPIClient()
    private let pipeline = YouTubeAudioPipeline()

    private var filteredLocalTracks: [TrackEntity] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return tracks }
        return tracks.filter {
            $0.title.lowercased().contains(q)
                || $0.artist.lowercased().contains(q)
                || $0.album.lowercased().contains(q)
                || $0.genre.lowercased().contains(q)
        }
    }

    private var filteredPlaylists: [PlaylistEntity] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return playlists.filter { $0.name.lowercased().contains(q) }
    }

    private var filteredStations: [RadioStationEntity] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return stations.filter {
            $0.name.lowercased().contains(q) || $0.genre.rawValue.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()

                VStack(spacing: 12) {
                    Picker("Search Scope", selection: $scope) {
                        ForEach(SearchScope.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // Search bar
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(palette.caramelAccent)
                        TextField(
                            scope == .local ? "Search local songs, artists, playlists..." : "Search official songs, covers, remixes...",
                            text: $query
                        )
                        .submitLabel(.search)
                        .onSubmit {
                            if scope == .youtubeDiscovery {
                                Task { await runYouTubeSearch() }
                            }
                        }

                        if !query.isEmpty {
                            Button {
                                query = ""
                                ytResults = []
                                searchError = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }

                        if scope == .youtubeDiscovery {
                            Button("Go") {
                                Task { await runYouTubeSearch() }
                            }
                            .buttonStyle(RetroButtonStyle(prominent: true))
                        }
                    }
                    .padding(10)
                    .background(palette.elevatedSurface)
                    .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.5))
                    .padding(.horizontal)

                    if scope == .youtubeDiscovery {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(MusicSearchCategory.allCases) { cat in
                                    Button {
                                        ytCategory = cat
                                        if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                            Task { await runYouTubeSearch() }
                                        }
                                    } label: {
                                        RetroBadge(text: cat.rawValue, highlighted: ytCategory == cat)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    ScrollView {
                        VStack(spacing: 14) {
                            if scope == .local {
                                localResultsView
                            } else {
                                youtubeResultsView
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 80)
                    }
                }
                .padding(.top, 8)
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    @ViewBuilder
    private var localResultsView: some View {
        if !filteredPlaylists.isEmpty {
            RetroWindowPanel(title: "Playlists", badge: "\(filteredPlaylists.count)") {
                VStack(spacing: 8) {
                    ForEach(filteredPlaylists) { playlist in
                        Button {
                            audioEngine.playPlaylist(playlist)
                        } label: {
                            HStack {
                                Image(systemName: "cassette")
                                    .foregroundStyle(palette.caramelAccent)
                                Text(playlist.name)
                                    .font(ARTFonts.body(14, weight: .semibold))
                                    .foregroundStyle(palette.primaryText)
                                Spacer()
                                Text("\(playlist.orderedTracks.count) tracks")
                                    .font(ARTFonts.mono(11))
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }

        if !filteredStations.isEmpty {
            RetroWindowPanel(title: "Radio Stations", badge: "\(filteredStations.count)") {
                VStack(spacing: 8) {
                    ForEach(filteredStations) { station in
                        Button {
                            audioEngine.playRadioStation(station)
                        } label: {
                            HStack {
                                Image(systemName: "radio")
                                    .foregroundStyle(palette.caramelAccent)
                                Text(station.name)
                                    .font(ARTFonts.body(14, weight: .semibold))
                                    .foregroundStyle(palette.primaryText)
                                Spacer()
                                RetroBadge(text: station.genre.rawValue)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }

        if filteredLocalTracks.isEmpty {
            RetroEmptyStateView(
                systemImage: "music.note",
                title: "No Local Matches",
                message: "Import MP3/M4A files in Library or switch to YouTube Music Discovery."
            )
        } else {
            VStack(spacing: 8) {
                ForEach(filteredLocalTracks) { track in
                    TrackRowView(
                        track: track,
                        isCurrent: audioEngine.currentItem?.id == track.id,
                        onPlay: { audioEngine.playTrack(track, in: filteredLocalTracks) },
                        onToggleFavorite: { LibraryRepository(modelContext: modelContext).toggleFavorite(track: track) },
                        onPlayNext: { audioEngine.enqueueNext(track) },
                        onAddToQueue: { audioEngine.appendToQueue(track) }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var youtubeResultsView: some View {
        RetroWindowPanel(title: "Music-Only Discovery Filter", badge: "STRICT") {
            Text("Filters results via the official YouTube Music category and metadata classifier to classify Original Songs, Covers, and Remixes while excluding tutorials, reactions, vlogs, reviews, and gaming videos.")
                .font(ARTFonts.body(12))
                .foregroundStyle(palette.secondaryText)
        }

        if !youtubeClient.isConfigured {
            RetroEmptyStateView(
                systemImage: "key.fill",
                title: "YouTube API Key Optional",
                message: "Add a YouTube Data API v3 key in Settings > Integrations to enable live YouTube music discovery. Local playback & library work completely offline without a key."
            )
        } else if isSearching {
            ProgressView("Filtering verified music tracks...")
                .padding(.vertical, 30)
        } else if let searchError {
            RetroWindowPanel(title: "Search Notice") {
                Text(searchError)
                    .font(ARTFonts.mono(12))
                    .foregroundStyle(palette.errorTerracotta)
            }
        } else if ytResults.isEmpty {
            RetroEmptyStateView(
                systemImage: "music.quarternote.3",
                title: "Discover Music",
                message: "Enter an artist or song title and press Go. Ambiguous or non-music videos are automatically excluded."
            )
        } else {
            ForEach(ytResults) { item in
                RetroWindowPanel(title: item.classification.rawValue, badge: item.formattedDuration) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top, spacing: 12) {
                            AsyncImage(url: item.thumbnailURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image.resizable().scaledToFill()
                                default:
                                    ZStack {
                                        palette.panelSurface
                                        Image(systemName: "music.note")
                                            .foregroundStyle(palette.caramelAccent)
                                    }
                                }
                            }
                            .frame(width: 72, height: 54)
                            .clipped()
                            .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                    .font(ARTFonts.body(14, weight: .bold))
                                    .foregroundStyle(palette.primaryText)
                                    .lineLimit(2)
                                Text(item.artistOrChannel)
                                    .font(ARTFonts.mono(11))
                                    .foregroundStyle(palette.secondaryText)
                                HStack(spacing: 6) {
                                    RetroBadge(text: item.classification.rawValue, highlighted: true)
                                    Text("\(Int(round(item.confidenceScore * 100)))% conf.")
                                        .font(ARTFonts.mono(10))
                                        .foregroundStyle(palette.secondaryText)
                                }
                            }
                        }

                        if let status = pipelineStatusByID[item.id] {
                            Text(status)
                                .font(ARTFonts.mono(11))
                                .foregroundStyle(palette.warningAmber)
                        }

                        HStack(spacing: 10) {
                            Button {
                                openURL(item.originalURL)
                            } label: {
                                Label("YouTube Link", systemImage: "arrow.up.right.square")
                            }
                            .buttonStyle(RetroButtonStyle())

                            Button {
                                Task { await runDownloadPipeline(for: item) }
                            } label: {
                                Label("Download", systemImage: "arrow.down.circle")
                            }
                            .buttonStyle(RetroButtonStyle(prominent: true))
                        }
                    }
                }
            }
        }
    }

    private func runYouTubeSearch() async {
        isSearching = true
        searchError = nil
        do {
            ytResults = try await youtubeClient.searchMusic(query: query, category: ytCategory, limit: 25)
            if ytResults.isEmpty {
                searchError = "No high-confidence music results matched '\(query)' in \(ytCategory.rawValue)."
            }
        } catch {
            searchError = error.localizedDescription
            ytResults = []
        }
        isSearching = false
    }

    private func runDownloadPipeline(for item: DiscoveredMusicItem) async {
        pipelineStatusByID[item.id] = "Extracting audio stream..."
        let repo = LibraryRepository(modelContext: modelContext)
        do {
            let track = try await pipeline.executeDownloadPipeline(item: item, libraryRepository: repo)
            pipelineStatusByID[item.id] = "Saved offline: \(track.title)"
        } catch {
            pipelineStatusByID[item.id] = error.localizedDescription
        }
    }
}
