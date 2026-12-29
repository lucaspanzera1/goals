import Backup
import Engine
import Foundation
import SwiftData

/// Reads and writes the whole game state. Loading goes through the same
/// validation as importing a backup, so stored and imported data obey one set of rules.
@MainActor
final class GameStore {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init(container: ModelContainer) {
        self.container = container
    }

    /// Everything stored, as records.
    func document(exportedAt: Date) throws -> BackupDocument {
        BackupDocument(
            exportedAt: Timestamps.milliseconds(exportedAt),
            goals: try context.fetch(FetchDescriptor<GoalModel>()).map { try $0.record() },
            missions: try context.fetch(FetchDescriptor<MissionModel>()).map { try $0.record() },
            logs: try context.fetch(FetchDescriptor<LogEntryModel>()).map { try $0.record() },
            dayPlans: try context.fetch(FetchDescriptor<DayPlanModel>()).map { try $0.record() },
            categories: try context.fetch(FetchDescriptor<CategoryModel>()).map { try $0.record() }
        )
    }

    /// The validated game state.
    func loadState() throws -> GameState {
        try document(exportedAt: Date(timeIntervalSince1970: 0)).gameState()
    }

    var isEmpty: Bool {
        ((try? context.fetchCount(FetchDescriptor<GoalModel>())) ?? 0) == 0
            && ((try? context.fetchCount(FetchDescriptor<MissionModel>())) ?? 0) == 0
            && ((try? context.fetchCount(FetchDescriptor<LogEntryModel>())) ?? 0) == 0
            && ((try? context.fetchCount(FetchDescriptor<CategoryModel>())) ?? 0) == 0
    }

    /// Replaces everything in one save. If saving fails, nothing changes.
    func replaceAll(with state: GameState) throws {
        let document = BackupDocument(state: state, exportedAt: Date(timeIntervalSince1970: 0))
        do {
            try deleteEverything()
            document.goals.forEach { context.insert(GoalModel(record: $0)) }
            document.missions.forEach { context.insert(MissionModel(record: $0)) }
            document.logs.forEach { context.insert(LogEntryModel(record: $0)) }
            document.dayPlans.forEach { context.insert(DayPlanModel(record: $0)) }
            (document.categories ?? []).forEach { context.insert(CategoryModel(record: $0)) }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    /// Deletes all data in one save.
    func eraseAll() throws {
        do {
            try deleteEverything()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private func deleteEverything() throws {
        try context.fetch(FetchDescriptor<GoalModel>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<MissionModel>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<LogEntryModel>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<DayPlanModel>()).forEach(context.delete)
        try context.fetch(FetchDescriptor<CategoryModel>()).forEach(context.delete)
    }
}
