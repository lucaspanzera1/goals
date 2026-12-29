import Foundation

public enum LogKind: Hashable, Sendable {
    /// Progress on a mission. The id is the mission's, or the goal's for derived missions.
    case mission(UUID)
    /// A measured value of a target-value goal (e.g. weight).
    case measurement(goalID: UUID)
    /// A milestone reached.
    case milestone(goalID: UUID, milestoneID: UUID)
    /// A direct addition to a cumulative goal.
    case increment(goalID: UUID)
}

/// One thing that happened. The source of truth for every derived number.
/// Difficulty, amount and contribution are snapshots taken when logging,
/// so editing a mission never rewrites the past.
public struct LogEntry: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var timestamp: Date
    public var day: DayKey
    public var category: CategoryID
    public var kind: LogKind
    /// Times (1) or quantity for missions; the value for measurements;
    /// the amount added for increments.
    public var amount: Double
    public var difficulty: Difficulty
    /// Cumulative goal this entry adds to, and how much.
    public var linkedGoalID: UUID?
    public var contribution: Double

    public init(
        id: UUID = UUID(), timestamp: Date, day: DayKey, category: CategoryID, kind: LogKind,
        amount: Double = 1, difficulty: Difficulty = GameBalance.standard.defaultMissionDifficulty,
        linkedGoalID: UUID? = nil, contribution: Double = 0
    ) {
        self.id = id
        self.timestamp = timestamp
        self.day = day
        self.category = category
        self.kind = kind
        self.amount = amount
        self.difficulty = difficulty
        self.linkedGoalID = linkedGoalID
        self.contribution = contribution
    }

    /// Stable chronological order.
    static func chronological(_ a: LogEntry, _ b: LogEntry) -> Bool {
        if a.day != b.day { return a.day < b.day }
        if a.timestamp != b.timestamp { return a.timestamp < b.timestamp }
        return a.id.uuidString < b.id.uuidString
    }
}

/// The main missions chosen for a day, persisted so the list never reshuffles itself.
public struct DayPlan: Hashable, Sendable {
    public var day: DayKey
    public var missionIDs: [UUID]

    public init(day: DayKey, missionIDs: [UUID]) {
        self.day = day
        self.missionIDs = missionIDs
    }
}

/// Everything the engine reads.
public struct GameState: Sendable, Equatable {
    public var goals: [Goal]
    public var missions: [Mission]
    public var logs: [LogEntry]
    public var dayPlans: [DayPlan]
    public var categories: [GoalCategory]

    public init(
        goals: [Goal] = [], missions: [Mission] = [], logs: [LogEntry] = [],
        dayPlans: [DayPlan] = [], categories: [GoalCategory] = []
    ) {
        self.goals = goals
        self.missions = missions
        self.logs = logs
        self.dayPlans = dayPlans
        self.categories = categories
    }

    public func category(_ id: CategoryID) -> GoalCategory? {
        categories.first { $0.id == id }
    }

    public func isCategoryPaused(_ id: CategoryID, on day: DayKey) -> Bool {
        category(id)?.isPaused(on: day) ?? false
    }

    /// Every category the rules must consider: the known ones and any referenced by goals, missions or logs.
    public var allCategoryIDs: [CategoryID] {
        var ids = Set(categories.map(\.id))
        ids.formUnion(goals.map(\.category))
        ids.formUnion(missions.map(\.category))
        ids.formUnion(logs.map(\.category))
        return ids.sorted()
    }

    /// The state as seen on `today`: entries dated in the future are ignored.
    func visible(on today: DayKey) -> GameState {
        var copy = self
        copy.logs = logs.filter { $0.day <= today }
        copy.dayPlans = dayPlans.filter { $0.day <= today }
        return copy
    }
}
