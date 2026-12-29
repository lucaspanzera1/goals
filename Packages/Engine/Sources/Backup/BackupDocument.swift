import Foundation

/// The backup file: a versioned JSON snapshot of everything the user created.
/// It is also the shape the app stores, so loading the app and importing a
/// backup go through the same validation.
public struct BackupDocument: Codable, Hashable, Sendable {
    public static let formatName = "goals-backup"
    /// Names written by earlier builds of the app (it was called "Cem"). Still accepted.
    public static let legacyFormatNames: Set<String> = ["cem-backup"]

    public static func isKnownFormat(_ name: String?) -> Bool {
        guard let name else { return false }
        return name == formatName || legacyFormatNames.contains(name)
    }
    /// 2: categories made by the user. 1: the six fixed areas (still imported).
    public static let currentVersion = 2

    public var format: String
    public var version: Int
    /// Milliseconds since 1970.
    public var exportedAt: Int64
    public var goals: [GoalRecord]
    public var missions: [MissionRecord]
    public var logs: [LogRecord]
    public var dayPlans: [DayPlanRecord]
    /// Format 2.
    public var categories: [CategoryRecord]?
    /// Format 1 only: pauses of the fixed areas.
    public var areaPauses: [AreaPauseRecord]?

    public init(
        format: String = BackupDocument.formatName, version: Int = BackupDocument.currentVersion,
        exportedAt: Int64, goals: [GoalRecord], missions: [MissionRecord], logs: [LogRecord],
        dayPlans: [DayPlanRecord], categories: [CategoryRecord]? = nil, areaPauses: [AreaPauseRecord]? = nil
    ) {
        self.format = format
        self.version = version
        self.exportedAt = exportedAt
        self.goals = goals
        self.missions = missions
        self.logs = logs
        self.dayPlans = dayPlans
        self.categories = categories
        self.areaPauses = areaPauses
    }
}

public struct CategoryRecord: Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    /// SF Symbol name.
    public var icon: String
    public var order: Int
    public var pauses: [PauseRecord]
    public var archivedOn: String?
    /// Suggestion it came from, if any.
    public var template: String?

    public init(id: UUID, name: String, icon: String, order: Int, pauses: [PauseRecord] = [], archivedOn: String? = nil,
                template: String? = nil) {
        self.id = id; self.name = name; self.icon = icon; self.order = order; self.pauses = pauses; self.archivedOn = archivedOn
        self.template = template
    }
}

/// Days are `YYYY-MM-DD` strings; enums are their raw English names.
public struct GoalRecord: Codable, Hashable, Sendable {
    public var id: UUID
    /// Format 2.
    public var category: UUID?
    /// Format 1: one of the fixed areas.
    public var area: String?
    public var title: String
    public var start: String
    public var end: String
    public var importance: Int
    /// recurring | cumulative | targetValue | milestones
    public var kind: String
    /// recurring: difficulty of the generated mission.
    public var difficulty: String?
    /// cumulative
    public var total: Double?
    /// cumulative, targetValue
    public var unit: String?
    /// targetValue
    public var initial: Double?
    public var target: Double?
    public var smoothsRecentValues: Bool?
    /// targetValue: name of the check-in mission ("Registrar peso").
    public var checkInTitle: String?
    /// recurring: the rule history. targetValue: the check-in history, if any.
    public var recurrence: [RecurrenceVersionRecord]?
    /// milestones, in order.
    public var milestones: [MilestoneRecord]?
    public var pauses: [PauseRecord]
    public var closure: ClosureRecord?
    public var isPinned: Bool

    public init(
        id: UUID, category: UUID, title: String, start: String, end: String, importance: Int, kind: String,
        difficulty: String? = nil, total: Double? = nil, unit: String? = nil, initial: Double? = nil,
        target: Double? = nil, smoothsRecentValues: Bool? = nil, recurrence: [RecurrenceVersionRecord]? = nil,
        milestones: [MilestoneRecord]? = nil, pauses: [PauseRecord] = [], closure: ClosureRecord? = nil,
        isPinned: Bool = false
    ) {
        self.id = id; self.category = category; self.title = title; self.start = start; self.end = end
        self.importance = importance; self.kind = kind; self.difficulty = difficulty; self.total = total
        self.unit = unit; self.initial = initial; self.target = target
        self.smoothsRecentValues = smoothsRecentValues; self.recurrence = recurrence
        self.milestones = milestones; self.pauses = pauses; self.closure = closure; self.isPinned = isPinned
    }
}

