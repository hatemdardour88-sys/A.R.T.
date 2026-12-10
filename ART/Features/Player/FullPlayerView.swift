import AVKit
import SwiftData
import SwiftUI

enum PlayerVisualMode: String, CaseIterable, Identifiable {
    case artwork = "Artwork"
    case cassette = "Cassette"
    case visualizer = "Visualizer"

    var id: String { rawValue }
}

struct FullPlayerView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.artPalette) private var palette
    @Environment(\.modelContext) private var modelContext

    @ObservedObject var audioEngine: ARTAudioEngine
    @AppStorage("art.visualizer.style") private var visualizerStyleRaw: String = VisualizerStyle.retroBars.rawValue
    @AppStorage("art.cassette.template") private var defaultCassetteRaw: String = CassetteTemplate.creamClassic.rawValue

    @State private var visualMode: PlayerVisualMode = .cassette
    @State private var isScrubbing: Bool = false
    @State private var scrubTime: Double = 0
    @State private var showQueueSheet = false
    @State private var showSleepTimerSheet = false
    @State private var showAddToPlaylist = false

    private var currentTrackEntity: TrackEntity? {
        guard let item = audioEngine.currentItem,
              case .localFile(_, let trackID) = item.kind else { return nil }
        let desc = FetchDescriptor<TrackEntity>(predicate: #Predicate { $0.id == trackID })
        return try? modelContext.fetch(desc).first
    }

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()

                if let item = audioEngine.currentItem {
                    ScrollView {
                        VStack(spacing: 18) {
                            // Custom animated deck selector
                            HStack(spacing: 6) {
                                ForEach(PlayerVisualMode.allCases) { mode in
                                    Button {
                                        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                                            visualMode = mode
                                        }
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: mode == .artwork ? "photo" : (mode == .cassette ? "cassette" : "waveform"))
                                                .font(.system(size: 12, weight: .semibold))
                                            Text(mode.rawValue)
                                                .font(ARTFonts.mono(10, weight: .bold))
                                        }
                                        .foregroundStyle(visualMode == mode ? palette.primaryText : palette.secondaryText)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 11)
                                        .background {
                                            if visualMode == mode {
                                                Capsule().fill(palette.caramelAccent.opacity(0.18))
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(5)
                            .background(palette.panelSurface, in: Capsule())
                            .overlay(Capsule().stroke(palette.espressoBorder.opacity(0.45), lineWidth: 1))

                            // Primary Visual Deck
                            Group {
                                switch visualMode {
                                case .artwork:
                                    artworkDeck(for: item)
                                case .cassette:
                                    RetroWindowPanel(title: "Cassette Deck", badge: item.sourceLabel) {
                                        CassetteView(
                                            title: item.title,
                                            subtitle: item.artist,
                                            template: CassetteTemplate(rawValue: defaultCassetteRaw) ?? .creamClassic,
                                            isPlaying: audioEngine.isPlaying,
                                            progress: audioEngine.duration > 0 ? audioEngine.currentTime / audioEngine.duration : 0.25
                                        )
                                    }
                                case .visualizer:
                                    VisualizerView(
                                        analyzer: audioEngine.visualizer,
                                        style: VisualizerStyle(rawValue: visualizerStyleRaw) ?? .retroBars,
                                        isPlaying: audioEngine.isPlaying,
                                        isLiveStream: item.isLiveStream
                                    )
                                }
                            }
                            .id(visualMode)
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                            .animation(.spring(response: 0.38, dampingFraction: 0.82), value: visualMode)

                            // Track Title, Artist, Favorite
                            RetroWindowPanel(title: "Now Playing", badge: item.genre.uppercased()) {
                                HStack(alignment: .center, spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.title)
                                            .font(ARTFonts.display(22))
                                            .foregroundStyle(palette.primaryText)
                                            .lineLimit(2)
                                        Text("\(item.artist) • \(item.album)")
                                            .font(ARTFonts.body(14))
                                            .foregroundStyle(palette.secondaryText)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    if let track = currentTrackEntity {
                                        Button {
                                            LibraryRepository(modelContext: modelContext).toggleFavorite(track: track)
                                        } label: {
                                            Image(systemName: track.isFavorite ? "heart.fill" : "heart")
                                                .font(.system(size: 22))
                                                .foregroundStyle(track.isFavorite ? palette.caramelAccent : palette.secondaryText)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            // Scrubber & Progress
                            if !item.isLiveStream {
                                VStack(spacing: 6) {
                                    Slider(
                                        value: Binding(
                                            get: { isScrubbing ? scrubTime : audioEngine.currentTime },
                                            set: { newVal in
                                                isScrubbing = true
                                                scrubTime = newVal
                                            }
                                        ),
                                        in: 0...max(1, audioEngine.duration),
                                        onEditingChanged: { editing in
                                            if !editing {
                                                audioEngine.seek(to: scrubTime)
                                                isScrubbing = false
                                            }
                                        }
                                    )
                                    .tint(palette.caramelAccent)

                                    HStack {
                                        Text(TimeFormatter.string(from: isScrubbing ? scrubTime : audioEngine.currentTime))
                                            .font(ARTFonts.mono(11))
                                            .foregroundStyle(palette.secondaryText)
                                        Spacer()
                                        Text("-\(TimeFormatter.string(from: max(0, audioEngine.duration - (isScrubbing ? scrubTime : audioEngine.currentTime))))")
                                            .font(ARTFonts.mono(11))
                                            .foregroundStyle(palette.secondaryText)
                                    }
                                }
                            } else {
                                HStack {
                                    RetroBadge(text: "LIVE STREAM", highlighted: true)
                                    Spacer()
                                    Text("Continuous Radio Output")
                                        .font(ARTFonts.mono(11))
                                        .foregroundStyle(palette.secondaryText)
                                }
                            }

                            // Transport Controls
                            HStack(spacing: 18) {
                                Button {
                                    audioEngine.toggleShuffle()
                                } label: {
                                    Image(systemName: "shuffle")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(audioEngine.isShuffled ? palette.caramelAccent : palette.secondaryText)
                                }
                                .disabled(item.isLiveStream)

                                Button {
                                    audioEngine.previousTrack()
                                } label: {
                                    Image(systemName: "backward.fill")
                                        .font(.system(size: 24))
                                        .foregroundStyle(palette.primaryText)
                                        .frame(width: 48, height: 48)
                                        .background(palette.panelSurface)
                                        .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.5))
                                }
                                .disabled(item.isLiveStream)

                                Button {
                                    audioEngine.togglePlayPause()
                                } label: {
                                    Image(systemName: audioEngine.isPlaying ? "pause.fill" : "play.fill")
                                        .font(.system(size: 28, weight: .bold))
                                        .foregroundStyle(Color(hex: "#FFFDF7"))
                                        .frame(width: 68, height: 68)
                                        .background(palette.caramelAccent)
                                        .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 2))
                                        .background(Rectangle().fill(palette.espressoBorder).offset(x: 3, y: 3))
                                        .symbolEffect(.bounce, value: audioEngine.isPlaying)
                                }

                                Button {
                                    audioEngine.nextTrack()
                                } label: {
                                    Image(systemName: "forward.fill")
                                        .font(.system(size: 24))
                                        .foregroundStyle(palette.primaryText)
                                        .frame(width: 48, height: 48)
                                        .background(palette.panelSurface)
                                        .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.5))
                                }
                                .disabled(item.isLiveStream)

                                Button {
                                    audioEngine.cycleRepeatMode()
                                } label: {
                                    Image(systemName: audioEngine.repeatMode.systemImage)
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(audioEngine.repeatMode == .off ? palette.secondaryText : palette.caramelAccent)
                                }
                                .disabled(item.isLiveStream)
                            }
                            .padding(.vertical, 4)

                            // Utility Strip: AirPlay, Sleep Timer, Queue, Playlist
                            HStack(spacing: 10) {
                                AirPlayRouteButton()
                                    .frame(width: 42, height: 38)
                                    .background(palette.panelSurface)
                                    .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.2))

                                Button {
                                    showSleepTimerSheet = true
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "moon.zzz")
                                        if let remaining = audioEngine.sleepTimerRemaining {
                                            Text(TimeFormatter.string(from: remaining))
                                        } else {
                                            Text("Sleep")
                                        }
                                    }
                                    .font(ARTFonts.mono(11, weight: .bold))
                                }
                                .buttonStyle(RetroButtonStyle(prominent: audioEngine.sleepTimerRemaining != nil))

                                Button {
                                    showQueueSheet = true
                                } label: {
                                    Label("Queue (\(audioEngine.queue.count))", systemImage: "list.bullet")
                                        .font(ARTFonts.mono(11, weight: .bold))
                                }
                                .buttonStyle(RetroButtonStyle())

                                if currentTrackEntity != nil {
                                    Button {
                                        showAddToPlaylist = true
                                    } label: {
                                        Image(systemName: "plus.rectangle.on.folder")
                                            .font(.system(size: 14, weight: .bold))
                                    }
                                    .buttonStyle(RetroButtonStyle())
                                }
                            }

                            if let error = audioEngine.lastError {
                                RetroWindowPanel(title: "Playback Notice") {
                                    Text(error)
                                        .font(ARTFonts.mono(11))
                                        .foregroundStyle(palette.errorTerracotta)
                                }
                            }
                        }
                        .padding()
                    }
                } else {
                    RetroEmptyStateView(
                        systemImage: "cassette",
                        title: "Nothing Playing",
                        message: "Select an imported MP3, playlist, or radio station to start playback."
                    )
                    .padding()
                }
            }
            .navigationTitle("Now Playing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) {
                            appState.isPlayerPresented = false
                        }
                    }
                        .font(ARTFonts.mono(12, weight: .bold))
                }
            }
            .sheet(isPresented: $showQueueSheet) {
                QueueSheetView(audioEngine: audioEngine)
            }
            .sheet(isPresented: $showSleepTimerSheet) {
                SleepTimerSheetView(audioEngine: audioEngine)
            }
            .sheet(isPresented: $showAddToPlaylist) {
                if let track = currentTrackEntity {
                    AddToPlaylistSheet(track: track)
                }
            }
        }
    }

    @ViewBuilder
    private func artworkDeck(for item: PlaybackItem) -> some View {
        RetroWindowPanel(title: "Album Cover", badge: item.sourceLabel) {
            Group {
                if let url = item.artworkURL,
                   let data = try? Data(contentsOf: url),
                   let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        palette.panelSurface
                        VStack(spacing: 10) {
                            Image(systemName: item.isLiveStream ? "radio" : "waveform")
                                .font(.system(size: 56))
                                .foregroundStyle(palette.caramelAccent)
                            Text(item.album)
                                .font(ARTFonts.mono(12, weight: .bold))
                                .foregroundStyle(palette.secondaryText)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 250)
            .clipped()
            .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.5))
        }
    }
}

