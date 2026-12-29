import Engine
import Foundation

public enum BackupCodec {
    /// Pretty, key-sorted JSON: stable bytes for the same document.
    public static func encode(_ document: BackupDocument) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        // Encoding plain records cannot fail.
        return try! encoder.encode(document)
    }

    /// Reads and fully validates a backup. Nothing is applied here. Throws `BackupError`.
    public static func decode(_ data: Data) throws -> (document: BackupDocument, state: GameState) {
        struct Header: Decodable { var format: String?; var version: Int? }
        guard let header = try? JSONDecoder().decode(Header.self, from: data) else { throw BackupError.notReadable }
        guard BackupDocument.isKnownFormat(header.format) else { throw BackupError.wrongFormat }
        guard let version = header.version, (1...BackupDocument.currentVersion).contains(version) else {
            throw BackupError.unsupportedVersion(header.version ?? 0)
        }
        guard let document = try? JSONDecoder().decode(BackupDocument.self, from: data) else { throw BackupError.notReadable }
        let state = try document.gameState()
        // An older format comes back in the current one.
        let current = document.version == BackupDocument.currentVersion
            ? document : BackupDocument(state: state, exportedAt: Timestamps.date(milliseconds: document.exportedAt))
        return (current, state)
    }
}
