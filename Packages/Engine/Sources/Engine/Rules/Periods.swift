/// One planned period of a recurrence, possibly clipped (start or end of the
/// goal, a year boundary, a rule change) and with paused days removed.
public struct PeriodSlot: Hashable, Sendable {
    public let rule: RecurrenceRule
    /// The whole calendar period (e.g. Monday to Sunday).
    public let full: ClosedRange<DayKey>
    /// The part of the period that is planned.
    public let window: ClosedRange<DayKey>
    /// Planned days in the window that are not paused.
    public let activeDays: Int
    /// Target for this slot: proportional to `activeDays`, except in an optional month.
    public let target: Double
    /// A month cut by the start or the end of the goal: the full target, and it
    /// enters the year's 100% only if met (a miss does not count against).
    public let isOptional: Bool

    /// Share of a full period this slot represents (0...1).
    public var weight: Double { Double(activeDays) / Double(full.dayCount) }
}

public enum Periods {
    /// The calendar period of `kind` containing `day`, or nil if the day is not scheduled.
    public static func fullPeriod(containing day: DayKey, for kind: PeriodKind) -> ClosedRange<DayKey>? {
        switch kind {
        case .daily: day...day
        case .weekdays(let days): days.contains(day.weekday) ? day...day : nil
        case .weekly: day.startOfWeek...day.endOfWeek
        case .monthly: day.startOfMonth...day.endOfMonth
        }
    }

    /// All slots of `recurrence` inside `range`. Fully paused periods are left out.
    public static func slots(
        for recurrence: Recurrence, in range: ClosedRange<DayKey>,
        isPaused: (DayKey) -> Bool = { _ in false }
    ) -> [PeriodSlot] {
        var result: [PeriodSlot] = []
        for window in recurrence.windows(in: range) {
            var cursor = window.days.lowerBound
            while cursor <= window.days.upperBound {
                guard let full = fullPeriod(containing: cursor, for: window.rule.period) else {
                    cursor = cursor.adding(days: 1)
                    continue
                }
                if let slot = makeSlot(rule: window.rule, full: full, bounds: window.days, isPaused: isPaused) {
                    result.append(slot)
                }
                cursor = full.upperBound.adding(days: 1)
            }
        }
        return result
    }

    /// The slot containing `day`, if the day is planned.
    public static func slot(
        containing day: DayKey, for recurrence: Recurrence, in range: ClosedRange<DayKey>,
        isPaused: (DayKey) -> Bool = { _ in false }
    ) -> PeriodSlot? {
        guard range.contains(day),
              let window = recurrence.windows(in: range).first(where: { $0.days.contains(day) }),
              let full = fullPeriod(containing: day, for: window.rule.period)
        else { return nil }
        return makeSlot(rule: window.rule, full: full, bounds: window.days, isPaused: isPaused)
    }

    static func makeSlot(
        rule: RecurrenceRule, full: ClosedRange<DayKey>, bounds: ClosedRange<DayKey>,
        isPaused: (DayKey) -> Bool
    ) -> PeriodSlot? {
        guard let window = full.intersection(bounds) else { return nil }
        let activeDays = window.filter { !isPaused($0) }.count
        guard activeDays > 0 else { return nil }
        let isOptional: Bool = if case .monthly = rule.period { window != full } else { false }
        let fraction = isOptional ? 1 : Double(activeDays) / Double(full.dayCount)
        let target: Double = switch rule.target {
        case .quantity(let amount, _): amount * fraction
        case .check, .count: max(1, (rule.target.amount * fraction).rounded())
        }
        return PeriodSlot(rule: rule, full: full, window: window, activeDays: activeDays, target: target, isOptional: isOptional)
    }
}
