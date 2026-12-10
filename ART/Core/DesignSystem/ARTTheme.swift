import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum ARTColorTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    case defaultTheme = "default"
    case red
    case blue
    case green
    case orange

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .defaultTheme: return "Default"
        case .red: return "Red"
        case .blue: return "Blue"
        case .green: return "Green"
        case .orange: return "Orange"
        }
    }

    var lightAccent: Color {
        switch self {
        case .defaultTheme: return Color(hex: "#C48A47")
        case .red: return Color(hex: "#C94D4D")
        case .blue: return Color(hex: "#477DB8")
        case .green: return Color(hex: "#56845D")
        case .orange: return Color(hex: "#D47A35")
        }
    }

    var darkAccent: Color {
        switch self {
        case .defaultTheme: return Color(hex: "#C68F52")
        case .red: return Color(hex: "#F07170")
        case .blue: return Color(hex: "#75B5F2")
        case .green: return Color(hex: "#85BD8A")
        case .orange: return Color(hex: "#F3A154")
        }
    }

    func accent(for scheme: ColorScheme) -> Color {
        scheme == .dark ? darkAccent : lightAccent
    }

    var iconBaseName: String {
        switch self {
        case .defaultTheme: return "AppIcon"
        case .red: return "AppIconRed"
        case .blue: return "AppIconBlue"
        case .green: return "AppIconGreen"
        case .orange: return "AppIconOrange"
        }
    }
}

struct ARTPalette: Sendable {
    let background: Color
    let elevatedSurface: Color
    let panelSurface: Color
    let windowTitleBar: Color
    let primaryText: Color
    let secondaryText: Color
    let caramelAccent: Color
    let espressoBorder: Color
    let subtleDivider: Color
    let badgeFill: Color
    let successWarm: Color
    let warningAmber: Color
    let errorTerracotta: Color
    let isDark: Bool

    static let light = ARTPalette(
        background: Color(hex: "#F6EFE2"),
        elevatedSurface: Color(hex: "#FFFDF7"),
        panelSurface: Color(hex: "#EFE5D3"),
        windowTitleBar: Color(hex: "#E5D7BE"),
        primaryText: Color(hex: "#16120F"),
        secondaryText: Color(hex: "#5A4334"),
        caramelAccent: Color(hex: "#C48A47"),
        espressoBorder: Color(hex: "#3D2A1E"),
        subtleDivider: Color(hex: "#D5C5AC"),
        badgeFill: Color(hex: "#E8DAC3"),
        successWarm: Color(hex: "#5A7247"),
        warningAmber: Color(hex: "#B5722B"),
        errorTerracotta: Color(hex: "#9E4032"),
        isDark: false
    )

    static let dark = ARTPalette(
        background: Color(hex: "#100D0B"),
        elevatedSurface: Color(hex: "#1C1612"),
        panelSurface: Color(hex: "#261E18"),
        windowTitleBar: Color(hex: "#31261E"),
        primaryText: Color(hex: "#F6EFE4"),
        secondaryText: Color(hex: "#BDA992"),
        caramelAccent: Color(hex: "#C68F52"),
        espressoBorder: Color(hex: "#5B4535"),
        subtleDivider: Color(hex: "#3A2D23"),
        badgeFill: Color(hex: "#2F251E"),
        successWarm: Color(hex: "#7C9763"),
        warningAmber: Color(hex: "#D1934A"),
        errorTerracotta: Color(hex: "#C96152"),
        isDark: true
    )

    static func forColorScheme(_ scheme: ColorScheme) -> ARTPalette {
        scheme == .dark ? .dark : .light
    }

    static func forTheme(_ theme: ARTColorTheme, colorScheme: ColorScheme) -> ARTPalette {
        let base = forColorScheme(colorScheme)
        guard theme != .defaultTheme else { return base }
        let accent = theme.accent(for: colorScheme)
        return ARTPalette(
            background: base.background,
            elevatedSurface: base.elevatedSurface,
            panelSurface: base.panelSurface,
            windowTitleBar: base.windowTitleBar,
            primaryText: base.primaryText,
            secondaryText: base.secondaryText,
            caramelAccent: accent,
            espressoBorder: accent.opacity(colorScheme == .dark ? 0.58 : 0.48),
            subtleDivider: base.subtleDivider,
            badgeFill: accent.opacity(colorScheme == .dark ? 0.18 : 0.13),
            successWarm: base.successWarm,
            warningAmber: base.warningAmber,
            errorTerracotta: base.errorTerracotta,
            isDark: base.isDark
        )
    }
}

private struct ARTPaletteKey: EnvironmentKey {
    static let defaultValue: ARTPalette = .light
}

extension EnvironmentValues {
    var artPalette: ARTPalette {
        get { self[ARTPaletteKey.self] }
        set { self[ARTPaletteKey.self] = newValue }
    }
}

enum ARTFonts {
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .serif)
    }

    static func title(_ size: CGFloat = 18) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func mono(_ size: CGFloat = 12, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func body(_ size: CGFloat = 15, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (246, 239, 226)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }

    var hexString: String {
        let uiColor = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }
}

enum TimeFormatter {
    static func string(from seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }
}
