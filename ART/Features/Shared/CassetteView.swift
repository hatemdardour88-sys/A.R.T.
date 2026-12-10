import SwiftUI

struct CassettePalette {
    let shell: Color
    let shellBorder: Color
    let labelBG: Color
    let labelStripe: Color
    let windowBG: Color
    let reelColor: Color
    let textColor: Color

    static func forTemplate(_ template: CassetteTemplate) -> CassettePalette {
        switch template {
        case .creamClassic:
            return CassettePalette(
                shell: Color(hex: "#F4EBD9"),
                shellBorder: Color(hex: "#4E3629"),
                labelBG: Color(hex: "#FFFDF7"),
                labelStripe: Color(hex: "#C48A47"),
                windowBG: Color(hex: "#2B211A"),
                reelColor: Color(hex: "#F6EFE2"),
                textColor: Color(hex: "#16120F")
            )
        case .clearSmoke:
            return CassettePalette(
                shell: Color(hex: "#382E28"),
                shellBorder: Color(hex: "#8D7763"),
                labelBG: Color(hex: "#EFE5D3"),
                labelStripe: Color(hex: "#9E5D38"),
                windowBG: Color(hex: "#15110E"),
                reelColor: Color(hex: "#D5C5AC"),
                textColor: Color(hex: "#16120F")
            )
        case .caramelChrome:
            return CassettePalette(
                shell: Color(hex: "#C48A47"),
                shellBorder: Color(hex: "#3D2A1E"),
                labelBG: Color(hex: "#FFFDF7"),
                labelStripe: Color(hex: "#4E3629"),
                windowBG: Color(hex: "#211914"),
                reelColor: Color(hex: "#F4EBD9"),
                textColor: Color(hex: "#16120F")
            )
        case .espressoMetal:
            return CassettePalette(
                shell: Color(hex: "#1F1814"),
                shellBorder: Color(hex: "#C68F52"),
                labelBG: Color(hex: "#2B221D"),
                labelStripe: Color(hex: "#C68F52"),
                windowBG: Color(hex: "#0F0B09"),
                reelColor: Color(hex: "#E6D7C3"),
                textColor: Color(hex: "#F6EFE4")
            )
        case .studioIvory:
            return CassettePalette(
                shell: Color(hex: "#FFFDF7"),
                shellBorder: Color(hex: "#16120F"),
                labelBG: Color(hex: "#EFE5D3"),
                labelStripe: Color(hex: "#5A7247"),
                windowBG: Color(hex: "#1A1512"),
                reelColor: Color(hex: "#FFFDF7"),
                textColor: Color(hex: "#16120F")
            )
        }
    }
}

/// Interactive retro cassette shell with animated supply/take-up reels while audio plays.
struct CassetteView: View {
    let title: String
    var subtitle: String = "A.R.T. CHROME 90"
    var template: CassetteTemplate = .creamClassic
    var isPlaying: Bool = false
    var progress: Double = 0.25
    var compact: Bool = false

    @State private var anchorDate = Date()
    @State private var accumulatedAngle: Double = 0

