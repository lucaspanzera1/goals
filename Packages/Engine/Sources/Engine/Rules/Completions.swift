import Foundation

/// A log that counted as a completed mission: it yields attribute gain and respect.
public struct CompletionEvent: Hashable, Sendable {
    public var logID: UUID
    public var sourceID: UUID
    public var category: CategoryID
    public var day: DayKey
    public var timestamp: Date
    public var difficulty: Difficulty
}

public enum Completions {
    /// Every completion in the history, in chronological order.
    ///
    /// - Check and count targets: each logged time counts, up to the period target.
    /// - Quantity targets: counts once, when the period target is reached.
    /// - One-off missions: the first log counts.
    /// - Measurements: up to `measurementGainsPerDay` per goal per day, whatever the value.
    /// Partial progress and anything above the target stay in the history without gain.
    public static func events(in state: GameState, balance: GameBalance = .standard) -> [CompletionEvent] {
        let missionLogs = Dictionary(grouping: state.logs.compactMap { log -> (UUID, LogEntry)? in
            if case .mission(let id) = log.kind { return (id, log) }
            return nil
        }, by: \.0).mapValues { $0.map(\.1).sorted(by: LogEntry.chronological) }

        var events: [CompletionEvent] = []
        for source in MissionSource.all(in: state, balance: balance) {
            guard let logs = missionLogs[source.id] else { continue }
            switch source.kind {
            case .recurring:
                events += recurringEvents(source, logs: logs, state: state, balance: balance)
            case .once:
                if let first = logs.first { events.append(event(first, source.id, first.difficulty)) }
            case .checkIn:
                break
            }
        }
        events += measurementEvents(state.logs, balance: balance)
        return events.sorted { ($0.day, $0.timestamp, $0.logID.uuidString) < ($1.day, $1.timestamp, $1.logID.uuidString) }
    }

    private static func recurringEvents(
        _ source: MissionSource, logs: [LogEntry], state: GameState, balance: GameBalance
    ) -> [CompletionEvent] {
        var doneBySlot: [DayKey: Double] = [:]
        var events: [CompletionEvent] = []
        for log in logs {
            guard let slot = source.slot(containing: log.day, in: state) else { continue }
            let isQuantity = slot.rule.target.isQuantity
            let amount = isQuantity ? log.amount : 1
            let before = doneBySlot[slot.window.lowerBound, default: 0]
            doneBySlot[slot.window.lowerBound] = before + amount
            let target = slot.target - balance.epsilon
            let counts = isQuantity ? (before < target && before + amount >= target) : before < target
            if counts { events.append(event(log, source.id, log.difficulty)) }
        }
        return events
    }

    private static func measurementEvents(_ logs: [LogEntry], balance: GameBalance) -> [CompletionEvent] {
        var perGoalDay: [String: Int] = [:]
        var events: [CompletionEvent] = []
        for log in logs.sorted(by: LogEntry.chronological) {
            guard case .measurement(let goalID) = log.kind else { continue }
            let key = "\(goalID.uuidString)|\(log.day.ordinal)"
            let count = perGoalDay[key, default: 0]
            perGoalDay[key] = count + 1
            if count < balance.measurementGainsPerDay { events.append(event(log, goalID, log.difficulty)) }
        }
        return events
    }

    private static func event(_ log: LogEntry, _ sourceID: UUID, _ difficulty: Difficulty) -> CompletionEvent {
        CompletionEvent(logID: log.id, sourceID: sourceID, category: log.category, day: log.day, timestamp: log.timestamp, difficulty: difficulty)
    }
}
