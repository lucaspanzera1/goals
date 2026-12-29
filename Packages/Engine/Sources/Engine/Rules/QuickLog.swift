import Foundation

/// What one tap on a mission of the day does.
public enum QuickAction: Hashable, Sendable {
    /// Add this entry.
    case log(LogEntry)
    /// Remove this entry (undo the latest one of today).
    case undo(logID: UUID)
    /// The mission needs a value first (measurements such as weight).
    case askValue
}

/// One tap completes, another undoes. Quantities: one tap logs what is missing
/// for the period. Undo removes only the latest entry of today, so a partial
/// amount logged earlier stays.
public enum QuickLog {
    /// Whether the Home shows the mission as done (inverted). Quantities: the
    /// period target is met. Everything else: done today.
    public static func showsDone(_ status: MissionStatus) -> Bool {
        if status.rule?.target.isQuantity == true { return status.isMet }
        return status.isDoneToday
    }

    public static func tap(
        missionID: UUID, in state: GameState, today: DayKey, now: Date, balance: GameBalance = .standard
    ) -> QuickAction? {
        let visible = state.visible(on: today)
        guard let source = MissionSource.all(in: visible, balance: balance).first(where: { $0.id == missionID }),
              let status = DayPlanner.statuses(in: visible, today: today, balance: balance).first(where: { $0.id == missionID })
        else { return nil }

        if showsDone(status) {
            let latest = visible.logs.filter { source.matches($0) && $0.day == today }.max(by: LogEntry.chronological)
            return latest.map { .undo(logID: $0.id) }
        }
        if status.isMeasurement { return .askValue }
        let amount = status.rule?.target.isQuantity == true ? max(0, status.target - status.done) : 1
        guard amount > balance.epsilon else { return nil }
        return entry(missionID: missionID, amount: amount, in: state, today: today, now: now, balance: balance).map(QuickAction.log)
    }

    /// An entry with an explicit amount: a quantity typed by hand, or a measured value.
    public static func entry(
        missionID: UUID, amount: Double, in state: GameState, today: DayKey, now: Date, balance: GameBalance = .standard
    ) -> LogEntry? {
        guard amount > 0,
              let source = MissionSource.all(in: state, balance: balance).first(where: { $0.id == missionID })
        else { return nil }
        if case .checkIn = source.kind {
            return LogEntry(timestamp: now, day: today, category: source.category, kind: .measurement(goalID: source.id),
                            amount: amount, difficulty: balance.measurementDifficulty)
        }
        // A hand-made mission linked to a cumulative goal adds its contribution on each entry.
        let mission = state.missions.first { $0.id == missionID }
        let linkedGoal = mission?.goalID.flatMap { id in state.goals.first { $0.id == id } }
        var linkedGoalID: UUID?
        var contribution = 0.0
        if let mission, let linkedGoal, case .cumulative = linkedGoal.kind, mission.contribution > 0 {
            linkedGoalID = linkedGoal.id
            contribution = mission.contribution
        }
        return LogEntry(timestamp: now, day: today, category: source.category, kind: .mission(source.id), amount: amount,
                        difficulty: source.difficulty, linkedGoalID: linkedGoalID, contribution: contribution)
    }

    public static func measurement(goal: Goal, value: Double, today: DayKey, now: Date, balance: GameBalance = .standard) -> LogEntry {
        LogEntry(timestamp: now, day: today, category: goal.category, kind: .measurement(goalID: goal.id),
                 amount: value, difficulty: balance.measurementDifficulty)
    }

    public static func increment(goal: Goal, amount: Double, today: DayKey, now: Date) -> LogEntry {
        LogEntry(timestamp: now, day: today, category: goal.category, kind: .increment(goalID: goal.id), amount: amount)
    }

    public static func milestone(goal: Goal, milestoneID: UUID, today: DayKey, now: Date) -> LogEntry {
        LogEntry(timestamp: now, day: today, category: goal.category, kind: .milestone(goalID: goal.id, milestoneID: milestoneID))
    }
}
