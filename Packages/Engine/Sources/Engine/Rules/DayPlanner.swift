import Foundation

/// Where a mission stands today.
public struct MissionStatus: Hashable, Sendable, Identifiable {
    public var id: UUID
    public var category: CategoryID
    public var title: String
    public var difficulty: Difficulty
    /// Done in the current period (times or quantity).
    public var done: Double
    /// Target of the current period (reduced in proportion in a short week; full in a cut month).
    public var target: Double
    /// The current period is a month cut by the start or end of the goal: it counts only if met.
    public var isOptionalPeriod: Bool = false
    /// Target of a whole period, as set in the goal or mission.
    public var fullTarget: Double
    public var unit: String?
    public var isMet: Bool
    public var isDoneToday: Bool
    /// How tight the period is. Times: times left ÷ days left. Quantity: share
    /// still needed ÷ share of time left. One-off: 1 ÷ days left to due.
    public var risk: Double
    /// Not met yet and: a single-day period; times left ≥ days left; quantity pace
    /// at or above `quantityRiskThreshold`; or a one-off due today or overdue.
    public var isAtRisk: Bool
    public var isPinned: Bool
    public var importance: Int
    /// True for weekly and monthly periods.
    public var isMultiDay: Bool
    /// Rule of the current period; nil for one-off missions.
    public var rule: RecurrenceRule?
    /// A scheduled measurement (e.g. weigh-in): logging it needs a value.
    public var isMeasurement: Bool
}

public struct ProposedPlan: Hashable, Sendable {
    public var main: [UUID]
    public var extras: [UUID]
}

public enum DayPlanner {
    /// Missions available today. Weekly and monthly ones already met leave the
    /// list until the next period (unless logged today, so they can be undone).
    public static func statuses(in state: GameState, today: DayKey, balance: GameBalance = .standard) -> [MissionStatus] {
        MissionSource.all(in: state, balance: balance).compactMap { source in
            guard source.activeRange?.contains(today) == true, !source.isPaused(on: today, in: state) else { return nil }
            let logs = state.logs.filter(source.matches)
            let doneToday = source.isDone(on: today, in: state, balance: balance)
            switch source.kind {
            case .once(let due):
                let completion = logs.map(\.day).min()
                if let completion, completion < today { return nil }
                var risk = 0.0
                if let due { risk = 1 / Double(max(1, due - today + 1)) }
                return status(source, done: completion == nil ? 0 : 1, target: 1, unit: nil,
                              isMet: completion != nil, doneToday: doneToday, risk: completion == nil ? risk : 0,
                              atRisk: completion == nil && risk >= 1, multiDay: false, rule: nil)

            case .recurring, .checkIn:
                guard let slot = source.slot(containing: today, in: state) else { return nil }
                let done = source.done(in: slot.window, rule: slot.rule, logs: logs)
                let isMet = done >= slot.target - balance.epsilon
                let multiDay = slot.full.dayCount > 1
                let loggedToday = logs.contains { $0.day == today }
                if multiDay && isMet && !loggedToday { return nil }
                let remaining = max(0, slot.target - done)
                let daysLeft = Double(slot.window.upperBound - today + 1)
                var unit: String?
                let risk: Double
                let atRisk: Bool
                if case .quantity(_, let u) = slot.rule.target {
                    unit = u
                    risk = (remaining / slot.target) / (daysLeft / Double(slot.window.dayCount))
                    atRisk = !multiDay || risk >= balance.quantityRiskThreshold
                } else {
                    risk = remaining / daysLeft
                    atRisk = !multiDay || risk >= balance.riskThreshold
                }
                var result = status(source, done: done, target: slot.target, unit: unit, isMet: isMet,
                                    doneToday: doneToday, risk: risk, atRisk: !isMet && atRisk && !slot.isOptional,
                                    multiDay: multiDay, rule: slot.rule)
                result.isOptionalPeriod = slot.isOptional
                return result
            }
        }
    }

    /// Picks up to `maxMainMissions`: pinned first, then those at risk (most at risk
    /// first), then those of the category with the lowest attribute. The rest are extras.
    public static func propose(
        _ statuses: [MissionStatus], attributes: [CategoryID: AttributeState], balance: GameBalance = .standard
    ) -> ProposedPlan {
        func atRisk(_ s: MissionStatus) -> Bool { s.isAtRisk && !s.isDoneToday }
        let ordered = statuses.sorted { a, b in
            if a.isDoneToday != b.isDoneToday { return !a.isDoneToday }
            if a.isPinned != b.isPinned { return a.isPinned }
            if atRisk(a) != atRisk(b) { return atRisk(a) }
            if atRisk(a), a.risk != b.risk { return a.risk > b.risk }
            let va = attributes[a.category]?.value ?? 0, vb = attributes[b.category]?.value ?? 0
            if va != vb { return va < vb }
            if a.importance != b.importance { return a.importance > b.importance }
            if a.title != b.title { return a.title < b.title }
            return a.id.uuidString < b.id.uuidString
        }
        let main = ordered.prefix(balance.maxMainMissions).map(\.id)
        return ProposedPlan(main: Array(main), extras: ordered.dropFirst(main.count).map(\.id))
    }

    /// Replaces one main mission by another; if the new one was already main, they swap places.
    public static func swap(_ plan: DayPlan, replacing old: UUID, with new: UUID) -> DayPlan {
        var ids = plan.missionIDs
        guard let oldIndex = ids.firstIndex(of: old) else { return plan }
        if let newIndex = ids.firstIndex(of: new) {
            ids.swapAt(oldIndex, newIndex)
        } else {
            ids[oldIndex] = new
        }
        return DayPlan(day: plan.day, missionIDs: ids)
    }

    private static func status(
        _ s: MissionSource, done: Double, target: Double, unit: String?, isMet: Bool,
        doneToday: Bool, risk: Double, atRisk: Bool, multiDay: Bool, rule: RecurrenceRule?
    ) -> MissionStatus {
        var isMeasurement = false
        if case .checkIn = s.kind { isMeasurement = true }
        return MissionStatus(
            id: s.id, category: s.category, title: s.title, difficulty: s.difficulty, done: done, target: target,
            fullTarget: rule?.target.amount ?? target, unit: unit,
            isMet: isMet, isDoneToday: doneToday, risk: risk, isAtRisk: atRisk, isPinned: s.isPinned,
            importance: s.importance, isMultiDay: multiDay, rule: rule, isMeasurement: isMeasurement
        )
    }
}
