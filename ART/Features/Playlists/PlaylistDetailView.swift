import SwiftData
import SwiftUI

struct PlaylistDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.artPalette) private var palette
    @Environment(\.modelContext) private var modelContext

    @Bindable var playlist: PlaylistEntity
    @ObservedObject var audioEngine: ARTAudioEngine

    @Query(sort: \TrackEntity.title) private var allTracks: [TrackEntity]

    @State private var showAddTracksSheet = false
    @State private var showCoverDesigner = false
    @State private var showRenameAlert = false
    @State private var renameText = ""

    private var entries: [PlaylistEntryEntity] {
        playlist.orderedEntries
    }

    var body: some View {
        ZStack {
            RetroGrainBackground()

            List {
                Section {
                    VStack(spacing: 14) {
                        if let coverURL = playlist.coverImageURL,
                           let data = try? Data(contentsOf: coverURL),
                           let image = UIImage(data: data) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 210)
                                .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.5))
                        } else {
                            CassetteView(
                                title: playlist.name,
                                subtitle: "\(entries.count) TRACKS • \(TimeFormatter.string(from: playlist.totalDuration))",
                                template: playlist.cassetteTemplate,
                                isPlaying: audioEngine.isPlaying && audioEngine.activePlaylistID == playlist.id
                            )
                        }

                        VStack(spacing: 4) {
                            Text(playlist.name)
                                .font(ARTFonts.display(24))
                                .foregroundStyle(palette.primaryText)
                            Text("\(entries.count) tracks • \(TimeFormatter.string(from: playlist.totalDuration))")
                                .font(ARTFonts.mono(11))
                                .foregroundStyle(palette.secondaryText)
                        }

                        HStack(spacing: 10) {
                            Button {
                                audioEngine.playPlaylist(playlist, shuffled: false)
                            } label: {
                                Label("Play", systemImage: "play.fill")
                            }
                            .buttonStyle(RetroButtonStyle(prominent: true))
                            .disabled(entries.isEmpty)

                            Button {
                                audioEngine.playPlaylist(playlist, shuffled: true)
                            } label: {
                                Label("Shuffle", systemImage: "shuffle")
                            }
                            .buttonStyle(RetroButtonStyle())
                            .disabled(entries.isEmpty)

                            Button {
                                showCoverDesigner = true
                            } label: {
                                Label("Cover", systemImage: "paintbrush")
                            }
                            .buttonStyle(RetroButtonStyle())
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .listRowBackground(Color.clear)
                }

                Section("Tracks") {
                    if entries.isEmpty {
                        Text("This tape has no tracks yet. Tap + to add songs from your library.")
                            .font(ARTFonts.body(13))
                            .foregroundStyle(palette.secondaryText)
                    } else {
                        ForEach(entries) { entry in
                            if let track = entry.track {
                                TrackRowView(
                                    track: track,
                                    isCurrent: audioEngine.currentItem?.id == track.id,
                                    onPlay: {
                                        audioEngine.playTrack(track, in: playlist.orderedTracks, playlist: playlist)
                                    },
                                    onToggleFavorite: {
                                        LibraryRepository(modelContext: modelContext).toggleFavorite(track: track)
                                    },
                                    onPlayNext: { audioEngine.enqueueNext(track) },
                                    onAddToQueue: { audioEngine.appendToQueue(track) }
                                )
                                .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
                                .listRowBackground(Color.clear)
                            }
                        }
                        .onDelete { offsets in
                            LibraryRepository(modelContext: modelContext).removeEntries(at: offsets, from: playlist)
                        }
                        .onMove { source, destination in
                            LibraryRepository(modelContext: modelContext).moveEntries(from: source, to: destination, in: playlist)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(playlist.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                EditButton()
                Button {
                    showAddTracksSheet = true
                } label: {
                    Image(systemName: "plus")
                }
                Menu {
                    Button("Rename Playlist", systemImage: "pencil") {
                        renameText = playlist.name
                        showRenameAlert = true
                    }
                    Button("Design Cover Artwork", systemImage: "paintbrush") {
                        showCoverDesigner = true
                    }
                    Button("Delete Playlist", systemImage: "trash", role: .destructive) {
                        LibraryRepository(modelContext: modelContext).deletePlaylist(playlist)
                        dismiss()
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Rename Playlist", isPresented: $showRenameAlert) {
            TextField("Playlist name", text: $renameText)
            Button("Save") {
                LibraryRepository(modelContext: modelContext).renamePlaylist(playlist, to: renameText)
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showAddTracksSheet) {
            NavigationStack {
                List {
                    ForEach(allTracks) { track in
                        Button {
                            LibraryRepository(modelContext: modelContext).addTracks([track], to: playlist)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title)
                                        .foregroundStyle(palette.primaryText)
                                    Text(track.artist)
                                        .font(.caption)
                                        .foregroundStyle(palette.secondaryText)
                                }
                                Spacer()
                                Image(systemName: "plus.circle")
                                    .foregroundStyle(palette.caramelAccent)
                            }
                        }
                    }
                }
                .navigationTitle("Add Songs")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { showAddTracksSheet = false }
                    }
                }
            }
        }
        .sheet(isPresented: $showCoverDesigner) {
            CoverDesignerView(playlist: playlist)
        }
    }
}
