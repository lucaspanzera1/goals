import Foundation

/// Namespace for the game engine.
public enum Engine {
    public static let name = "Engine"
}

/// Everything derived from the history at a given day.
public struct GameSnapshot: Hashable, Sendable {
    public var attributes: [CategoryID: AttributeState]
    public var respect: Int
    public var level: Int
    public var respectEvents: [RespectEvent]
}

/// Entry point for the app: pure functions of the state and a day.
/// Undo is removing a log and asking again.
public struct GameEngine: Sendable {
    public var balance: GameBalance

    public init(balance: GameBalance = .standard) {
        self.balance = balance
    }

    public func snapshot(of state: GameState, today: DayKey) -> GameSnapshot {
        let visible = state.visible(on: today)
        let completions = Completions.events(in: visible, balance: balance)
        let attributes = AttributeCalculator.attributes(in: visible, completions: completions, today: today, balance: balance)
        let events = RespectLedger.events(in: visible, completions: completions, today: today, balance: balance)
        let respect = RespectLedger.total(events)
        return GameSnapshot(
            attributes: attributes, respect: respect,
            level: Levels.level(forRespect: respect, balance: balance), respectEvents: events
        )
    }

    public func yearSummary(of state: GameState, year: Int, today: DayKey) -> YearSummary {
        YearProgressCalculator.summary(of: state.visible(on: today), year: year, today: today, balance: balance)
    }

    public func progress(of goal: Goal, in state: GameState, today: DayKey, scope: ProgressScope = .whole) -> GoalProgress? {
        GoalProgressCalculator.progress(of: goal, in: state.visible(on: today), today: today, scope: scope, balance: balance)
    }

    public func missionStatuses(in state: GameState, today: DayKey) -> [MissionStatus] {
        DayPlanner.statuses(in: state.visible(on: today), today: today, balance: balance)
    }

    /// A plan for a day that has none yet. The app persists it as a `DayPlan`.
    public func proposePlan(for state: GameState, today: DayKey) -> ProposedPlan {
        let attributes = snapshot(of: state, today: today).attributes
        return DayPlanner.propose(missionStatuses(in: state, today: today), attributes: attributes, balance: balance)
    }
}
