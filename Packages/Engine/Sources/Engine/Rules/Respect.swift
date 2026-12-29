import Foundation

public enum RespectKind: Hashable, Sendable {
    case mission(Difficulty)
    case dayComplete
    case milestone
    case goalCompleted
}

/// Respect earned by one thing that happened. `key` is stable across
/// recomputations, so the app can tell which events were already celebrated.
public struct RespectEvent: Hashable, Sendable {
    public var key: String
    public var kind: RespectKind
    public var points: Int
    public var day: DayKey
}

public enum RespectLedger {
    /// All respect earned up to `today`, derived from the history.
    /// Removing a log removes the respect it produced.
    public static func events(
        in state: GameState, completions: [CompletionEvent], today: DayKey,
        balance: GameBalance = .standard
    ) -> [RespectEvent] {
        var events = completions.map {
            RespectEvent(key: "mission:\($0.logID.uuidString)", kind: .mission($0.difficulty),
                         points: balance.respect(for: $0.difficulty), day: $0.day)
        }
        events += dayCompleteEvents(state, today: today, balance: balance)
        events += milestoneEvents(state, balance: balance)
        events += state.goals.compactMap { goalCompletedEvent($0, state: state, today: today, balance: balance) }
        return events.sorted { ($0.day, $0.key) < ($1.day, $1.key) }
    }

    public static func total(_ events: [RespectEvent]) -> Int {
        events.reduce(0) { $0 + $1.points }
    }

    /// +bonus when every main mission of the day is done. Needs at least one.
    static func dayCompleteEvents(_ state: GameState, today: DayKey, balance: GameBalance) -> [RespectEvent] {
        let sources = Dictionary(uniqueKeysWithValues: MissionSource.all(in: state, balance: balance).map { ($0.id, $0) })
        return state.dayPlans.compactMap { plan in
            guard plan.day <= today else { return nil }
            let planned = plan.missionIDs.compactMap { sources[$0] }
            guard !planned.isEmpty,
                  planned.allSatisfy({ $0.isDone(on: plan.day, in: state, balance: balance) })
            else { return nil }
            return RespectEvent(key: "day:\(plan.day)", kind: .dayComplete, points: balance.respectDayComplete, day: plan.day)
        }
    }

    static func milestoneEvents(_ state: GameState, balance: GameBalance) -> [RespectEvent] {
        var seen = Set<String>()
        var events: [RespectEvent] = []
        for log in state.logs.sorted(by: LogEntry.chronological) {
            guard case .milestone(let goalID, let milestoneID) = log.kind else { continue }
            let key = "milestone:\(goalID.uuidString):\(milestoneID.uuidString)"
            guard seen.insert(key).inserted else { continue }
            events.append(RespectEvent(key: key, kind: .milestone, points: balance.respectMilestone, day: log.day))
        }
        return events
    }

    /// The day a goal was completed, if it was.
    ///
    /// Recurring: the deadline passed with fulfillment at or above the threshold,
    /// and it was not archived before the deadline. Others: the first time the
    /// history reached the target.
    public static func completionDay(of goal: Goal, in state: GameState, today: DayKey, balance: GameBalance = .standard) -> DayKey? {
        switch goal.kind {
        case .recurring:
            guard today > goal.end, goal.archivedOn.map({ $0 > goal.end }) ?? true,
                  let result = GoalProgressCalculator.recurringFulfillment(of: goal, in: state, range: goal.start...goal.end, today: today),
                  result.fulfillment >= balance.recurringCompletionThreshold - balance.epsilon
            else { return nil }
            return goal.end.adding(days: 1)

        case .cumulative(let total, _):
            var sum = 0.0
            for log in state.logs.sorted(by: LogEntry.chronological) {
                sum += GoalProgressCalculator.cumulativeAmount(of: log, for: goal.id)
                if sum >= total - balance.epsilon { return log.day }
            }
            return nil

        case .targetValue(let spec):
            guard spec.isValid else { return nil }
            let days = Set(state.logs.compactMap { log -> DayKey? in
                if case .measurement(let id) = log.kind, id == goal.id { return log.day }
                return nil
            }).sorted()
            return days.first { day in
                guard let current = GoalProgressCalculator.currentValue(of: goal.id, spec: spec, logs: state.logs, asOf: day, balance: balance)
                else { return false }
                return GoalProgressCalculator.targetValueProgress(spec, current: current) >= 1 - balance.epsilon
            }

        case .milestones(let milestones):
            guard !milestones.isEmpty else { return nil }
            var firstDay: [UUID: DayKey] = [:]
            for log in state.logs {
                if case .milestone(let goalID, let milestoneID) = log.kind, goalID == goal.id {
                    firstDay[milestoneID] = min(firstDay[milestoneID] ?? log.day, log.day)
                }
            }
            let days = milestones.compactMap { firstDay[$0.id] }
            return days.count == milestones.count ? days.max() : nil
        }
    }

    static func goalCompletedEvent(_ goal: Goal, state: GameState, today: DayKey, balance: GameBalance) -> RespectEvent? {
        guard let day = completionDay(of: goal, in: state, today: today, balance: balance), day <= today else { return nil }
        return RespectEvent(key: "goal:\(goal.id.uuidString)", kind: .goalCompleted, points: balance.respectGoalCompleted, day: day)
    }
}
