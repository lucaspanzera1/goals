import Foundation
import SwiftData

/// Second stored schema: categories made by the user replace the six fixed areas.
/// Goals, missions and logs point to a category by id. `legacyArea` keeps the
/// V1 column only so the migration can map it; it is empty afterwards.
enum SchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [CategoryModel.self, GoalModel.self, MissionModel.self, LogEntryModel.self, DayPlanModel.self]
    }

    @Model
    final class CategoryModel {
        var id: UUID
        var name: String
        var icon: String
        var order: Int
        /// [PauseRecord] as JSON.
        var pausesData: Data
        var archivedOn: String?
        var template: String?

        init(id: UUID, name: String, icon: String, order: Int, pausesData: Data, archivedOn: String?, template: String?) {
            self.id = id; self.name = name; self.icon = icon; self.order = order
            self.pausesData = pausesData; self.archivedOn = archivedOn; self.template = template
        }
    }

    @Model
    final class GoalModel {
        var id: UUID
        var categoryID: UUID?
        @Attribute(originalName: "area") var legacyArea: String?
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
        var checkInTitle: String?
        /// [RecurrenceVersionRecord] as JSON.
        var recurrenceData: Data?
        /// [MilestoneRecord] as JSON.
        var milestonesData: Data?
        /// [PauseRecord] as JSON.
        var pausesData: Data
        var closureKind: String?
        var closureDay: String?
        var isPinned: Bool

        init(id: UUID, categoryID: UUID, title: String, start: String, end: String, importance: Int, kind: String,
             difficulty: String?, total: Double?, unit: String?, initialValue: Double?, targetValue: Double?,
             smoothsRecentValues: Bool?, checkInTitle: String?, recurrenceData: Data?, milestonesData: Data?,
             pausesData: Data, closureKind: String?, closureDay: String?, isPinned: Bool) {
            self.id = id; self.categoryID = categoryID; self.legacyArea = nil; self.title = title
            self.start = start; self.end = end
            self.importance = importance; self.kind = kind; self.difficulty = difficulty; self.total = total
            self.unit = unit; self.initialValue = initialValue; self.targetValue = targetValue
            self.smoothsRecentValues = smoothsRecentValues; self.checkInTitle = checkInTitle
            self.recurrenceData = recurrenceData
            self.milestonesData = milestonesData; self.pausesData = pausesData
            self.closureKind = closureKind; self.closureDay = closureDay; self.isPinned = isPinned
        }
    }

    @Model
    final class MissionModel {
        var id: UUID
        var categoryID: UUID?
        @Attribute(originalName: "area") var legacyArea: String?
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

        init(id: UUID, categoryID: UUID, title: String, difficulty: String, schedule: String, recurrenceData: Data?,
             due: String?, createdOn: String, goalID: UUID?, contribution: Double, archivedOn: String?, isPinned: Bool) {
            self.id = id; self.categoryID = categoryID; self.legacyArea = nil; self.title = title; self.difficulty = difficulty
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
        var categoryID: UUID?
        @Attribute(originalName: "area") var legacyArea: String?
        var kind: String
        var refID: UUID
        var milestoneID: UUID?
        var amount: Double
        var difficulty: String
        var linkedGoalID: UUID?
        var contribution: Double

        init(id: UUID, timestamp: Date, day: String, categoryID: UUID, kind: String, refID: UUID, milestoneID: UUID?,
             amount: Double, difficulty: String, linkedGoalID: UUID?, contribution: Double) {
            self.id = id; self.timestamp = timestamp; self.day = day; self.categoryID = categoryID; self.legacyArea = nil
            self.kind = kind; self.refID = refID; self.milestoneID = milestoneID; self.amount = amount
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
}

typealias CategoryModel = SchemaV2.CategoryModel
typealias GoalModel = SchemaV2.GoalModel
typealias MissionModel = SchemaV2.MissionModel
typealias LogEntryModel = SchemaV2.LogEntryModel
typealias DayPlanModel = SchemaV2.DayPlanModel
