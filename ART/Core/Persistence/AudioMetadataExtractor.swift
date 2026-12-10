import AVFoundation
import Foundation

struct AudioMetadata: Sendable {
    var title: String
    var artist: String
    var album: String
    var genre: String
    var duration: Double
    var artworkData: Data?
}

enum AudioMetadataExtractor {
    static func extract(from url: URL, fallbackTitle: String) async -> AudioMetadata {
        let asset = AVURLAsset(url: url)

        var durationSeconds: Double = 0
        if let duration = try? await asset.load(.duration) {
            let seconds = CMTimeGetSeconds(duration)
            if seconds.isFinite && seconds > 0 {
                durationSeconds = seconds
            }
        }

        var title = cleanTitle(fallbackTitle)
        var artist = "Unknown Artist"
        var album = "Unknown Album"
        var genre = "Imported"
        var artworkData: Data?

        if let commonMetadata = try? await asset.load(.commonMetadata) {
            for item in commonMetadata {
                guard let key = item.commonKey else { continue }
                switch key {
                case .commonKeyTitle:
                    if let val = try? await item.load(.stringValue), !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        title = val
                    }
                case .commonKeyArtist:
                    if let val = try? await item.load(.stringValue), !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        artist = val
                    }
                case .commonKeyAlbumName:
                    if let val = try? await item.load(.stringValue), !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        album = val
                    }
                case .commonKeyType:
                    if let val = try? await item.load(.stringValue), !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        genre = val
                    }
                case .commonKeyArtwork:
                    if let data = try? await item.load(.dataValue), !data.isEmpty {
                        artworkData = data
                    }
                default:
                    break
                }
            }
        }

        if genre == "Imported", let metadataFormats = try? await asset.load(.availableMetadataFormats) {
            for format in metadataFormats {
                if let items = try? await asset.loadMetadata(for: format) {
                    for item in items where item.commonKey == .commonKeyType || (item.identifier?.rawValue.lowercased().contains("genre") ?? false) {
                        if let val = try? await item.load(.stringValue), !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            genre = val
                            break
                        }
                    }
                }
            }
        }

        return AudioMetadata(
            title: title,
            artist: artist,
            album: album,
            genre: genre,
            duration: durationSeconds,
            artworkData: artworkData
        )
    }

    private static func cleanTitle(_ raw: String) -> String {
        let trimmed = raw
            .replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Untitled Track" : trimmed
    }
}
