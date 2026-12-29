import Foundation
@testable import Engine

/// Shorthand for building test data.
enum F {
    static func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }

    /// A timestamp at noon UTC of the day, plus `minute` minutes (ordering only).
    static func time(_ day: DayKey, minute: Int = 0) -> Date {
        Date(timeIntervalSince1970: TimeInterval(day.ordinal * 86_400 + 12 * 3600 + minute * 60))
    }

    static func recurring(
        _ category: CategoryID = .reading, _ period: PeriodKind, _ target: RecurringTarget,
        from start: DayKey, to end: DayKey, importance: Int = 2,
        difficulty: Difficulty = .medium, id: UUID = UUID(), pinned: Bool = false
    ) -> Goal {
        Goal(
            id: id, category: category, title: "R", start: start, end: end, importance: importance,
            kind: .recurring(Recurrence(RecurrenceRule(period: period, target: target), from: start), difficulty: difficulty),
            isPinned: pinned
        )
    }

    /// Same as above, in the reading category.
    static func recurring(
        _ period: PeriodKind, _ target: RecurringTarget, from start: DayKey, to end: DayKey,
        importance: Int = 2, difficulty: Difficulty = .medium, id: UUID = UUID(), pinned: Bool = false
    ) -> Goal {
        recurring(.reading, period, target, from: start, to: end, importance: importance, difficulty: difficulty, id: id, pinned: pinned)
    }

    /// A log of progress on a mission (derived missions use the goal id).
    static func did(
        _ id: UUID, on day: DayKey, category: CategoryID = .reading, amount: Double = 1,
        difficulty: Difficulty = .medium, minute: Int = 0,
        linkedGoal: UUID? = nil, contribution: Double = 0
    ) -> LogEntry {
        LogEntry(
            timestamp: time(day, minute: minute), day: day, category: category, kind: .mission(id),
            amount: amount, difficulty: difficulty, linkedGoalID: linkedGoal, contribution: contribution
        )
    }

    static func measured(_ goalID: UUID, _ value: Double, on day: DayKey, category: CategoryID = .weight, minute: Int = 0) -> LogEntry {
        LogEntry(
            timestamp: time(day, minute: minute), day: day, category: category, kind: .measurement(goalID: goalID),
            amount: value, difficulty: GameBalance.standard.measurementDifficulty
        )
    }

    static func milestone(_ goalID: UUID, _ milestoneID: UUID, on day: DayKey, category: CategoryID = .college) -> LogEntry {
        LogEntry(timestamp: time(day), day: day, category: category, kind: .milestone(goalID: goalID, milestoneID: milestoneID))
    }

    static func increment(_ goalID: UUID, _ amount: Double, on day: DayKey, category: CategoryID = .reading) -> LogEntry {
        LogEntry(timestamp: time(day), day: day, category: category, kind: .increment(goalID: goalID), amount: amount)
    }
}

/// Test categories: plain ids, named after the old areas only for readability.
extension CategoryID {
    static let college = CategoryID(UUID(uuidString: "C0000000-0000-4000-8000-000000000001")!)
    static let work = CategoryID(UUID(uuidString: "C0000000-0000-4000-8000-000000000002")!)
    static let gym = CategoryID(UUID(uuidString: "C0000000-0000-4000-8000-000000000003")!)
    static let reading = CategoryID(UUID(uuidString: "C0000000-0000-4000-8000-000000000004")!)
    static let food = CategoryID(UUID(uuidString: "C0000000-0000-4000-8000-000000000005")!)
    static let weight = CategoryID(UUID(uuidString: "C0000000-0000-4000-8000-000000000006")!)
}

extension GameState {
    /// A state whose categories are paused on the given ranges.
    init(goals: [Goal] = [], missions: [Mission] = [], logs: [LogEntry] = [], dayPlans: [DayPlan] = [],
         areaPauses: [CategoryID: [DayRange]]) {
        self.init(goals: goals, missions: missions, logs: logs, dayPlans: dayPlans,
                  categories: areaPauses.enumerated().map { index, entry in
                      GoalCategory(id: entry.key, name: "C\(index)", icon: "circle", order: index, pauses: entry.value)
                  })
    }
}
