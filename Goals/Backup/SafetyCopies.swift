import Backup
import Foundation

/// A copy of the data taken automatically right before an import replaced it.
struct SafetyCopy: Identifiable, Hashable, Sendable {
    let url: URL
    let createdAt: Date
    var id: URL { url }
}

/// Keeps the latest automatic copies on disk, in backup format.
struct SafetyCopyStore: Sendable {
    static let maxCount = 3

    let directory: URL

    /// Application Support/SafetyCopies.
    static func standard() -> SafetyCopyStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return SafetyCopyStore(directory: base.appending(path: "SafetyCopies", directoryHint: .isDirectory))
    }

    /// Writes and reads back a copy. Throws if it cannot be stored intact.
    @discardableResult
    func save(_ data: Data, at date: Date) throws -> SafetyCopy {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let ms = Timestamps.milliseconds(date)
        let url = directory.appending(path: "safety-\(ms)-\(UUID().uuidString.prefix(8)).json")
        try data.write(to: url, options: .atomic)
        guard (try? Data(contentsOf: url)) == data else { throw CocoaError(.fileWriteUnknown) }
        prune()
        return SafetyCopy(url: url, createdAt: Timestamps.date(milliseconds: ms))
    }

    /// Newest first.
    func list() -> [SafetyCopy] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return urls.compactMap { url -> SafetyCopy? in
            let parts = url.deletingPathExtension().lastPathComponent.split(separator: "-")
            guard parts.count == 3, parts[0] == "safety", let ms = Int64(parts[1]) else { return nil }
            return SafetyCopy(url: url, createdAt: Timestamps.date(milliseconds: ms))
        }
        .sorted { ($0.createdAt, $0.url.lastPathComponent) > ($1.createdAt, $1.url.lastPathComponent) }
    }

    func data(of copy: SafetyCopy) throws -> Data {
        try Data(contentsOf: copy.url)
    }

    private func prune() {
        for old in list().dropFirst(Self.maxCount) {
            try? FileManager.default.removeItem(at: old.url)
        }
    }
}
