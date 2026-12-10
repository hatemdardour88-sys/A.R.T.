import SwiftData
import SwiftUI

struct DownloadsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.artPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @ObservedObject var downloadManager: DownloadManager

    @State private var showAddURLSheet = false
    @State private var urlInput = ""
    @State private var titleInput = ""
    @State private var artistInput = ""
    @State private var storage = FileStorageManager.shared.calculateStorageBreakdown()

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()

                ScrollView {
                    VStack(spacing: 14) {
                        RetroWindowPanel(title: "Offline Storage", badge: FileStorageManager.formatByteCount(storage.totalBytes)) {
                            VStack(alignment: .leading, spacing: 6) {
                                storageRow("Imported Library", storage.libraryAudioBytes)
                                storageRow("Downloaded Audio", storage.downloadsBytes)
                                storageRow("Artwork & Covers", storage.artworkBytes + storage.playlistCoversBytes)
                                storageRow("Temporary Cache", storage.tempCacheBytes)

                                HStack {
                                    Button("Clean Temp Cache") {
                                        FileStorageManager.shared.clearTemporaryCache()
                                        storage = FileStorageManager.shared.calculateStorageBreakdown()
                                    }
                                    .buttonStyle(RetroButtonStyle())

                                    Spacer()

                                    Button("Add Audio URL") {
                                        showAddURLSheet = true
                                    }
                                    .buttonStyle(RetroButtonStyle(prominent: true))
                                }
                                .padding(.top, 6)
                            }
                        }

                        if let error = downloadManager.lastError {
                            RetroWindowPanel(title: "Download Notice") {
                                Text(error)
                                    .font(ARTFonts.mono(11))
                                    .foregroundStyle(palette.errorTerracotta)
                            }
                        }

                        if downloadManager.tasks.isEmpty {
                            RetroEmptyStateView(
                                systemImage: "arrow.down.circle",
                                title: "No Downloads Yet",
                                message: "Download authorized MP3/M4A audio URLs for offline playback without internet access."
                            )
                        } else {
                            ForEach(downloadManager.tasks) { task in
                                RetroWindowPanel(title: task.title, badge: task.status.rawValue.uppercased()) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("\(task.artist) • \(task.fileFormat.uppercased())")
                                            .font(ARTFonts.mono(11))
                                            .foregroundStyle(palette.secondaryText)

                                        ProgressView(value: task.progress)
                                            .tint(palette.caramelAccent)

                                        HStack {
                                            Text("\(FileStorageManager.formatByteCount(task.bytesDownloaded)) / \(task.totalBytes > 0 ? FileStorageManager.formatByteCount(task.totalBytes) : "--")")
                                                .font(ARTFonts.mono(10))
                                                .foregroundStyle(palette.secondaryText)
                                            Spacer()
                                            Text("\(Int(round(task.progress * 100)))%")
                                                .font(ARTFonts.mono(10, weight: .bold))
                                        }

                                        if let msg = task.errorMessage {
                                            Text(msg)
                                                .font(ARTFonts.mono(10))
                                                .foregroundStyle(palette.errorTerracotta)
                                        }

                                        HStack(spacing: 8) {
                                            switch task.status {
                                            case .downloading:
                                                Button("Pause") { downloadManager.pauseDownload(task) }
                                                    .buttonStyle(RetroButtonStyle())
                                                Button("Cancel") { downloadManager.cancelDownload(task) }
                                                    .buttonStyle(RetroButtonStyle())
                                            case .paused:
                                                Button("Resume") { downloadManager.resumeDownload(task) }
                                                    .buttonStyle(RetroButtonStyle(prominent: true))
                                                Button("Cancel") { downloadManager.cancelDownload(task) }
                                                    .buttonStyle(RetroButtonStyle())
                                            case .failed, .cancelled:
                                                Button("Retry") { downloadManager.retryDownload(task) }
                                                    .buttonStyle(RetroButtonStyle(prominent: true))
                                            case .queued, .completed:
                                                EmptyView()
                                            }

                                            Spacer()

                                            Button(role: .destructive) {
                                                downloadManager.deleteDownload(task)
                                                storage = FileStorageManager.shared.calculateStorageBreakdown()
                                            } label: {
                                                Image(systemName: "trash")
                                            }
                                            .buttonStyle(RetroButtonStyle())
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Downloads")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showAddURLSheet) {
                NavigationStack {
                    Form {
                        Section("Authorized Direct Audio URL") {
                            TextField("https://example.com/track.mp3", text: $urlInput)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.URL)
                            TextField("Track Title", text: $titleInput)
                            TextField("Artist", text: $artistInput)
                        }
                    }
                    .navigationTitle("New Download")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showAddURLSheet = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Download") {
                                if let url = URL(string: urlInput.trimmingCharacters(in: .whitespacesAndNewlines)) {
                                    downloadManager.enqueueDirectDownload(
                                        url: url,
                                        title: titleInput,
                                        artist: artistInput.isEmpty ? "Unknown Artist" : artistInput
                                    )
                                    urlInput = ""
                                    titleInput = ""
                                    artistInput = ""
                                    showAddURLSheet = false
                                }
                            }
                            .disabled(URL(string: urlInput.trimmingCharacters(in: .whitespacesAndNewlines)) == nil)
                        }
                    }
                }
            }
            .onAppear {
                downloadManager.reloadTasks()
                storage = FileStorageManager.shared.calculateStorageBreakdown()
            }
        }
    }

    private func storageRow(_ label: String, _ bytes: Int64) -> some View {
        HStack {
            Text(label)
                .font(ARTFonts.body(13))
                .foregroundStyle(palette.primaryText)
            Spacer()
            Text(FileStorageManager.formatByteCount(bytes))
                .font(ARTFonts.mono(12, weight: .bold))
                .foregroundStyle(palette.secondaryText)
        }
    }
}
