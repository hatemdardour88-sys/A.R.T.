import SwiftUI

struct MiniPlayerBar: View {
    @Environment(\.artPalette) private var palette
    @ObservedObject var audioEngine: ARTAudioEngine
    let onExpand: () -> Void

    var body: some View {
        if let item = audioEngine.currentItem {
            VStack(spacing: 0) {
                GeometryReader { geo in
                    let fraction = item.isLiveStream || audioEngine.duration <= 0
                        ? 1.0
                        : min(1.0, max(0.0, audioEngine.currentTime / audioEngine.duration))
                    ZStack(alignment: .leading) {
                        Rectangle().fill(palette.subtleDivider)
                        Rectangle()
                            .fill(palette.caramelAccent)
                            .frame(width: geo.size.width * fraction)
                            .animation(.linear(duration: 0.2), value: fraction)
                    }
                }
                .frame(height: 3)

                HStack(spacing: 11) {
                    Button(action: onExpand) {
                        HStack(spacing: 10) {
                            TrackArtworkThumbnail(artworkURL: item.artworkURL, size: 43)
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 5) {
                                    Text(item.title)
                                        .font(ARTFonts.body(13, weight: .bold))
                                        .foregroundStyle(palette.primaryText)
                                        .lineLimit(1)
                                        .contentTransition(.opacity)
                                    if item.isLiveStream {
                                        RetroBadge(text: "LIVE", highlighted: true)
                                    }
                                }
                                Text(item.artist)
                                    .font(ARTFonts.mono(10))
                                    .foregroundStyle(palette.secondaryText)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.62)) {
                            audioEngine.togglePlayPause()
                        }
                    } label: {
                        Image(systemName: audioEngine.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 38, height: 38)
                            .background(palette.panelSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.espressoBorder.opacity(0.65), lineWidth: 1))
                            .symbolEffect(.bounce, value: audioEngine.isPlaying)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(audioEngine.isPlaying ? "Pause" : "Play")

                    if !item.isLiveStream {
                        Button {
                            audioEngine.nextTrack()
                        } label: {
                            Image(systemName: "forward.end.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(palette.primaryText)
                                .frame(width: 34, height: 38)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Next track")
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(palette.windowTitleBar.opacity(0.72))
                        }
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(palette.espressoBorder.opacity(0.72), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            .shadow(color: .black.opacity(palette.isDark ? 0.22 : 0.08), radius: 12, y: 5)
            .accessibilityElement(children: .contain)
            .animation(.spring(response: 0.32, dampingFraction: 0.82), value: item.id)
        }
    }
}
