import SwiftUI

struct MiniPlayerBar: View {
    @Environment(\.artPalette) private var palette
    @ObservedObject var audioEngine: ARTAudioEngine
    let onExpand: () -> Void

    var body: some View {
        if let item = audioEngine.currentItem {
            VStack(spacing: 0) {
                // Thin progress strip along the top edge
                GeometryReader { geo in
                    let fraction = item.isLiveStream || audioEngine.duration <= 0
                        ? 1.0
                        : min(1.0, max(0.0, audioEngine.currentTime / audioEngine.duration))
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(palette.subtleDivider)
                        Rectangle()
                            .fill(palette.caramelAccent)
                            .frame(width: geo.size.width * fraction)
                    }
                }
                .frame(height: 3)

                HStack(spacing: 12) {
                    TrackArtworkThumbnail(artworkURL: item.artworkURL, size: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(item.title)
                                .font(ARTFonts.body(14, weight: .bold))
                                .foregroundStyle(palette.primaryText)
                                .lineLimit(1)
                            if item.isLiveStream {
                                RetroBadge(text: "LIVE", highlighted: true)
                            }
                        }
                        Text(item.artist)
                            .font(ARTFonts.mono(11))
                            .foregroundStyle(palette.secondaryText)
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        audioEngine.togglePlayPause()
                    } label: {
                        Image(systemName: audioEngine.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 36, height: 36)
                            .background(palette.panelSurface)
                            .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.2))
                    }
                    .buttonStyle(.plain)

                    if !item.isLiveStream {
                        Button {
                            audioEngine.nextTrack()
                        } label: {
                            Image(systemName: "forward.end.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(palette.primaryText)
                                .frame(width: 34, height: 36)
                                .background(palette.panelSurface)
                                .overlay(Rectangle().stroke(palette.espressoBorder, lineWidth: 1.2))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(palette.windowTitleBar)
                .contentShape(Rectangle())
                .onTapGesture(perform: onExpand)
            }
            .overlay(
                Rectangle()
                    .stroke(palette.espressoBorder, lineWidth: 1.5)
            )
            .padding(.horizontal, 10)
            .padding(.bottom, 4)
        }
    }
}
