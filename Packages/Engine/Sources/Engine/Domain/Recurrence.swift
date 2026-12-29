/// How a recurring goal or mission splits time into periods.
public enum PeriodKind: Hashable, Sendable {
    case daily
    /// Only on the given weekdays; each scheduled day is its own period.
    case weekdays(Set<Weekday>)
    /// Monday to Sunday.
    case weekly
    /// Calendar month.
    case monthly
}

/// What must be reached in each period.
public enum RecurringTarget: Hashable, Sendable {
    /// Done / not done (one time per period).
    case check
    /// A number of times.
    case count(Int)
    /// An amount with a unit (pages, minutes, liters).
    case quantity(Double, unit: String)

    public var amount: Double {
        switch self {
        case .check: 1
        case .count(let n): Double(n)
        case .quantity(let q, _): q
        }
    }

    public var isQuantity: Bool {
        if case .quantity = self { return true }
        return false
    }

    /// Times expected per period, for interval estimates. Quantities count as one.
    public var expectedTimes: Int {
        switch self {
        case .count(let n): max(1, n)
        case .check, .quantity: 1
        }
    }
}

public struct RecurrenceRule: Hashable, Sendable {
    public var period: PeriodKind
    public var target: RecurringTarget

    public init(period: PeriodKind, target: RecurringTarget) {
        self.period = period
        self.target = target
    }
}

public struct RecurrenceVersion: Hashable, Sendable {
    public var effectiveFrom: DayKey
    public var rule: RecurrenceRule

    public init(effectiveFrom: DayKey, rule: RecurrenceRule) {
        self.effectiveFrom = effectiveFrom
        self.rule = rule
    }
}

/// A recurrence whose rule may change over time. Changes take effect at the
/// start of the next period, so past periods keep the rule of their time.
public struct Recurrence: Hashable, Sendable {
    public private(set) var versions: [RecurrenceVersion]

    public init(_ rule: RecurrenceRule, from day: DayKey) {
        versions = [RecurrenceVersion(effectiveFrom: day, rule: rule)]
    }

    /// Restores a stored history. Versions are sorted; must not be empty.
    public init(versions: [RecurrenceVersion]) {
        precondition(!versions.isEmpty, "a recurrence needs at least one version")
        self.versions = versions.sorted { $0.effectiveFrom < $1.effectiveFrom }
    }

    public var currentRule: RecurrenceRule { versions.last!.rule }

    public func rule(on day: DayKey) -> RecurrenceRule? {
        versions.last { $0.effectiveFrom <= day }?.rule
    }

    /// First day of the period after the one containing `day`.
    public func nextPeriodStart(after day: DayKey) -> DayKey {
        guard let rule = rule(on: day) else { return versions[0].effectiveFrom }
        switch rule.period {
        case .daily, .weekdays: return day.adding(days: 1)
        case .weekly: return day.endOfWeek.adding(days: 1)
        case .monthly: return day.endOfMonth.adding(days: 1)
        }
    }

    /// Changes the rule from the next period on. Before the recurrence starts,
    /// the rule is simply replaced. A pending change is overwritten.
    public mutating func change(to rule: RecurrenceRule, on day: DayKey) {
        if day < versions[0].effectiveFrom {
            versions = [RecurrenceVersion(effectiveFrom: versions[0].effectiveFrom, rule: rule)]
            return
        }
        let from = nextPeriodStart(after: day)
        versions.removeAll { $0.effectiveFrom >= from }
        guard versions.last?.rule != rule else { return }
        versions.append(RecurrenceVersion(effectiveFrom: from, rule: rule))
    }

    /// The parts of `range` governed by each version.
    public func windows(in range: ClosedRange<DayKey>) -> [(rule: RecurrenceRule, days: ClosedRange<DayKey>)] {
        versions.indices.compactMap { i in
            let start = versions[i].effectiveFrom
            let end = i + 1 < versions.count ? versions[i + 1].effectiveFrom.adding(days: -1) : DayKey.distantFuture
            guard start <= end, let days = (start...end).intersection(range) else { return nil }
            return (versions[i].rule, days)
        }
    }
}
