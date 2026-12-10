import Foundation
import Network
import SwiftData

@MainActor
final class DownloadManager: NSObject, ObservableObject {
    @Published private(set) var tasks: [DownloadTaskEntity] = []
    @Published private(set) var isOnWiFi: Bool = true
    @Published var wifiOnlyDownloads: Bool {
        didSet { UserDefaults.standard.set(wifiOnlyDownloads, forKey: "art.downloads.wifiOnly") }
    }
    @Published var lastError: String?

    private var urlSession: URLSession!
    private var activeDownloadTasks: [Int: UUID] = [:] // URLSessionTask.taskIdentifier -> DownloadTaskEntity.id
    private var sessionTasksByID: [UUID: URLSessionDownloadTask] = [:]
    private var resumeDataByID: [UUID: Data] = [:]
    private let pathMonitor = NWPathMonitor()
    private var modelContext: ModelContext?
    private var repository: LibraryRepository?

    override init() {
        self.wifiOnlyDownloads = UserDefaults.standard.bool(forKey: "art.downloads.wifiOnly")
        super.init()
        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        self.urlSession = URLSession(configuration: config, delegate: self, delegateQueue: .main)
        startNetworkMonitor()
    }

    func attach(modelContext: ModelContext, repository: LibraryRepository) {
        self.modelContext = modelContext
        self.repository = repository
        reloadTasks()
    }

    func reloadTasks() {
        guard let modelContext else { return }
        let descriptor = FetchDescriptor<DownloadTaskEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        tasks = (try? modelContext.fetch(descriptor)) ?? []
    }

    func enqueueDirectDownload(
        url: URL,
        title: String,
        artist: String = "Unknown Artist",
        album: String = "Downloads"
    ) {
        guard let modelContext else { return }

        if wifiOnlyDownloads && !isOnWiFi {
            lastError = "Wi-Fi Only Downloads is enabled. Connect to Wi-Fi or disable the setting to download."
            return
        }

        let ext = url.pathExtension.isEmpty ? "mp3" : url.pathExtension.lowercased()
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? url.deletingPathExtension().lastPathComponent
            : title.trimmingCharacters(in: .whitespacesAndNewlines)

        let entity = DownloadTaskEntity(
            sourceURLString: url.absoluteString,
            title: cleanedTitle.isEmpty ? "Audio Download" : cleanedTitle,
            artist: artist,
            album: album,
            fileFormat: ext,
            status: .downloading
        )
        modelContext.insert(entity)
        try? modelContext.save()
        reloadTasks()

        let task = urlSession.downloadTask(with: url)
        activeDownloadTasks[task.taskIdentifier] = entity.id
        sessionTasksByID[entity.id] = task
        task.resume()
    }

    func pauseDownload(_ entity: DownloadTaskEntity) {
        guard let task = sessionTasksByID[entity.id] else { return }
        task.cancel { [weak self] resumeData in
            Task { @MainActor in
                guard let self else { return }
                if let resumeData {
                    self.resumeDataByID[entity.id] = resumeData
                }
                entity.status = .paused
                try? self.modelContext?.save()
                self.sessionTasksByID.removeValue(forKey: entity.id)
                self.reloadTasks()
            }
        }
    }

    func resumeDownload(_ entity: DownloadTaskEntity) {
        if wifiOnlyDownloads && !isOnWiFi {
            lastError = "Cannot resume while on cellular with Wi-Fi Only enabled."
            return
        }

        let task: URLSessionDownloadTask
        if let resumeData = resumeDataByID.removeValue(forKey: entity.id) {
            task = urlSession.downloadTask(withResumeData: resumeData)
        } else if let url = URL(string: entity.sourceURLString) {
            task = urlSession.downloadTask(with: url)
        } else {
            entity.status = .failed
            entity.errorMessage = "Invalid download URL."
            try? modelContext?.save()
            reloadTasks()
            return
        }

        entity.status = .downloading
        entity.errorMessage = nil
        try? modelContext?.save()
        activeDownloadTasks[task.taskIdentifier] = entity.id
        sessionTasksByID[entity.id] = task
        task.resume()
        reloadTasks()
    }

