import Foundation
import SwiftData

/// First stored schema. Never edit a shipped schema: add SchemaV2 and a
/// migration stage in `GoalsMigrationPlan` instead.
///
/// Fields mirror the backup records (`Backup` module). Ordered nested lists
/// (rule history, milestones, pauses, plan order) are stored as JSON blobs,
/// because SwiftData relationships are unordered.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [GoalModel.self, MissionModel.self, LogEntryModel.self, DayPlanModel.self, AreaPauseModel.self]
    }

    @Model
    final class GoalModel {
        var id: UUID
        var area: String
        var title: String
        var start: String
        var end: String
        var importance: Int
        var kind: String
        var difficulty: String?
        var total: Double?
        var unit: String?
        var initialValue: Double?
        var targetValue: Double?
        var smoothsRecentValues: Bool?
        /// [RecurrenceVersionRecord] as JSON.
        var recurrenceData: Data?
        /// [MilestoneRecord] as JSON.
        var milestonesData: Data?
        /// [PauseRecord] as JSON.
        var pausesData: Data
        var closureKind: String?
        var closureDay: String?
        var isPinned: Bool

        init(id: UUID, area: String, title: String, start: String, end: String, importance: Int, kind: String,
             difficulty: String?, total: Double?, unit: String?, initialValue: Double?, targetValue: Double?,
             smoothsRecentValues: Bool?, recurrenceData: Data?, milestonesData: Data?, pausesData: Data,
             closureKind: String?, closureDay: String?, isPinned: Bool) {
            self.id = id; self.area = area; self.title = title; self.start = start; self.end = end
            self.importance = importance; self.kind = kind; self.difficulty = difficulty; self.total = total
            self.unit = unit; self.initialValue = initialValue; self.targetValue = targetValue
            self.smoothsRecentValues = smoothsRecentValues; self.recurrenceData = recurrenceData
            self.milestonesData = milestonesData; self.pausesData = pausesData
            self.closureKind = closureKind; self.closureDay = closureDay; self.isPinned = isPinned
        }
    }

    @Model
    final class MissionModel {
        var id: UUID
        var area: String
        var title: String
        var difficulty: String
        var schedule: String
        /// [RecurrenceVersionRecord] as JSON.
        var recurrenceData: Data?
        var due: String?
        var createdOn: String
        var goalID: UUID?
        var contribution: Double
        var archivedOn: String?
        var isPinned: Bool

        init(id: UUID, area: String, title: String, difficulty: String, schedule: String, recurrenceData: Data?,
             due: String?, createdOn: String, goalID: UUID?, contribution: Double, archivedOn: String?, isPinned: Bool) {
            self.id = id; self.area = area; self.title = title; self.difficulty = difficulty
            self.schedule = schedule; self.recurrenceData = recurrenceData; self.due = due
            self.createdOn = createdOn; self.goalID = goalID; self.contribution = contribution
            self.archivedOn = archivedOn; self.isPinned = isPinned
        }
    }

    @Model
    final class LogEntryModel {
        var id: UUID
        var timestamp: Date
        var day: String
        var area: String
        var kind: String
        var refID: UUID
        var milestoneID: UUID?
        var amount: Double
        var difficulty: String
        var linkedGoalID: UUID?
        var contribution: Double

        init(id: UUID, timestamp: Date, day: String, area: String, kind: String, refID: UUID, milestoneID: UUID?,
             amount: Double, difficulty: String, linkedGoalID: UUID?, contribution: Double) {
            self.id = id; self.timestamp = timestamp; self.day = day; self.area = area; self.kind = kind
            self.refID = refID; self.milestoneID = milestoneID; self.amount = amount
            self.difficulty = difficulty; self.linkedGoalID = linkedGoalID; self.contribution = contribution
        }
    }

    @Model
    final class DayPlanModel {
        var day: String
        /// [UUID] as JSON, in display order.
        var missionIDsData: Data

        init(day: String, missionIDsData: Data) {
            self.day = day; self.missionIDsData = missionIDsData
        }
    }

    @Model
    final class AreaPauseModel {
        var area: String
        var start: String
        var end: String?

        init(area: String, start: String, end: String?) {
            self.area = area; self.start = start; self.end = end
        }
    }
}

typealias GoalModel = SchemaV1.GoalModel
typealias MissionModel = SchemaV1.MissionModel
typealias LogEntryModel = SchemaV1.LogEntryModel
typealias DayPlanModel = SchemaV1.DayPlanModel
typealias AreaPauseModel = SchemaV1.AreaPauseModel
