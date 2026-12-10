import SwiftData
import SwiftUI

@main
struct ARTApp: App {
    @Environment(\.colorScheme) private var systemColorScheme

    @StateObject private var appState = AppState()
    @StateObject private var audioEngine = ARTAudioEngine()
    @StateObject private var downloadManager = DownloadManager()

    @AppStorage("art.appearance.mode") private var appearanceModeRaw: String = AppearanceMode.system.rawValue
    @AppStorage("art.theme.color") private var colorThemeRaw: String = ARTColorTheme.defaultTheme.rawValue
    @AppStorage("art.visualizer.enabled") private var visualizerEnabled: Bool = true

    let modelContainer: ModelContainer

    init() {
        let schema = Schema([
            TrackEntity.self,
            PlaylistEntity.self,
            PlaylistEntryEntity.self,
            RadioStationEntity.self,
            DownloadTaskEntity.self,
            ListeningEventEntity.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            self.modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Failed to initialize A.R.T. SwiftData container: \(error)")
        }
    }

    private var appearanceMode: AppearanceMode {
        AppearanceMode(rawValue: appearanceModeRaw) ?? .system
    }

    private var effectiveColorScheme: ColorScheme {
        appearanceMode.colorScheme ?? systemColorScheme
    }

    private var colorTheme: ARTColorTheme {
        ARTColorTheme(rawValue: colorThemeRaw) ?? .defaultTheme
    }

    var body: some Scene {
        WindowGroup {
            MainTabView(audioEngine: audioEngine, downloadManager: downloadManager)
                .environmentObject(appState)
                .environment(\.artPalette, ARTPalette.forTheme(colorTheme, colorScheme: effectiveColorScheme))
                .preferredColorScheme(appearanceMode.colorScheme)
                .task {
                    let context = modelContainer.mainContext
                    let repo = LibraryRepository(modelContext: context)
                    audioEngine.attachModelContext(context)
                    audioEngine.visualizer.isEnabled = visualizerEnabled
                    downloadManager.attach(modelContext: context, repository: repo)
                    RadioCatalogService(modelContext: context).seedDefaultStationsIfNeeded()
                    await BundledSampleSeeder.seedIfFirstLaunch(modelContext: context)
                    syncAppIcon()
                }
                .onChange(of: effectiveColorScheme) { _, _ in
                    syncAppIcon()
                }
                .onChange(of: colorThemeRaw) { _, _ in
                    syncAppIcon()
                }
        }
        .modelContainer(modelContainer)
    }

    private func syncAppIcon() {
        let theme = ARTColorTheme(rawValue: colorThemeRaw) ?? .defaultTheme
        AppIconManager.shared.applyIcon(theme: theme, colorScheme: effectiveColorScheme)
    }
}
