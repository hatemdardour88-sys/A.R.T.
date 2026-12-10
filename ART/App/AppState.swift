import Foundation

enum ARTTab: Hashable {
    case home
    case search
    case library
    case playlists
    case settings
}

@MainActor
final class AppState: ObservableObject {
    @Published var selectedTab: ARTTab = .home
    @Published var isPlayerPresented: Bool = false
}
