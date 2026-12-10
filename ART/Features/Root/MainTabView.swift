import SwiftUI

struct MainTabView: View {
    @Environment(\.artPalette) private var palette
    @EnvironmentObject private var appState: AppState
    @ObservedObject var audioEngine: ARTAudioEngine
    @ObservedObject var downloadManager: DownloadManager
    @Namespace private var tabAnimation

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                ZStack {
                    screen(for: appState.selectedTab)
                        .id(appState.selectedTab)
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

                if audioEngine.currentItem != nil {
                    MiniPlayerBar(audioEngine: audioEngine) {
                        withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) {
                            appState.isPlayerPresented = true
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 7)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                customTabBar
            }

            if appState.isPlayerPresented {
                FullPlayerView(audioEngine: audioEngine)
                    .environmentObject(appState)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(2)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .animation(.spring(response: 0.38, dampingFraction: 0.84), value: appState.selectedTab)
        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: appState.isPlayerPresented)
    }

    @ViewBuilder
    private func screen(for tab: ARTTab) -> some View {
        switch tab {
        case .home:
            HomeView(audioEngine: audioEngine)
        case .search:
            SearchView(audioEngine: audioEngine)
        case .library:
            LibraryView(audioEngine: audioEngine, downloadManager: downloadManager)
        case .playlists:
            PlaylistsView(audioEngine: audioEngine)
        case .settings:
            SettingsView(audioEngine: audioEngine, downloadManager: downloadManager)
        }
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            tabButton(.home, title: "Home", symbol: "house.fill")
            tabButton(.search, title: "Search", symbol: "magnifyingglass")
            tabButton(.library, title: "Library", symbol: "music.note.list")
            tabButton(.playlists, title: "Playlists", symbol: "rectangle.stack.fill")
            tabButton(.settings, title: "Settings", symbol: "slider.horizontal.3")
        }
        .padding(.top, 10)
        .padding(.bottom, 7)
        .background {
            palette.elevatedSurface
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(palette.espressoBorder.opacity(0.55))
                        .frame(height: 1)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func tabButton(_ tab: ARTTab, title: String, symbol: String) -> some View {
        let isSelected = appState.selectedTab == tab
        return Button {
            guard appState.selectedTab != tab else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.72)) {
                appState.selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .symbolEffect(.bounce, value: isSelected)
                    .frame(height: 22)
                Text(title)
                    .font(ARTFonts.mono(9, weight: isSelected ? .bold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? palette.caramelAccent : palette.secondaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 3)
            .contentShape(Rectangle())
            .background {
                if isSelected {
                    Capsule()
                        .fill(palette.caramelAccent.opacity(0.12))
                        .padding(.horizontal, 7)
                        .matchedGeometryEffect(id: "active-tab-pill", in: tabAnimation)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
