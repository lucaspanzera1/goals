public struct YearProgress: Hashable, Sendable {
    public var year: Int
    /// 0...100 with one decimal.
    public var percent: Double
    /// Where the percentage would be at an even pace, 0...100 with one decimal.
    public var expectedPercent: Double
    public var pace: Pace
    public var goals: [GoalProgress]
}

public enum YearSummary: Hashable, Sendable {
    /// No goal counts toward this year: show an invitation, not 0%.
    case noGoals
    /// No goal counts this year, but recurring goals started in its last days are
    /// warming up for `year` (the next one), which begins in `daysLeft` days.
    case warmUp(year: Int, daysLeft: Int)
    case progress(YearProgress)
}

public enum YearProgressCalculator {
    /// Importance-weighted average progress of the goals that count in `year`.
    /// Goals paused today (by themselves or by their category) and goals removed
    /// from the year are left out; archived goals stay with frozen progress.
    public static func summary(
        of state: GameState, year: Int, today: DayKey, balance: GameBalance = .standard
    ) -> YearSummary {
        var entries: [(importance: Double, progress: GoalProgress)] = []
        for goal in state.goals {
            guard !goal.isRemovedFromYear, !goal.isPaused(on: today), !state.isCategoryPaused(goal.category, on: today) else { continue }
            guard let progress = GoalProgressCalculator.progress(
                of: goal, in: state, today: today, scope: .year(year), balance: balance
            ) else { continue }
            entries.append((Double(goal.importance), progress))
        }
        guard !entries.isEmpty else {
            let warming = state.goals.contains { goal in
                goal.start.year == year && goal.isWarmingUp(balance: balance) && !goal.isRemovedFromYear
                    && !goal.isPaused(on: today) && !state.isCategoryPaused(goal.category, on: today)
            }
            guard warming else { return .noGoals }
            return .warmUp(year: year + 1, daysLeft: DayKey(year: year + 1, month: 1, day: 1) - today)
        }
        let totalWeight = entries.reduce(0) { $0 + $1.importance }
        let value = entries.reduce(0) { $0 + $1.importance * $1.progress.value } / totalWeight
        let expected = entries.reduce(0) { $0 + $1.importance * $1.progress.expected } / totalWeight
        return .progress(YearProgress(
            year: year,
            percent: percent(value),
            expectedPercent: percent(expected),
            pace: .compare(actual: value, expected: expected, tolerance: balance.paceTolerance),
            goals: entries.map(\.progress)
        ))
    }

    /// Rounds half up; the tiny nudge keeps values like 18.75 from becoming 18.7 through float error.
    static func percent(_ share: Double) -> Double {
        (min(1, max(0, share)) * 1000 + 1e-7).rounded() / 10
    }
}
