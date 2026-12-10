import SwiftUI

/// Subtle analog grain overlay across screens to evoke 90s print & tape texture.
struct RetroGrainBackground: View {
    @Environment(\.artPalette) private var palette

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            Image("GrainTexture")
                .resizable(resizingMode: .tile)
                .opacity(palette.isDark ? 0.08 : 0.10)
                .blendMode(palette.isDark ? .softLight : .multiply)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }
}

/// 90s desktop-inspired window container with classic title strip, crisp borders, and hard offset shadow.
struct RetroWindowPanel<Content: View>: View {
    @Environment(\.artPalette) private var palette
    let title: String
    var badge: String? = nil
    var padding: CGFloat = 14
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Rectangle()
                        .fill(palette.caramelAccent)
                        .frame(width: 8, height: 8)
                    Rectangle()
                        .stroke(palette.espressoBorder, lineWidth: 1.2)
                        .frame(width: 8, height: 8)
                }

                Text(title.uppercased())
                    .font(ARTFonts.mono(11, weight: .bold))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)

                Spacer()

                if let badge {
                    Text(badge)
                        .font(ARTFonts.mono(10, weight: .semibold))
                        .foregroundStyle(palette.secondaryText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(palette.elevatedSurface)
                        .overlay(
                            Rectangle().stroke(palette.espressoBorder.opacity(0.6), lineWidth: 1)
                        )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.windowTitleBar)
            .overlay(
                Rectangle()
                    .frame(height: 1.5)
                    .foregroundStyle(palette.espressoBorder),
                alignment: .bottom
            )

            content()
                .padding(padding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.elevatedSurface)
        }
        .overlay(
            Rectangle()
                .stroke(palette.espressoBorder, lineWidth: 1.5)
        )
        .background(
            Rectangle()
                .fill(palette.espressoBorder.opacity(palette.isDark ? 0.45 : 0.20))
                .offset(x: 3, y: 3)
        )
    }
}

struct RetroBadge: View {
    @Environment(\.artPalette) private var palette
    let text: String
    var highlighted: Bool = false

    var body: some View {
        Text(text.uppercased())
            .font(ARTFonts.mono(10, weight: .bold))
            .foregroundStyle(highlighted ? palette.elevatedSurface : palette.primaryText)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(highlighted ? palette.caramelAccent : palette.badgeFill)
            .overlay(
                Rectangle()
                    .stroke(palette.espressoBorder.opacity(0.75), lineWidth: 1)
            )
    }
}

struct RetroButtonStyle: ButtonStyle {
    @Environment(\.artPalette) private var palette
    var prominent: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(ARTFonts.mono(12, weight: .bold))
            .foregroundStyle(prominent ? Color(hex: "#FFFDF7") : palette.primaryText)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                prominent
                    ? (configuration.isPressed ? palette.espressoBorder : palette.caramelAccent)
                    : (configuration.isPressed ? palette.windowTitleBar : palette.panelSurface)
            )
            .overlay(
                Rectangle()
                    .stroke(palette.espressoBorder, lineWidth: 1.5)
            )
            .background(
                Rectangle()
                    .fill(palette.espressoBorder)
                    .offset(x: configuration.isPressed ? 0 : 2, y: configuration.isPressed ? 0 : 2)
            )
            .offset(x: configuration.isPressed ? 1 : 0, y: configuration.isPressed ? 1 : 0)
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.58), value: configuration.isPressed)
    }
}

struct RetroSectionHeader: View {
    @Environment(\.artPalette) private var palette
    let title: String
    var subtitle: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(ARTFonts.display(20))
                    .foregroundStyle(palette.primaryText)
                if let subtitle {
                    Text(subtitle)
                        .font(ARTFonts.mono(11))
                        .foregroundStyle(palette.secondaryText)
                }
            }
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(ARTFonts.mono(11, weight: .bold))
                    .foregroundStyle(palette.caramelAccent)
            }
        }
    }
}

struct RetroEmptyStateView: View {
    @Environment(\.artPalette) private var palette
    let systemImage: String
    let title: String
    let message: String
    var buttonTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        RetroWindowPanel(title: "Status") {
            VStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 32, weight: .regular))
                    .foregroundStyle(palette.caramelAccent)
                Text(title)
                    .font(ARTFonts.title(16))
                    .foregroundStyle(palette.primaryText)
                Text(message)
                    .font(ARTFonts.body(13))
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                if let buttonTitle, let action {
                    Button(buttonTitle, action: action)
                        .buttonStyle(RetroButtonStyle(prominent: true))
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }
}
