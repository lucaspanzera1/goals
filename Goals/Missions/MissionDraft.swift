import Engine
import Foundation

/// When a hand-made mission happens.
enum MissionWhen: String, CaseIterable, Identifiable {
    case once, daily, weekdays, weekly, monthly
    var id: String { rawValue }
    var title: String {
        switch self {
        case .once: "Uma vez"
        case .daily: "Todo dia"
        case .weekdays: "Dias específicos"
        case .weekly: "Toda semana"
        case .monthly: "Todo mês"
        }
    }
    var frequency: Frequency? {
        switch self {
        case .once: nil
        case .daily: .daily
        case .weekdays: .weekdays
        case .weekly: .weekly
        case .monthly: .monthly
        }
    }
}

/// Everything the mission form edits. Turns into a `Mission` only when valid.
struct MissionDraft: Equatable {
    var category: CategoryID
    var title = ""
    var difficulty: Difficulty = GameBalance.standard.defaultMissionDifficulty
    var when: MissionWhen = .once
    var target: TargetKind = .check
    var count = 1
    var quantityText = ""
    var unit = ""
    var weekdays: Set<Weekday> = [.monday, .tuesday, .wednesday, .thursday, .friday]
    var hasDue = false
    var due: DayKey
    var goalID: UUID?
    var contributionText = "1"
    var isPinned = false

    init(category: CategoryID, today: DayKey, goal: Goal? = nil) {
        self.category = goal?.category ?? category
        due = today
        goalID = goal?.id
    }

    init(mission: Mission, today: DayKey) {
        category = mission.category
        title = mission.title
        difficulty = mission.difficulty
        due = today
        goalID = mission.goalID
        contributionText = Formatting.amount(mission.contribution > 0 ? mission.contribution : 1)
        isPinned = mission.isPinned
        switch mission.schedule {
        case .once(let d):
            when = .once
            if let d { hasDue = true; due = d }
        case .recurring(let recurrence):
            let rule = recurrence.currentRule
            switch rule.period {
            case .daily: when = .daily
            case .weekdays(let days): when = .weekdays; weekdays = days
            case .weekly: when = .weekly
            case .monthly: when = .monthly
            }
            switch rule.target {
            case .check: target = .check
            case .count(let n): target = .count; count = n
            case .quantity(let q, let u): target = .quantity; quantityText = Formatting.amount(q); unit = u
            }
        }
    }

    var rule: RecurrenceRule? {
        let period: PeriodKind
        switch when {
        case .once: return nil
        case .daily: period = .daily
        case .weekdays: period = .weekdays(weekdays)
        case .weekly: period = .weekly
        case .monthly: period = .monthly
        }
        switch target {
        case .check: return RecurrenceRule(period: period, target: .check)
        case .count: return RecurrenceRule(period: period, target: .count(count))
        case .quantity:
            guard let q = Formatting.parseAmount(quantityText) else { return nil }
            return RecurrenceRule(period: period, target: .quantity(q, unit: unit.trimmingCharacters(in: .whitespaces)))
        }
    }

    func problems(linkedGoal: Goal?) -> [String] {
        var list: [String] = []
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { list.append("Dê um nome à missão.") }
        if when == .weekdays && weekdays.isEmpty { list.append("Escolha pelo menos um dia da semana.") }
        if when != .once && target == .quantity {
            if (Formatting.parseAmount(quantityText) ?? 0) <= 0 { list.append("Informe uma quantidade maior que zero.") }
            if unit.trimmingCharacters(in: .whitespaces).isEmpty { list.append("Informe a unidade.") }
        }
        if let linkedGoal, case .cumulative = linkedGoal.kind, (Formatting.parseAmount(contributionText) ?? 0) <= 0 {
            list.append("Informe quanto cada vez soma à meta.")
        }
        return list
    }

    /// Editing keeps the id, the creation day and the recurrence history.
    func makeMission(existing: Mission? = nil, linkedGoal: Goal?, today: DayKey) -> Mission? {
        let schedule: MissionSchedule
        if when == .once {
            schedule = .once(due: hasDue ? due : nil)
        } else {
            guard let rule else { return nil }
            if let existing, case .recurring(var old) = existing.schedule {
                old.change(to: rule, on: today)
                schedule = .recurring(old)
            } else {
                schedule = .recurring(Recurrence(rule, from: existing?.createdOn ?? today))
            }
        }
        var contribution = 0.0
        if let linkedGoal, case .cumulative = linkedGoal.kind { contribution = Formatting.parseAmount(contributionText) ?? 0 }
        return Mission(
            id: existing?.id ?? UUID(), category: category, title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            difficulty: difficulty, schedule: schedule, createdOn: existing?.createdOn ?? today,
            goalID: linkedGoal?.id, contribution: contribution, archivedOn: existing?.archivedOn, isPinned: isPinned
        )
    }
}

/// One-line descriptions of goals and missions for lists.
enum GoalSummary {
    static func text(_ goal: Goal) -> String {
        switch goal.kind {
        case .recurring(let recurrence, _):
            return rule(recurrence.currentRule)
        case .cumulative(let total, let unit):
            return "\(Formatting.quantity(total, unit: unit)) até \(Formatting.fullDate(goal.end))"
        case .targetValue(let spec):
            let from = Formatting.isCurrency(spec.unit) ? Formatting.money(spec.initial) : Formatting.amount(spec.initial)
            return "De \(from) a \(Formatting.quantity(spec.target, unit: spec.unit)) até \(Formatting.fullDate(goal.end))"
        case .milestones(let list):
            return "\(list.count) \(list.count == 1 ? "etapa" : "etapas") até \(Formatting.fullDate(goal.end))"
        }
    }

    static func text(_ mission: Mission) -> String {
        switch mission.schedule {
        case .once(let due): due.map { "Uma vez, até \(Formatting.fullDate($0))" } ?? "Uma vez"
        case .recurring(let recurrence): rule(recurrence.currentRule)
        }
    }

    static func rule(_ rule: RecurrenceRule) -> String {
        let when: String
        switch rule.period {
        case .daily: when = "Todo dia"
        case .weekdays(let days): when = days.sorted().map { Formatting.weekday($0) }.joined(separator: " ")
        case .weekly: when = "Toda semana"
        case .monthly: when = "Todo mês"
        }
        switch rule.target {
        case .check: return when
        case .count(let n): return "\(when) · \(n)x"
        case .quantity(let q, let unit): return "\(when) · \(Formatting.quantity(q, unit: unit))"
        }
    }
}