public struct RecurrenceVersionRecord: Codable, Hashable, Sendable {
    public var effectiveFrom: String
    /// daily | weekdays | weekly | monthly
    public var period: String
    /// ISO weekdays (1 = Monday) for `weekdays`.
    public var weekdays: [Int]?
    /// check | count | quantity
    public var target: String
    public var amount: Double
    public var unit: String?

    public init(effectiveFrom: String, period: String, weekdays: [Int]? = nil, target: String, amount: Double, unit: String? = nil) {
        self.effectiveFrom = effectiveFrom; self.period = period; self.weekdays = weekdays
        self.target = target; self.amount = amount; self.unit = unit
    }
}

public struct MilestoneRecord: Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var weight: Double

    public init(id: UUID, title: String, weight: Double) {
        self.id = id; self.title = title; self.weight = weight
    }
}

public struct PauseRecord: Codable, Hashable, Sendable {
    public var start: String
    public var end: String?

    public init(start: String, end: String? = nil) {
        self.start = start; self.end = end
    }
}

public struct ClosureRecord: Codable, Hashable, Sendable {
    /// archived | removedFromYear
    public var kind: String
    public var day: String

    public init(kind: String, day: String) {
        self.kind = kind; self.day = day
    }
}

public struct MissionRecord: Codable, Hashable, Sendable {
    public var id: UUID
    /// Format 2.
    public var category: UUID?
    /// Format 1: one of the fixed areas.
    public var area: String?
    public var title: String
    public var difficulty: String
    /// recurring | once
    public var schedule: String
    public var recurrence: [RecurrenceVersionRecord]?
    public var due: String?
    public var createdOn: String
    public var goalID: UUID?
    public var contribution: Double
    public var archivedOn: String?
    public var isPinned: Bool

    public init(
        id: UUID, category: UUID, title: String, difficulty: String, schedule: String,
        recurrence: [RecurrenceVersionRecord]? = nil, due: String? = nil, createdOn: String,
        goalID: UUID? = nil, contribution: Double = 0, archivedOn: String? = nil, isPinned: Bool = false
    ) {
        self.id = id; self.category = category; self.title = title; self.difficulty = difficulty
        self.schedule = schedule; self.recurrence = recurrence; self.due = due; self.createdOn = createdOn
        self.goalID = goalID; self.contribution = contribution; self.archivedOn = archivedOn; self.isPinned = isPinned
    }
}

public struct LogRecord: Codable, Hashable, Sendable {
    public var id: UUID
    /// Milliseconds since 1970.
    public var timestamp: Int64
    public var day: String
    /// Format 2.
    public var category: UUID?
    /// Format 1: one of the fixed areas.
    public var area: String?
    /// mission | measurement | milestone | increment
    public var kind: String
    /// Mission id (mission) or goal id (the others).
    public var refID: UUID
    public var milestoneID: UUID?
    public var amount: Double
    public var difficulty: String
    public var linkedGoalID: UUID?
    public var contribution: Double

    public init(
        id: UUID, timestamp: Int64, day: String, category: UUID, kind: String, refID: UUID,
        milestoneID: UUID? = nil, amount: Double, difficulty: String, linkedGoalID: UUID? = nil, contribution: Double = 0
    ) {
        self.id = id; self.timestamp = timestamp; self.day = day; self.category = category; self.kind = kind
        self.refID = refID; self.milestoneID = milestoneID; self.amount = amount; self.difficulty = difficulty
        self.linkedGoalID = linkedGoalID; self.contribution = contribution
    }
}

public struct DayPlanRecord: Codable, Hashable, Sendable {
    public var day: String
    public var missionIDs: [UUID]

    public init(day: String, missionIDs: [UUID]) {
        self.day = day; self.missionIDs = missionIDs
    }
}

public struct AreaPauseRecord: Codable, Hashable, Sendable {
    public var area: String
    public var start: String
    public var end: String?

    public init(area: String, start: String, end: String? = nil) {
        self.area = area; self.start = start; self.end = end
    }
}
