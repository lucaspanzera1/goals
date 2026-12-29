public struct AttributeState: Hashable, Sendable {
    /// Internal value, 0...attributeMax.
    public var value: Double
    /// Highest value ever reached; the floor is a share of it.
    public var peak: Double

    public static let zero = AttributeState(value: 0, peak: 0)

    /// Value on screen (0...10), rounded to nearest: 10 from 95 up.
    public func display(balance: GameBalance = .standard) -> Int {
        let step = balance.attributeMax / Double(balance.attributeDisplayMax)
        return min(balance.attributeDisplayMax, max(0, Int((value / step).rounded())))
    }
}

public enum AttributeCalculator {
    /// Replays each category day by day from its first record up to `today`.
    ///
    /// - Each completion adds `gain(difficulty) × (1 − value/max)`.
    /// - After `tolerance` days in a row with no record in the category, it loses
    ///   `decayPerDay` per day, never below `floorRatio × peak`.
    /// - Paused days neither decay nor count toward the streak.
    /// - Today is not over yet, so it never decays.
    public static func attributes(
        in state: GameState, completions: [CompletionEvent], today: DayKey,
        balance: GameBalance = .standard
    ) -> [CategoryID: AttributeState] {
        let sources = MissionSource.all(in: state, balance: balance)
        var result: [CategoryID: AttributeState] = [:]
        for category in state.allCategoryIDs {
            let gains = completions.filter { $0.category == category && $0.day <= today }
            let activity = Set(state.logs.filter { $0.category == category }.map(\.day))
            let categorySources = sources.filter { $0.category == category }
            result[category] = replay(
                category: category, gains: gains, activity: activity, state: state, today: today, balance: balance,
                tolerance: { tolerance(on: $0, sources: categorySources, state: state, balance: balance) }
            )
        }
        return result
    }

    static func replay(
        category: CategoryID, gains: [CompletionEvent], activity: Set<DayKey>, state: GameState, today: DayKey,
        balance: GameBalance, tolerance: (DayKey) -> Int
    ) -> AttributeState {
        let firstDay = [activity.min(), gains.first?.day].compactMap { $0 }.min()
        guard let firstDay, firstDay <= today else { return .zero }
        let gainsByDay = Dictionary(grouping: gains, by: \.day)
        var value = 0.0, peak = 0.0
        var inactiveStreak = 0
        var day = firstDay
        while day <= today {
            for gain in gainsByDay[day] ?? [] {
                value += balance.gain(for: gain.difficulty) * (1 - value / balance.attributeMax)
                value = min(balance.attributeMax, value)
                peak = max(peak, value)
            }
            if day < today {
                if activity.contains(day) {
                    inactiveStreak = 0
                } else if !state.isCategoryPaused(category, on: day) {
                    inactiveStreak += 1
                    if inactiveStreak > tolerance(day) {
                        value = max(peak * balance.floorRatio, value - balance.decayPerDay, 0)
                    }
                }
            }
            day = day.adding(days: 1)
        }
        return AttributeState(value: value, peak: peak)
    }

    /// Days without records allowed before decay: the longest expected interval of
    /// the most frequent recurring mission of the category active that day, at least
    /// the minimum. Check-ins (e.g. weekly weigh-in) count as recurring.
    public static func tolerance(
        on day: DayKey, sources: [MissionSource], state: GameState, balance: GameBalance = .standard
    ) -> Int {
        let intervals = sources.compactMap { source -> Int? in
            guard let recurrence = source.recurrence,
                  source.activeRange?.contains(day) == true,
                  !source.pauses.covers(day),
                  let rule = recurrence.rule(on: day)
            else { return nil }
            return maxInterval(of: rule, balance: balance)
        }
        return max(balance.minimumDecayToleranceDays, intervals.min() ?? 0)
    }

    /// Longest expected gap, in days, between two records under `rule`.
    public static func maxInterval(of rule: RecurrenceRule, balance: GameBalance = .standard) -> Int {
        let times = Double(rule.target.expectedTimes)
        switch rule.period {
        case .daily:
            return 1
        case .weekdays(let days):
            let sorted = days.map(\.rawValue).sorted()
            guard let first = sorted.first, let last = sorted.last, sorted.count > 1 else { return 7 }
            let gaps = zip(sorted, sorted.dropFirst()).map { $1 - $0 } + [first + 7 - last]
            return gaps.max()!
        case .weekly:
            return Int((7 / times).rounded(.up))
        case .monthly:
            return Int((Double(balance.monthlyIntervalDays) / times).rounded(.up))
        }
    }
}
