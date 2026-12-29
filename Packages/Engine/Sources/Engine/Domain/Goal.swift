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
    /// If true, "current" is the average of the recent window (e.g. for weight).
    public var smoothsRecentValues: Bool
    /// Name of the check-in mission, such as "Registrar peso". Nil: the app's neutral name.
    public var checkInTitle: String?

    public init(initial: Double, target: Double, unit: String, checkIn: Recurrence? = nil, smoothsRecentValues: Bool = false,
                checkInTitle: String? = nil) {
        self.initial = initial
        self.target = target
        self.unit = unit
        self.checkIn = checkIn
        self.smoothsRecentValues = smoothsRecentValues
        self.checkInTitle = checkInTitle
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
    case active, paused, archived, removedFromYear
}

/// How a goal was closed before completion. Both stop its missions from the
/// given day on, never give the completion bonus and can be undone (set to nil).
public enum GoalClosure: Hashable, Sendable {
    /// Stays in the year percentage with frozen progress. Recurring goals keep
    /// every period planned up to the original deadline; later ones count 0.
    case archived(on: DayKey)
    /// Leaves the year percentage (progress and weight). History, attributes
    /// and respect already earned are kept.
    case removedFromYear(on: DayKey)

    /// First day the goal is no longer active.
    public var day: DayKey {
        switch self {
        case .archived(let day), .removedFromYear(let day): day
        }
    }
}

public struct Goal: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var category: CategoryID
    public var title: String
    public var start: DayKey
    public var end: DayKey
    /// 1...3, weight in the year percentage.
    public var importance: Int
    public var kind: GoalKind
    public var pauses: [DayRange]
    public var closure: GoalClosure?
    public var isPinned: Bool

    public init(
        id: UUID = UUID(), category: CategoryID, title: String, start: DayKey, end: DayKey,
        importance: Int = GameBalance.standard.defaultImportance, kind: GoalKind,
        pauses: [DayRange] = [], closure: GoalClosure? = nil, isPinned: Bool = false
    ) {
        self.id = id
        self.category = category
        self.title = title
        self.start = start
        self.end = end
        self.importance = importance
        self.kind = kind
        self.pauses = pauses
        self.closure = closure
        self.isPinned = isPinned
    }

    /// Last day the goal's missions run: the deadline, or the day before closing if earlier.
    public var effectiveEnd: DayKey {
        guard let closure else { return end }
        return min(end, closure.day.adding(days: -1))
    }

    /// Days on which the goal generates missions.
    public var activeRange: ClosedRange<DayKey>? {
        start <= effectiveEnd ? start...effectiveEnd : nil
    }

    public func isPaused(on day: DayKey) -> Bool { pauses.covers(day) }

    /// Warm-up: a recurring goal that starts in the last `endOfYearWindowDays` days
    /// of a year and ends in a later year counts in the year percentage only from
    /// January 1. Until then its entries still give respect and attributes.
    public func isWarmingUp(balance: GameBalance = .standard) -> Bool {
        guard case .recurring = kind else { return false }
        return end.year > start.year && start.endOfYear - start < balance.endOfYearWindowDays
    }

    /// Whether a log counts toward this goal's progress: logs from the closing day on are ignored.
    func countsForProgress(_ log: LogEntry) -> Bool {
        closure.map { log.day < $0.day } ?? true
    }

    var isRemovedFromYear: Bool {
        if case .removedFromYear = closure { return true }
        return false
    }

    public func status(on day: DayKey) -> GoalStatus {
        if let closure, day >= closure.day {
            switch closure {
            case .archived: return .archived
            case .removedFromYear: return .removedFromYear
            }
        }
        return isPaused(on: day) ? .paused : .active
    }
}
