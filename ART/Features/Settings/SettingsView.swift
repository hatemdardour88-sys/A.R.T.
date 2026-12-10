import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.artPalette) private var palette
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.modelContext) private var modelContext

    @ObservedObject var audioEngine: ARTAudioEngine
    @ObservedObject var downloadManager: DownloadManager

    @AppStorage("art.appearance.mode") private var appearanceModeRaw: String = AppearanceMode.system.rawValue
    @AppStorage("art.theme.color") private var colorThemeRaw: String = ARTColorTheme.defaultTheme.rawValue
    @AppStorage("art.visualizer.enabled") private var visualizerEnabled: Bool = true
    @AppStorage("art.visualizer.style") private var visualizerStyleRaw: String = VisualizerStyle.retroBars.rawValue
    @AppStorage("art.playback.quality") private var audioQuality: String = "Original / Lossless"

    @State private var youtubeAPIKey: String = YouTubeDataAPIClient.resolvedAPIKey()
    @State private var apiKeySavedNotice = false
    @State private var showStatsSheet = false
    @State private var showDownloadsSheet = false
    @State private var showLicenseSheet = false
    @State private var showPrivacySheet = false
    @State private var exportedArchiveURL: URL?
    @State private var storage = FileStorageManager.shared.calculateStorageBreakdown()

    private var appearanceMode: AppearanceMode {
        AppearanceMode(rawValue: appearanceModeRaw) ?? .system
    }

    private var effectiveColorScheme: ColorScheme {
        appearanceMode.colorScheme ?? systemColorScheme
    }

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        // Appearance & Icons
                        RetroWindowPanel(title: "Appearance & Icons") {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Theme Mode")
                                    .font(ARTFonts.mono(11, weight: .bold))
                                    .foregroundStyle(palette.secondaryText)

                                HStack(spacing: 6) {
                                    ForEach(AppearanceMode.allCases) { mode in
                                        let selected = appearanceModeRaw == mode.rawValue
                                        Button {
                                            withAnimation(.spring(response: 0.30, dampingFraction: 0.78)) {
                                                appearanceModeRaw = mode.rawValue
                                            }
                                        } label: {
                                            Text(mode.displayName)
                                                .font(ARTFonts.mono(10, weight: selected ? .bold : .medium))
                                                .foregroundStyle(selected ? palette.primaryText : palette.secondaryText)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 10)
                                                .background(selected ? palette.caramelAccent.opacity(0.18) : Color.clear, in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(4)
                                .background(palette.panelSurface, in: Capsule())
                                .animation(.spring(response: 0.30, dampingFraction: 0.78), value: appearanceModeRaw)

                                Divider()

                                Text("Color Theme")
                                    .font(ARTFonts.mono(11, weight: .bold))
                                    .foregroundStyle(palette.secondaryText)

                                HStack(spacing: 0) {
                                    ForEach(ARTColorTheme.allCases) { theme in
                                        let selected = colorThemeRaw == theme.rawValue
                                        Button {
                                            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                                colorThemeRaw = theme.rawValue
                                            }
                                        } label: {
                                            VStack(spacing: 6) {
                                                Circle()
                                                    .fill(theme.accent(for: effectiveColorScheme))
                                                    .frame(width: 28, height: 28)
                                                    .overlay {
                                                        if selected {
                                                            Image(systemName: "checkmark")
                                                                .font(.system(size: 11, weight: .black))
                                                                .foregroundStyle(Color.white)
                                                        }
                                                    }
                                                    .overlay(Circle().stroke(palette.primaryText.opacity(selected ? 0.55 : 0.12), lineWidth: selected ? 2 : 1))
                                                Text(theme.displayName)
                                                    .font(ARTFonts.mono(8, weight: selected ? .bold : .medium))
                                                    .foregroundStyle(selected ? palette.primaryText : palette.secondaryText)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.75)
                                            }
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(selected ? palette.caramelAccent.opacity(0.10) : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("\(theme.displayName) theme")
                                        .accessibilityAddTraits(selected ? .isSelected : [])
                                    }
                                }
                                .animation(.spring(response: 0.32, dampingFraction: 0.78), value: colorThemeRaw)

                                Text("The app icon automatically matches the selected colour and Light/Dark appearance.")
                                    .font(ARTFonts.body(11))
                                    .foregroundStyle(palette.secondaryText)

                                if let iconError = AppIconManager.shared.lastIconError {
                                    Text(iconError)
                                        .font(ARTFonts.mono(10))
                                        .foregroundStyle(palette.warningAmber)
                                }
                            }
                        }

                        // Playback & Visualizer
                        RetroWindowPanel(title: "Playback & Visualizer") {
                            VStack(alignment: .leading, spacing: 12) {
                                Picker("Audio Quality", selection: $audioQuality) {
                                    Text("Original / Lossless").tag("Original / Lossless")
                                    Text("High (320 kbps)").tag("High (320 kbps)")
                                    Text("Data Saver (128 kbps)").tag("Data Saver (128 kbps)")
                                }

                                Toggle("Shuffle by Default", isOn: $audioEngine.isShuffled)
                                    .tint(palette.caramelAccent)

                                Picker("Repeat Mode", selection: $audioEngine.repeatMode) {
                                    ForEach(RepeatMode.allCases, id: \.self) { mode in
                                        Text(mode.rawValue.capitalized).tag(mode)
                                    }
                                }
                                .pickerStyle(.segmented)

                                Divider()

                                Toggle("Enable Real-Time Visualizer", isOn: $visualizerEnabled)
                                    .tint(palette.caramelAccent)

                                Picker("Visualizer Style", selection: $visualizerStyleRaw) {
                                    ForEach(VisualizerStyle.allCases) { style in
                                        Text(style.rawValue).tag(style.rawValue)
                                    }
                                }
                                .pickerStyle(.menu)
                                .disabled(!visualizerEnabled)
                            }
                        }

                        // Downloads & Storage
                        RetroWindowPanel(title: "Downloads & Storage", badge: FileStorageManager.formatByteCount(storage.totalBytes)) {
                            VStack(alignment: .leading, spacing: 10) {
                                Toggle("Wi-Fi Only Downloads", isOn: $downloadManager.wifiOnlyDownloads)
                                    .tint(palette.caramelAccent)

                                HStack(spacing: 10) {
                                    Button("Download Manager") {
                                        showDownloadsSheet = true
                                    }
                                    .buttonStyle(RetroButtonStyle())

                                    Button("Clean Temp Cache") {
                                        FileStorageManager.shared.clearTemporaryCache()
                                        storage = FileStorageManager.shared.calculateStorageBreakdown()
                                    }
                                    .buttonStyle(RetroButtonStyle())
                                }
                            }
                        }

                        // YouTube Data API Configuration
                        RetroWindowPanel(title: "Integrations (Optional)") {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("YouTube Data API v3 Key")
                                    .font(ARTFonts.mono(11, weight: .bold))
                                    .foregroundStyle(palette.secondaryText)
                                SecureField("Paste API key (stored in Keychain)...", text: $youtubeAPIKey)
                                    .textFieldStyle(.roundedBorder)

                                HStack {
                                    Button("Save Key") {
                                        YouTubeDataAPIClient.saveAPIKey(youtubeAPIKey)
                                        apiKeySavedNotice = true
                                    }
                                    .buttonStyle(RetroButtonStyle(prominent: true))

                                    if apiKeySavedNotice {
                                        Text("Saved to Keychain")
                                            .font(ARTFonts.mono(11))
                                            .foregroundStyle(palette.successWarm)
                                    }
                                }
                            }
                        }

                        // Privacy & Statistics
                        RetroWindowPanel(title: "Privacy & Data Controls") {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("All listening history, playlists, and imported tracks remain strictly local on your device.")
                                    .font(ARTFonts.body(12))
                                    .foregroundStyle(palette.secondaryText)

                                HStack(spacing: 10) {
                                    Button("Listening Stats") {
                                        showStatsSheet = true
                                    }
                                    .buttonStyle(RetroButtonStyle(prominent: true))

                                    Button("Export Portable JSON") {
                                        let repo = LibraryRepository(modelContext: modelContext)
                                        exportedArchiveURL = try? repo.exportPortableArchive()
                                    }
                                    .buttonStyle(RetroButtonStyle())
                                }

                                if let exportedArchiveURL {
                                    ShareLink(item: exportedArchiveURL) {
                                        Label("Share Exported Library JSON", systemImage: "square.and.arrow.up")
                                            .font(ARTFonts.mono(11, weight: .bold))
                                    }
                                }
                            }
                        }

                        // About Application
                        RetroWindowPanel(title: "About A.R.T.", badge: "v1.0.0") {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("A.R.T. — Open-Source Retro Cassette Music Player")
                                    .font(ARTFonts.title(15))
                                    .foregroundStyle(palette.primaryText)
                                Text("Built with native Swift, SwiftUI, AVFoundation, MediaPlayer, and SwiftData. Designed for iOS-first playback with portable cross-platform schemas.")
                                    .font(ARTFonts.body(12))
                                    .foregroundStyle(palette.secondaryText)

                                HStack(spacing: 10) {
                                    Button("MIT License & Credits") { showLicenseSheet = true }
                                        .buttonStyle(RetroButtonStyle())
                                    Button("Privacy Policy") { showPrivacySheet = true }
                                        .buttonStyle(RetroButtonStyle())
                                }
                            }
                        }
                    }
                    .padding()
                    .padding(.bottom, 80)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: appearanceModeRaw) { _, _ in
                syncIcon()
            }
            .onChange(of: colorThemeRaw) { _, _ in
                syncIcon()
            }
            .onChange(of: visualizerEnabled) { _, newValue in
                audioEngine.visualizer.isEnabled = newValue
            }
            .onAppear {
                audioEngine.visualizer.isEnabled = visualizerEnabled
                storage = FileStorageManager.shared.calculateStorageBreakdown()
            }
            .sheet(isPresented: $showStatsSheet) {
                ListeningStatsView()
            }
            .sheet(isPresented: $showDownloadsSheet) {
                DownloadsView(downloadManager: downloadManager)
            }
            .sheet(isPresented: $showLicenseSheet) {
                DocumentationSheetView(
                    title: "License & Credits",
                    bodyText: """
                    A.R.T. Open-Source iOS Music Player
                    Copyright (c) 2026 A.R.T. Contributors
                    Licensed under the MIT License.

                    Original Code & Assets:
                    - All Swift source code, cassette illustrations, cover designer templates, and light/dark A.R.T. app icons are original open-source works.

                    Optional Third-Party Integrations:
                    - YouTube Data API v3 (discovery metadata only; requires user API key).
                    - Optional pluggable Swift packages (YouTubeKit / FFmpegKit) are documented separately under THIRD_PARTY_LICENSES.md and are not bundled into the core unsigned build.
                    """
                )
            }
            .sheet(isPresented: $showPrivacySheet) {
                DocumentationSheetView(
                    title: "Privacy Policy",
                    bodyText: """
                    A.R.T. is designed with local-first privacy:
                    - Zero analytics SDKs, zero tracking, zero user accounts.
                    - Imported audio, playlists, custom cover artwork, and listening statistics stay exclusively inside your device's private app container.
                    - YouTube Data API requests are only sent when you actively perform a YouTube Music Discovery search with an optional API key you configure.
                    """
                )
            }
        }
    }

    private func syncIcon() {
        let theme = ARTColorTheme(rawValue: colorThemeRaw) ?? .defaultTheme
        AppIconManager.shared.applyIcon(theme: theme, colorScheme: effectiveColorScheme)
    }
}

struct DocumentationSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.artPalette) private var palette
    let title: String
    let bodyText: String

    var body: some View {
        NavigationStack {
            ZStack {
                RetroGrainBackground()
                ScrollView {
                    RetroWindowPanel(title: title) {
                        Text(bodyText)
                            .font(ARTFonts.body(13))
                            .foregroundStyle(palette.primaryText)
                    }
                    .padding()
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