    var body: some View {
        let style = CassettePalette.forTemplate(template)
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isPlaying)) { timeline in
            let elapsed = isPlaying ? timeline.date.timeIntervalSince(anchorDate) : 0
            let angle = Angle.degrees(accumulatedAngle + elapsed * 110.0)

            ZStack {
                // Outer cassette body
                RoundedRectangle(cornerRadius: compact ? 8 : 14)
                    .fill(style.shell)
                    .overlay(
                        RoundedRectangle(cornerRadius: compact ? 8 : 14)
                            .stroke(style.shellBorder, lineWidth: compact ? 1.5 : 2.2)
                    )

                VStack(spacing: compact ? 4 : 10) {
                    // Label area
                    VStack(spacing: 0) {
                        HStack {
                            Text("SIDE A")
                                .font(ARTFonts.mono(compact ? 7 : 10, weight: .bold))
                                .foregroundStyle(style.textColor)
                            Spacer()
                            Text(subtitle.uppercased())
                                .font(ARTFonts.mono(compact ? 7 : 10, weight: .semibold))
                                .foregroundStyle(style.textColor.opacity(0.75))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, compact ? 6 : 10)
                        .padding(.top, compact ? 3 : 6)

                        Text(title)
                            .font(ARTFonts.display(compact ? 11 : 16))
                            .foregroundStyle(style.textColor)
                            .lineLimit(1)
                            .padding(.horizontal, compact ? 6 : 10)
                            .padding(.vertical, compact ? 2 : 5)

                        Rectangle()
                            .fill(style.labelStripe)
                            .frame(height: compact ? 4 : 8)
                    }
                    .background(style.labelBG)
                    .overlay(
                        Rectangle()
                            .stroke(style.shellBorder.opacity(0.55), lineWidth: 1)
                    )
                    .padding(.horizontal, compact ? 8 : 16)
                    .padding(.top, compact ? 6 : 14)

                    // Tape window & spinning reels
                    HStack(spacing: compact ? 10 : 24) {
                        CassetteReelView(
                            angle: angle,
                            spoolFill: max(0.35, 1.0 - progress * 0.65),
                            color: style.reelColor
                        )
                        .frame(width: compact ? 24 : 46, height: compact ? 24 : 46)

                        // Center tape ribbon meter
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(hex: "#16120F"))
                            .frame(width: compact ? 28 : 54, height: compact ? 14 : 26)
                            .overlay(
                                HStack(spacing: 2) {
                                    Rectangle()
                                        .fill(style.labelStripe.opacity(0.85))
                                        .frame(width: 3, height: compact ? 8 : 16)
                                    Rectangle()
                                        .fill(Color(hex: "#6B5240"))
                                        .frame(height: compact ? 4 : 8)
                                    Rectangle()
                                        .fill(style.labelStripe.opacity(0.85))
                                        .frame(width: 3, height: compact ? 8 : 16)
                                }
                                .padding(.horizontal, 4)
                            )

                        CassetteReelView(
                            angle: angle,
                            spoolFill: min(1.0, 0.35 + progress * 0.65),
                            color: style.reelColor
                        )
                        .frame(width: compact ? 24 : 46, height: compact ? 24 : 46)
                    }
                    .padding(.vertical, compact ? 4 : 10)
                    .padding(.horizontal, compact ? 8 : 16)
                    .background(style.windowBG)
                    .clipShape(RoundedRectangle(cornerRadius: compact ? 6 : 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: compact ? 6 : 10)
                            .stroke(style.shellBorder.opacity(0.75), lineWidth: 1.5)
                    )
                    .padding(.horizontal, compact ? 10 : 20)

                    // Bottom trapezoid guide bridge
                    if !compact {
                        HStack(spacing: 26) {
                            Circle().fill(style.shellBorder).frame(width: 7, height: 7)
                            RoundedRectangle(cornerRadius: 2).fill(style.shellBorder).frame(width: 18, height: 6)
                            Circle().fill(style.shellBorder).frame(width: 7, height: 7)
                        }
                        .padding(.horizontal, 26)
                        .padding(.vertical, 6)
                        .background(style.shellBorder.opacity(0.12))
                        .overlay(
                            Rectangle().stroke(style.shellBorder.opacity(0.5), lineWidth: 1)
                        )
                        .padding(.bottom, 10)
                    } else {
                        Spacer(minLength: 4)
                    }
                }
            }
            .aspectRatio(1.58, contentMode: .fit)
            .onChange(of: isPlaying) { oldVal, newVal in
                if oldVal && !newVal {
                    accumulatedAngle += Date().timeIntervalSince(anchorDate) * 110.0
                } else if !oldVal && newVal {
                    anchorDate = Date()
                }
            }
        }
    }
}

private struct CassetteReelView: View {
    let angle: Angle
    let spoolFill: Double
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: "#4E3629").opacity(0.7))
                .scaleEffect(spoolFill)

            Circle()
                .stroke(color, lineWidth: 2)

            ForEach(0..<6, id: \.self) { idx in
                Rectangle()
                    .fill(color)
                    .frame(width: 2, height: 6)
                    .offset(y: -8)
                    .rotationEffect(.degrees(Double(idx) * 60) + angle)
            }

            Circle()
                .fill(Color(hex: "#16120F"))
                .frame(width: 8, height: 8)
                .overlay(Circle().stroke(color, lineWidth: 1))
        }
    }
}
