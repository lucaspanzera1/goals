import Backup
import Engine
import Foundation

/// A validated backup waiting for the user's confirmation. Nothing is written
/// until `BackupService.confirm(_:at:)`.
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
    let safetyCopies: SafetyCopyStore

    func export(at date: Date) throws -> Data {
        BackupCodec.encode(BackupDocument(state: try store.loadState(), exportedAt: date))
    }

    static func fileName(for day: DayKey) -> String {
        "goals-backup-\(day).json"
    }

    static func rawFileName(for day: DayKey) -> String {
        "goals-dados-brutos-\(day).json"
    }

    /// Step 1: read and validate. Invalid files throw and change nothing.
    func prepareImport(_ data: Data) throws -> PendingImport {
        let (document, state) = try BackupCodec.decode(data)
        return PendingImport(
            state: state, exportedAt: Timestamps.date(milliseconds: document.exportedAt),
            goalCount: state.goals.count, missionCount: state.missions.count, logCount: state.logs.count
        )
    }

    /// Step 2, after the user confirms: save a safety copy of the current data,
    /// then replace everything. If the copy cannot be saved, nothing is imported.
    func confirm(_ pending: PendingImport, at date: Date) throws {
        try safetyCopies.save(store.snapshotData(at: date), at: date)
        try store.replaceAll(with: pending.state)
    }

    /// Reads a safety copy as a pending import (restoring also goes through confirmation).
    func prepareRestore(_ copy: SafetyCopy) throws -> PendingImport {
        try prepareImport(try safetyCopies.data(of: copy))
    }
}
