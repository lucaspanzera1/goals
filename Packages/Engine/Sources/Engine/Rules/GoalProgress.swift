import Foundation

public enum Pace: String, Hashable, Sendable {
    case ahead, onTrack, behind

    static func compare(actual: Double, expected: Double, tolerance: Double) -> Pace {
        if actual > expected + tolerance { return .ahead }
        if actual < expected - tolerance { return .behind }
        return .onTrack
    }
}

public enum ProgressScope: Hashable, Sendable {
    /// The whole goal, from start to deadline.
    case whole
    /// The share of the goal that belongs to a calendar year.
    case year(Int)
}

public struct GoalProgress: Hashable, Sendable {
    public var goalID: UUID
    /// Progress toward the goal, 0...1.
    public var value: Double
    /// Recurring goals: average fulfillment of the planned periods, 0...1.
    public var fulfillment: Double?
    /// Progress expected by today, 0...1, in the same units as `value`.
    public var expected: Double
    public var pace: Pace
}

public enum GoalProgressCalculator {
    /// Progress of a goal, or nil if the goal has no part in `scope` or holds invalid data.
    ///
    /// Year scope: recurring goals count only their periods inside the year;
    /// other kinds count only in the year of their deadline, with total progress.
    public static func progress(
        of goal: Goal, in state: GameState, today: DayKey,
        scope: ProgressScope = .whole, balance: GameBalance = .standard
    ) -> GoalProgress? {
        var state = state
        state.logs = state.logs.filter(goal.countsForProgress) // closed goals are frozen
        switch goal.kind {
        case .recurring:
            return recurringProgress(goal, state: state, today: today, scope: scope, balance: balance)
        case .cumulative, .targetValue, .milestones:
            if case .year(let year) = scope, goal.end.year != year { return nil }
            guard let value = nonRecurringValue(goal, state: state, today: today, balance: balance) else { return nil }
            let expected = elapsedShare(of: goal.start...max(goal.start, goal.end), today: today)
            return GoalProgress(
                goalID: goal.id, value: value, fulfillment: nil, expected: expected,
                pace: .compare(actual: value, expected: expected, tolerance: balance.paceTolerance)
            )
        }
    }

    // MARK: Recurring

    /// Fulfillment of the planned periods in `range` (future periods count as 0)
    /// and the share of the plan already behind us. Periods are planned up to the
    /// original deadline even if the goal was closed; logs from the closing day on are ignored.
    public static func recurringFulfillment(
        of goal: Goal, in state: GameState, range: ClosedRange<DayKey>, today: DayKey
    ) -> (fulfillment: Double, passedShare: Double)? {
        var plannedGoal = goal
        plannedGoal.closure = nil
        guard let source = MissionSource(goal: plannedGoal), let recurrence = source.recurrence else { return nil }
        var state = state
        state.logs = state.logs.filter(goal.countsForProgress)
        let slots = Periods.slots(for: recurrence, in: range) { source.isPaused(on: $0, in: state) }
        let logs = state.logs.filter(source.matches)
        var totalWeight = 0.0
        var achieved = 0.0
        var passed = 0.0
        for slot in slots {
            let done = slot.window.lowerBound <= today ? source.done(in: slot.window, rule: slot.rule, logs: logs) : 0
            // An optional month enters as a whole month, only once its full target is met.
            if slot.isOptional {
                guard done >= slot.target - 1e-9 else { continue }
                totalWeight += 1
                achieved += 1
                passed += 1
                continue
            }
            totalWeight += slot.weight
            if slot.window.upperBound < today { passed += slot.weight }
            achieved += slot.weight * min(1, done / slot.target)
        }
        guard totalWeight > 0 else { return nil }
        return (achieved / totalWeight, passed / totalWeight)
    }

    private static func recurringProgress(
        _ goal: Goal, state: GameState, today: DayKey, scope: ProgressScope, balance: GameBalance
    ) -> GoalProgress? {
        guard goal.start <= goal.end else { return nil }
        var range = goal.start...goal.end
        if case .year(let year) = scope {
            if year == goal.start.year && goal.isWarmingUp(balance: balance) { return nil }
            guard let clipped = range.intersection(DayKey.yearRange(year)) else { return nil }
            range = clipped
        }
        guard let result = recurringFulfillment(of: goal, in: state, range: range, today: today) else { return nil }
        let threshold = balance.recurringCompletionThreshold
        let value = min(1, result.fulfillment / threshold)
        // Expected fulfillment is threshold × passed share; in progress units that is the passed share.
        let expected = min(1, result.passedShare)
        return GoalProgress(
            goalID: goal.id, value: value, fulfillment: result.fulfillment, expected: expected,
            pace: .compare(actual: value, expected: expected, tolerance: balance.paceTolerance)
        )
    }

    // MARK: Other kinds

    private static func nonRecurringValue(_ goal: Goal, state: GameState, today: DayKey, balance: GameBalance) -> Double? {
        switch goal.kind {
        case .recurring:
            return nil
        case .cumulative(let total, _):
            guard total > 0 else { return nil }
            return clamp(cumulativeSum(goal.id, logs: state.logs) / total)
        case .targetValue(let spec):
            guard spec.isValid else { return nil }
            let current = currentValue(of: goal.id, spec: spec, logs: state.logs, asOf: today, balance: balance) ?? spec.initial
            return targetValueProgress(spec, current: current)
        case .milestones(let milestones):
            let total = milestones.reduce(0) { $0 + $1.weight }
            guard total > 0 else { return nil }
            let done = Set(state.logs.compactMap { log -> UUID? in
                if case .milestone(let goalID, let milestoneID) = log.kind, goalID == goal.id { return milestoneID }
                return nil
            })
            return clamp(milestones.filter { done.contains($0.id) }.reduce(0) { $0 + $1.weight } / total)
        }
    }

    static func cumulativeSum(_ goalID: UUID, logs: [LogEntry]) -> Double {
        logs.reduce(0) { sum, log in sum + cumulativeAmount(of: log, for: goalID) }
    }

    static func cumulativeAmount(of log: LogEntry, for goalID: UUID) -> Double {
        if case .increment(let id) = log.kind, id == goalID { return log.amount }
        if log.linkedGoalID == goalID { return log.contribution }
        return 0
    }

    /// Works for targets above or below the initial value.
    static func targetValueProgress(_ spec: TargetValueSpec, current: Double) -> Double {
        clamp((current - spec.initial) / (spec.target - spec.initial))
    }

    /// Smoothed goals: average of the measurements of the last N days, or the latest
    /// one if there is none in that window. Otherwise: the latest measurement.
    public static func currentValue(
        of goalID: UUID, spec: TargetValueSpec, logs: [LogEntry], asOf day: DayKey,
        balance: GameBalance = .standard
    ) -> Double? {
        let measurements = logs.filter {
            if case .measurement(let id) = $0.kind { return id == goalID && $0.day <= day }
            return false
        }.sorted(by: LogEntry.chronological)
        guard let latest = measurements.last else { return nil }
        guard spec.smoothsRecentValues else { return latest.amount }
        let windowStart = day.adding(days: -(balance.smoothingWindowDays - 1))
        let recent = measurements.filter { $0.day >= windowStart }
        guard !recent.isEmpty else { return latest.amount }
        return recent.reduce(0) { $0 + $1.amount } / Double(recent.count)
    }

    /// Share of the days before today inside `range`.
    static func elapsedShare(of range: ClosedRange<DayKey>, today: DayKey) -> Double {
        clamp(Double(today - range.lowerBound) / Double(range.dayCount))
    }

    static func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
}
