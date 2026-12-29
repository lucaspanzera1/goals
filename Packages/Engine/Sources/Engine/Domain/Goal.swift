import Foundation

public struct Milestone: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var weight: Double

    public init(id: UUID = UUID(), title: String, weight: Double = 1) {
        self.id = id
        self.title = title
        self.weight = weight
    }
}

public struct TargetValueSpec: Hashable, Sendable {
    public var initial: Double
    public var target: Double
    public var unit: String
    /// Expected measuring frequency (e.g. weekly weigh-in). Generates a mission.
    public var checkIn: Recurrence?
    /// If true, "current" is the average of the recent window (used for weight).
    public var smoothsRecentValues: Bool

    public init(initial: Double, target: Double, unit: String, checkIn: Recurrence? = nil, smoothsRecentValues: Bool = false) {
        self.initial = initial
        self.target = target
        self.unit = unit
        self.checkIn = checkIn
        self.smoothsRecentValues = smoothsRecentValues
    }

    public var isValid: Bool { target != initial }
}

public enum GoalKind: Hashable, Sendable {
    /// Reach a target every period. Generates its own mission.
    case recurring(Recurrence, difficulty: Difficulty)
    /// Add up to a total.
    case cumulative(total: Double, unit: String)
    /// Go from an initial value to a target (up or down).
    case targetValue(TargetValueSpec)
    /// Weighted steps.
    case milestones([Milestone])
}

/// Stored status. "Completed" is derived from the log history, so undo works.
public enum GoalStatus: Hashable, Sendable {
    case active, paused, archived
}

public struct Goal: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var area: Area
    public var title: String
    public var start: DayKey
    public var end: DayKey
    /// 1...3, weight in the year percentage.
    public var importance: Int
    public var kind: GoalKind
    public var pauses: [DayRange]
    /// First day the goal is no longer active (closed by the user).
    public var archivedOn: DayKey?
    public var isPinned: Bool

    public init(
        id: UUID = UUID(), area: Area, title: String, start: DayKey, end: DayKey,
        importance: Int = GameBalance.standard.defaultImportance, kind: GoalKind,
        pauses: [DayRange] = [], archivedOn: DayKey? = nil, isPinned: Bool = false
    ) {
        self.id = id
        self.area = area
        self.title = title
        self.start = start
        self.end = end
        self.importance = importance
        self.kind = kind
        self.pauses = pauses
        self.archivedOn = archivedOn
        self.isPinned = isPinned
    }

    /// Last planned day: the deadline, or the day before archiving if earlier.
    public var effectiveEnd: DayKey {
        guard let archivedOn else { return end }
        return min(end, archivedOn.adding(days: -1))
    }

    public var activeRange: ClosedRange<DayKey>? {
        start <= effectiveEnd ? start...effectiveEnd : nil
    }

    public func isPaused(on day: DayKey) -> Bool { pauses.covers(day) }

    public func status(on day: DayKey) -> GoalStatus {
        if let archivedOn, day >= archivedOn { return .archived }
        return isPaused(on: day) ? .paused : .active
    }
}
