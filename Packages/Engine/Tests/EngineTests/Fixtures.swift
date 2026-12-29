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
        _ area: Area = .reading, _ period: PeriodKind, _ target: RecurringTarget,
        from start: DayKey, to end: DayKey, importance: Int = 2,
        difficulty: Difficulty = .medium, id: UUID = UUID(), pinned: Bool = false
    ) -> Goal {
        Goal(
            id: id, area: area, title: "R", start: start, end: end, importance: importance,
            kind: .recurring(Recurrence(RecurrenceRule(period: period, target: target), from: start), difficulty: difficulty),
            isPinned: pinned
        )
    }

    /// Same as above, in the reading area.
    static func recurring(
        _ period: PeriodKind, _ target: RecurringTarget, from start: DayKey, to end: DayKey,
        importance: Int = 2, difficulty: Difficulty = .medium, id: UUID = UUID(), pinned: Bool = false
    ) -> Goal {
        recurring(.reading, period, target, from: start, to: end, importance: importance, difficulty: difficulty, id: id, pinned: pinned)
    }

    /// A log of progress on a mission (derived missions use the goal id).
    static func did(
        _ id: UUID, on day: DayKey, area: Area = .reading, amount: Double = 1,
        difficulty: Difficulty = .medium, minute: Int = 0,
        linkedGoal: UUID? = nil, contribution: Double = 0
    ) -> LogEntry {
        LogEntry(
            timestamp: time(day, minute: minute), day: day, area: area, kind: .mission(id),
            amount: amount, difficulty: difficulty, linkedGoalID: linkedGoal, contribution: contribution
        )
    }

    static func measured(_ goalID: UUID, _ value: Double, on day: DayKey, area: Area = .weight, minute: Int = 0) -> LogEntry {
        LogEntry(
            timestamp: time(day, minute: minute), day: day, area: area, kind: .measurement(goalID: goalID),
            amount: value, difficulty: GameBalance.standard.measurementDifficulty
        )
    }

    static func milestone(_ goalID: UUID, _ milestoneID: UUID, on day: DayKey, area: Area = .college) -> LogEntry {
        LogEntry(timestamp: time(day), day: day, area: area, kind: .milestone(goalID: goalID, milestoneID: milestoneID))
    }

    static func increment(_ goalID: UUID, _ amount: Double, on day: DayKey, area: Area = .reading) -> LogEntry {
        LogEntry(timestamp: time(day), day: day, area: area, kind: .increment(goalID: goalID), amount: amount)
    }
}
