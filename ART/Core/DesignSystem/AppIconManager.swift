import SwiftUI
import UIKit

enum AppIconChoice: String, CaseIterable, Identifiable, Codable, Sendable {
    case auto = "auto"
    case light = "AppIcon"
    case dark = "AppIconDark"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto: return "Automatic (Match Theme)"
        case .light: return "Light Cream Icon"
        case .dark: return "Dark Espresso Icon"
        }
    }

    var alternateIconName: String? {
        switch self {
        case .auto, .light: return nil
        case .dark: return "AppIconDark"
        }
    }
}

@MainActor
final class AppIconManager: ObservableObject {
    static let shared = AppIconManager()

    @Published private(set) var currentAlternateIconName: String?
    @Published private(set) var lastIconError: String?

    private init() {
        currentAlternateIconName = UIApplication.shared.alternateIconName
    }

    func applyIcon(choice: AppIconChoice, effectiveColorScheme: ColorScheme) {
        let targetIconName: String?
        switch choice {
        case .auto:
            targetIconName = effectiveColorScheme == .dark ? "AppIconDark" : nil
        case .light:
            targetIconName = nil
        case .dark:
            targetIconName = "AppIconDark"
        }

        guard UIApplication.shared.supportsAlternateIcons else { return }
        guard UIApplication.shared.alternateIconName != targetIconName else {
            currentAlternateIconName = targetIconName
            return
        }

        UIApplication.shared.setAlternateIconName(targetIconName) { [weak self] error in
            Task { @MainActor in
                if let error {
                    self?.lastIconError = error.localizedDescription
                } else {
                    self?.lastIconError = nil
                    self?.currentAlternateIconName = UIApplication.shared.alternateIconName
                }
            }
        }
    }
}
