import Backup
import Engine
import Foundation
import SwiftData

/// Small writes for daily use. Each one goes through the backup mapping first
/// (so nothing invalid is stored) and is saved on its own; on failure nothing changes.
extension GameStore {
    /// Inserts or replaces a goal.
    func save(goal: Goal) throws {
        let record = GoalRecord(goal)
        _ = try record.goal()
        try commit {
            let id = goal.id
            try context.fetch(FetchDescriptor<GoalModel>(predicate: #Predicate { $0.id == id })).forEach(context.delete)
            context.insert(GoalModel(record: record))
        }
    }

    /// Inserts or replaces a hand-made mission.
    func save(mission: Mission) throws {
        let record = MissionRecord(mission)
        _ = try record.mission()
        try commit {
            let id = mission.id
            try context.fetch(FetchDescriptor<MissionModel>(predicate: #Predicate { $0.id == id })).forEach(context.delete)
            context.insert(MissionModel(record: record))
        }
    }

    func insert(log: LogEntry) throws {
        let record = LogRecord(log)
        _ = try record.entry()
        try commit { context.insert(LogEntryModel(record: record)) }
    }

    func deleteLog(id: UUID) throws {
        try commit {
            try context.fetch(FetchDescriptor<LogEntryModel>(predicate: #Predicate { $0.id == id })).forEach(context.delete)
        }
    }

    /// The plan of a day; replaces any plan already stored for that day.
    func save(plan: DayPlan) throws {
        let day = plan.day.description
        try commit {
            try context.fetch(FetchDescriptor<DayPlanModel>(predicate: #Predicate { $0.day == day })).forEach(context.delete)
            context.insert(DayPlanModel(record: DayPlanRecord(day: day, missionIDs: plan.missionIDs)))
        }
    }

    /// Deletes a goal that has no history. Goals with entries are archived or removed from the year instead.
    func deleteGoal(id: UUID) throws {
        guard try !hasLogs(referencing: id) else { throw StoreError.hasHistory }
        try commit {
            try context.fetch(FetchDescriptor<GoalModel>(predicate: #Predicate { $0.id == id })).forEach(context.delete)
        }
    }

    /// Deletes a hand-made mission that has no history. Missions with entries are archived instead.
    func deleteMission(id: UUID) throws {
        guard try !hasLogs(referencing: id) else { throw StoreError.hasHistory }
        try commit {
            try context.fetch(FetchDescriptor<MissionModel>(predicate: #Predicate { $0.id == id })).forEach(context.delete)
        }
    }

    func hasLogs(referencing id: UUID) throws -> Bool {
        let optionalID: UUID? = id
        let descriptor = FetchDescriptor<LogEntryModel>(predicate: #Predicate { $0.refID == id || $0.linkedGoalID == optionalID })
        return try context.fetchCount(descriptor) > 0
    }

    private func commit(_ changes: () throws -> Void) throws {
        do {
            try changes()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
