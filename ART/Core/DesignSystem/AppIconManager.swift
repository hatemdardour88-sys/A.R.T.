import SwiftUI
import UIKit

@MainActor
final class AppIconManager: ObservableObject {
    static let shared = AppIconManager()

    @Published private(set) var currentAlternateIconName: String?
    @Published private(set) var lastIconError: String?

    private init() {
        currentAlternateIconName = UIApplication.shared.alternateIconName
    }

    func applyIcon(theme: ARTColorTheme, colorScheme: ColorScheme) {
        let targetIconName: String?
        if theme == .defaultTheme {
            targetIconName = colorScheme == .dark ? "AppIconDark" : nil
        } else {
            targetIconName = "\(theme.iconBaseName)\(colorScheme == .dark ? "Dark" : "Light")"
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