    func cancelDownload(_ entity: DownloadTaskEntity) {
        if let task = sessionTasksByID.removeValue(forKey: entity.id) {
            activeDownloadTasks.removeValue(forKey: task.taskIdentifier)
            task.cancel()
        }
        resumeDataByID.removeValue(forKey: entity.id)
        entity.status = .cancelled
        try? modelContext?.save()
        reloadTasks()
    }

    func retryDownload(_ entity: DownloadTaskEntity) {
        entity.progress = 0
        entity.bytesDownloaded = 0
        entity.errorMessage = nil
        resumeDownload(entity)
    }

    func deleteDownload(_ entity: DownloadTaskEntity) {
        if let task = sessionTasksByID.removeValue(forKey: entity.id) {
            activeDownloadTasks.removeValue(forKey: task.taskIdentifier)
            task.cancel()
        }
        resumeDataByID.removeValue(forKey: entity.id)
        FileStorageManager.shared.deleteFile(atRelativePath: entity.localRelativePath)
        modelContext?.delete(entity)
        try? modelContext?.save()
        reloadTasks()
    }

    private func startNetworkMonitor() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let onWifi = path.usesInterfaceType(.wifi) || path.usesInterfaceType(.wiredEthernet)
            Task { @MainActor in
                self?.isOnWiFi = onWifi
            }
        }
        pathMonitor.start(queue: DispatchQueue(label: "org.artplayer.network"))
    }

    private func findEntity(for task: URLSessionTask) -> DownloadTaskEntity? {
        guard let id = activeDownloadTasks[task.taskIdentifier] else { return nil }
        return tasks.first(where: { $0.id == id })
    }
}

extension DownloadManager: URLSessionDownloadDelegate {
    nonisolated func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        Task { @MainActor in
            guard let entity = self.findEntity(for: downloadTask) else { return }
            entity.bytesDownloaded = totalBytesWritten
            entity.totalBytes = totalBytesExpectedToWrite
            if totalBytesExpectedToWrite > 0 {
                entity.progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
            }
        }
    }

    nonisolated func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        // Copy synchronously before URLSession removes the temp file after this method returns.
        let tempCopy = FileStorageManager.shared.temporaryDirectory
            .appendingPathComponent("dl_stage_\(UUID().uuidString.prefix(8))")
        try? FileManager.default.copyItem(at: location, to: tempCopy)

        Task { @MainActor in
            guard let entity = self.findEntity(for: downloadTask) else {
                try? FileManager.default.removeItem(at: tempCopy)
                return
            }
            defer {
                self.activeDownloadTasks.removeValue(forKey: downloadTask.taskIdentifier)
                self.sessionTasksByID.removeValue(forKey: entity.id)
            }

            do {
                let moved = try FileStorageManager.shared.moveDownloadedFile(
                    from: tempCopy,
                    suggestedTitle: entity.title,
                    fileExtension: entity.fileFormat
                )
                entity.localRelativePath = moved.relativePath
                entity.totalBytes = moved.fileSize
                entity.bytesDownloaded = moved.fileSize
                entity.progress = 1.0
                entity.status = .completed
                entity.completedAt = Date()
                try? self.modelContext?.save()

                if let repo = self.repository {
                    _ = await repo.registerDownloadedTrack(
                        title: entity.title,
                        artist: entity.artist,
                        album: entity.album,
                        fileRelativePath: moved.relativePath,
                        fileFormat: entity.fileFormat,
                        fileSizeBytes: moved.fileSize
                    )
                }
                self.reloadTasks()
            } catch {
                entity.status = .failed
                entity.errorMessage = error.localizedDescription
                try? self.modelContext?.save()
                self.reloadTasks()
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error else { return }
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        Task { @MainActor in
            guard let entity = self.findEntity(for: task) else { return }
            self.activeDownloadTasks.removeValue(forKey: task.taskIdentifier)
            self.sessionTasksByID.removeValue(forKey: entity.id)
            if let resumeData = nsError.userInfo[NSURLSessionDownloadTaskResumeData] as? Data {
                self.resumeDataByID[entity.id] = resumeData
                entity.status = .paused
            } else {
                entity.status = .failed
            }
            entity.errorMessage = error.localizedDescription
            try? self.modelContext?.save()
            self.reloadTasks()
        }
    }
}
