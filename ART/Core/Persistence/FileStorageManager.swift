import Foundation

struct StorageBreakdown: Sendable {
    var libraryAudioBytes: Int64 = 0
    var downloadsBytes: Int64 = 0
    var artworkBytes: Int64 = 0
    var playlistCoversBytes: Int64 = 0
    var tempCacheBytes: Int64 = 0

    var totalBytes: Int64 {
        libraryAudioBytes + downloadsBytes + artworkBytes + playlistCoversBytes + tempCacheBytes
    }
}

final class FileStorageManager: @unchecked Sendable {
    static let shared = FileStorageManager()

    enum Subdirectory: String {
        case libraryAudio = "LibraryAudio"
        case downloads = "Downloads"
        case artwork = "Artwork"
        case playlistCovers = "PlaylistCovers"
        case exports = "Exports"
    }

    private let fileManager: FileManager
    private let documentsURLOverride: URL?

    init(fileManager: FileManager = .default, documentsURLOverride: URL? = nil) {
        self.fileManager = fileManager
        self.documentsURLOverride = documentsURLOverride
        ensureDirectoriesExist()
    }

    var documentsDirectory: URL {
        if let documentsURLOverride {
            return documentsURLOverride
        }
        return fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var temporaryDirectory: URL {
        fileManager.temporaryDirectory
    }

    func directoryURL(for subdirectory: Subdirectory) -> URL {
        documentsDirectory.appendingPathComponent(subdirectory.rawValue, isDirectory: true)
    }

    func ensureDirectoriesExist() {
        for sub in [
            Subdirectory.libraryAudio,
            .downloads,
            .artwork,
            .playlistCovers,
            .exports
        ] {
            let url = directoryURL(for: sub)
            if !fileManager.fileExists(atPath: url.path) {
                try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
            }
        }
    }

    func resolveDocumentsURL(relativePath: String) -> URL? {
        guard !relativePath.isEmpty else { return nil }
        return documentsDirectory.appendingPathComponent(relativePath)
    }

    /// Copies a security-scoped or external audio file into `Documents/LibraryAudio/` and returns its relative path and byte size.
    func copyImportedAudioFile(from sourceURL: URL) throws -> (relativePath: String, fileSize: Int64, fileExtension: String) {
        ensureDirectoriesExist()
        let ext = sourceURL.pathExtension.isEmpty ? "mp3" : sourceURL.pathExtension.lowercased()
        let sanitizedBase = sourceURL.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "_", options: .regularExpression)
        let uniqueName = "\(sanitizedBase)_\(UUID().uuidString.prefix(8)).\(ext)"
        let relativePath = "\(Subdirectory.libraryAudio.rawValue)/\(uniqueName)"
        let destinationURL = documentsDirectory.appendingPathComponent(relativePath)

        if fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.removeItem(at: destinationURL)
        }
        try fileManager.copyItem(at: sourceURL, to: destinationURL)

        let attrs = try fileManager.attributesOfItem(atPath: destinationURL.path)
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        return (relativePath, size, ext)
    }

    func moveDownloadedFile(from tempURL: URL, suggestedTitle: String, fileExtension: String) throws -> (relativePath: String, fileSize: Int64) {
        ensureDirectoriesExist()
        let ext = fileExtension.isEmpty ? "mp3" : fileExtension.lowercased()
        let sanitizedBase = suggestedTitle
            .replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "_", options: .regularExpression)
        let uniqueName = "\(sanitizedBase)_\(UUID().uuidString.prefix(8)).\(ext)"
        let relativePath = "\(Subdirectory.downloads.rawValue)/\(uniqueName)"
        let destinationURL = documentsDirectory.appendingPathComponent(relativePath)

        if fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.removeItem(at: destinationURL)
        }
        try fileManager.moveItem(at: tempURL, to: destinationURL)

        let attrs = try fileManager.attributesOfItem(atPath: destinationURL.path)
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        return (relativePath, size)
    }

    func saveArtworkData(_ data: Data, fileNamePrefix: String = "art") throws -> String {
        ensureDirectoriesExist()
        let fileName = "\(fileNamePrefix)_\(UUID().uuidString.prefix(8)).jpg"
        let relativePath = "\(Subdirectory.artwork.rawValue)/\(fileName)"
        let url = documentsDirectory.appendingPathComponent(relativePath)
        try data.write(to: url, options: .atomic)
        return relativePath
    }

    func savePlaylistCoverPNG(_ data: Data, playlistID: UUID) throws -> String {
        ensureDirectoriesExist()
        let fileName = "cover_\(playlistID.uuidString).png"
        let relativePath = "\(Subdirectory.playlistCovers.rawValue)/\(fileName)"
        let url = documentsDirectory.appendingPathComponent(relativePath)
        try data.write(to: url, options: .atomic)
        return relativePath
    }

    func deleteFile(atRelativePath relativePath: String?) {
        guard let relativePath, let url = resolveDocumentsURL(relativePath: relativePath) else { return }
        if fileManager.fileExists(atPath: url.path) {
            try? fileManager.removeItem(at: url)
        }
    }

    func clearTemporaryCache() {
        let tmp = temporaryDirectory
        guard let contents = try? fileManager.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) else { return }
        for item in contents {
            try? fileManager.removeItem(at: item)
        }
    }

    func calculateStorageBreakdown() -> StorageBreakdown {
        StorageBreakdown(
            libraryAudioBytes: directorySize(directoryURL(for: .libraryAudio)),
            downloadsBytes: directorySize(directoryURL(for: .downloads)),
            artworkBytes: directorySize(directoryURL(for: .artwork)),
            playlistCoversBytes: directorySize(directoryURL(for: .playlistCovers)),
            tempCacheBytes: directorySize(temporaryDirectory)
        )
    }

    func directorySize(_ url: URL) -> Int64 {
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }

        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            if let values = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
               values.isRegularFile == true,
               let size = values.fileSize {
                total += Int64(size)
            }
        }
        return total
    }

    static func formatByteCount(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