struct AirPlayRouteButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.prioritizesVideoDevices = false
        picker.tintColor = UIColor(Color(hex: "#C48A47"))
        picker.activeTintColor = UIColor(Color(hex: "#4E3629"))
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

struct QueueSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.artPalette) private var palette
    @ObservedObject var audioEngine: ARTAudioEngine

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(audioEngine.queue.enumerated()), id: \.element.id) { index, item in
                    Button {
                        audioEngine.jumpToQueueIndex(index)
                    } label: {
                        HStack {
                            if index == audioEngine.currentIndex {
                                Image(systemName: "speaker.wave.2.fill")
                                    .foregroundStyle(palette.caramelAccent)
                            } else {
                                Text("\(index + 1)")
                                    .font(ARTFonts.mono(11))
                                    .foregroundStyle(palette.secondaryText)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(ARTFonts.body(14, weight: index == audioEngine.currentIndex ? .bold : .regular))
                                    .foregroundStyle(palette.primaryText)
                                Text(item.artist)
                                    .font(ARTFonts.mono(11))
                                    .foregroundStyle(palette.secondaryText)
                            }
                            Spacer()
                            if !item.isLiveStream {
                                Text(TimeFormatter.string(from: item.duration))
                                    .font(ARTFonts.mono(11))
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }
                    }
                }
                .onDelete { offsets in
                    audioEngine.removeQueueItem(at: offsets)
                }
                .onMove { source, destination in
                    audioEngine.moveQueueItems(from: source, to: destination)
                }
            }
            .navigationTitle("Playback Queue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
            }
        }
    }
}

struct SleepTimerSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.artPalette) private var palette
    @ObservedObject var audioEngine: ARTAudioEngine

    private let presets = [10, 15, 30, 45, 60, 90]

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()
                VStack(spacing: 16) {
                    if let remaining = audioEngine.sleepTimerRemaining {
                        RetroWindowPanel(title: "Timer Active") {
                            HStack {
                                Text("Playback pauses in \(TimeFormatter.string(from: remaining))")
                                    .font(ARTFonts.mono(13, weight: .bold))
                                Spacer()
                                Button("Turn Off") {
                                    audioEngine.setSleepTimer(minutes: nil)
                                    dismiss()
                                }
                                .buttonStyle(RetroButtonStyle())
                            }
                        }
                    }

                    RetroWindowPanel(title: "Select Duration") {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(presets, id: \.self) { minutes in
                                Button("\(minutes) Minutes") {
                                    audioEngine.setSleepTimer(minutes: minutes)
                                    dismiss()
                                }
                                .buttonStyle(RetroButtonStyle(prominent: false))
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Sleep Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
