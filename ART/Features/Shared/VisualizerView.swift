import SwiftUI

struct VisualizerView: View {
    @Environment(\.artPalette) private var palette
    @ObservedObject var analyzer: AudioVisualizerAnalyzer
    let style: VisualizerStyle
    let isPlaying: Bool
    let isLiveStream: Bool

    var body: some View {
        RetroWindowPanel(title: "Audio Scope • \(style.rawValue)", badge: badgeText) {
            if !analyzer.isEnabled {
                Text("Visualizer disabled in Settings or Player controls.")
                    .font(ARTFonts.mono(11))
                    .foregroundStyle(palette.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 110)
            } else if isLiveStream {
                VStack(spacing: 8) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 28))
                        .foregroundStyle(palette.caramelAccent)
                    Text("LIVE RADIO STREAM ACTIVE")
                        .font(ARTFonts.mono(12, weight: .bold))
                        .foregroundStyle(palette.primaryText)
                    Text("PCM FFT analysis is reserved for local buffered audio tracks.")
                        .font(ARTFonts.mono(10))
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 110)
            } else {
                Canvas { context, size in
                    switch style {
                    case .retroBars:
                        drawRetroBars(context: &context, size: size)
                    case .oscilloscope:
                        drawOscilloscope(context: &context, size: size)
                    case .spectrum:
                        drawSpectrumCurve(context: &context, size: size)
                    case .cassetteScope:
                        drawRetroBars(context: &context, size: size)
                        drawOscilloscope(context: &context, size: size, overlayOpacity: 0.75)
                    }
                }
                .frame(height: 130)
                .background(palette.isDark ? Color(hex: "#120E0B") : Color(hex: "#211A15"))
                .overlay(
                    Rectangle().stroke(palette.espressoBorder, lineWidth: 1.5)
                )
            }
        }
    }

    private var badgeText: String {
        if !analyzer.isEnabled { return "OFF" }
        if isLiveStream { return "RADIO" }
        return isPlaying ? "LIVE PCM" : "IDLE"
    }

    private func drawRetroBars(context: inout GraphicsContext, size: CGSize) {
        let bands = analyzer.spectrumBands
        let count = bands.count
        guard count > 0 else { return }

        let spacing: CGFloat = 3
        let barWidth = (size.width - spacing * CGFloat(count + 1)) / CGFloat(count)
        let segmentCount = 12
        let segmentHeight = (size.height - 16) / CGFloat(segmentCount)

        for i in 0..<count {
            let level = isPlaying ? CGFloat(bands[i]) : 0
            let litSegments = Int(round(level * CGFloat(segmentCount)))
            let x = spacing + CGFloat(i) * (barWidth + spacing)

            for seg in 0..<segmentCount {
                let y = size.height - 8 - CGFloat(seg + 1) * segmentHeight
                let rect = CGRect(x: x, y: y + 1, width: max(2, barWidth), height: max(2, segmentHeight - 2))
                let color: Color
                if seg < litSegments {
                    color = seg >= segmentCount - 2 ? Color(hex: "#D1934A") : Color(hex: "#F4EBD9")
                } else {
                    color = Color(hex: "#3B2D24").opacity(0.45)
                }
                context.fill(Path(rect), with: .color(color))
            }
        }
    }

    private func drawOscilloscope(context: inout GraphicsContext, size: CGSize, overlayOpacity: Double = 1.0) {
        let samples = analyzer.waveformSamples
        guard samples.count > 1 else { return }

        // Center grid line
        var grid = Path()
        grid.move(to: CGPoint(x: 0, y: size.height / 2))
        grid.addLine(to: CGPoint(x: size.width, y: size.height / 2))
        context.stroke(grid, with: .color(Color(hex: "#5B4535").opacity(0.4)), lineWidth: 1)

        var path = Path()
        let stepX = size.width / CGFloat(samples.count - 1)
        let midY = size.height / 2
        let amp = size.height * 0.42

        for (index, sample) in samples.enumerated() {
            let x = CGFloat(index) * stepX
            let y = midY - CGFloat(isPlaying ? sample : 0) * amp
            if index == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }

        context.stroke(
            path,
            with: .color(Color(hex: "#C48A47").opacity(overlayOpacity)),
            style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawSpectrumCurve(context: inout GraphicsContext, size: CGSize) {
        let bands = analyzer.spectrumBands
        guard bands.count > 1 else { return }

        var fillPath = Path()
        var linePath = Path()
        let stepX = size.width / CGFloat(bands.count - 1)

        fillPath.move(to: CGPoint(x: 0, y: size.height))
        for (index, val) in bands.enumerated() {
            let x = CGFloat(index) * stepX
            let y = size.height - 8 - CGFloat(isPlaying ? val : 0) * (size.height - 20)
            fillPath.addLine(to: CGPoint(x: x, y: y))
            if index == 0 {
                linePath.move(to: CGPoint(x: x, y: y))
            } else {
                linePath.addLine(to: CGPoint(x: x, y: y))
            }
        }
        fillPath.addLine(to: CGPoint(x: size.width, y: size.height))
        fillPath.closeSubpath()

        context.fill(fillPath, with: .color(Color(hex: "#C48A47").opacity(0.28)))
        context.stroke(linePath, with: .color(Color(hex: "#F6EFE2")), lineWidth: 2)
    }
}
