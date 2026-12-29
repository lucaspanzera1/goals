import Backup
import Engine
import Foundation

/// A validated backup waiting for the user's confirmation. Nothing is written
/// until `BackupService.confirm(_:)`.
struct PendingImport: Sendable {
    let state: GameState
    let exportedAt: Date
    let goalCount: Int
    let missionCount: Int
    let logCount: Int
}

@MainActor
struct BackupService {
    let store: GameStore

    func export(at date: Date) throws -> Data {
        BackupCodec.encode(BackupDocument(state: try store.loadState(), exportedAt: date))
    }

    static func fileName(for day: DayKey) -> String {
        "cem-backup-\(day).json"
    }

    /// Step 1: read and validate. Invalid files throw and change nothing.
    func prepareImport(_ data: Data) throws -> PendingImport {
        let (document, state) = try BackupCodec.decode(data)
        return PendingImport(
            state: state, exportedAt: Timestamps.date(milliseconds: document.exportedAt),
            goalCount: state.goals.count, missionCount: state.missions.count, logCount: state.logs.count
        )
    }

    /// Step 2, after the user confirms: replace everything.
    func confirm(_ pending: PendingImport) throws {
        try store.replaceAll(with: pending.state)
    }
}
