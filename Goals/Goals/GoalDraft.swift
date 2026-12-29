import Engine
import Foundation

/// How often, as chosen first when creating a goal.
enum Frequency: String, CaseIterable, Identifiable {
    case daily, weekdays, weekly, monthly, deadline

    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily: "Todo dia"
        case .weekdays: "Dias específicos"
        case .weekly: "Toda semana"
        case .monthly: "Todo mês"
        case .deadline: "Com prazo"
        }
    }

    var example: String {
        switch self {
        case .daily: "Ex.: ler 15 páginas por dia"
        case .weekdays: "Ex.: academia às segundas, quartas e sextas"
        case .weekly: "Ex.: treinar 4 vezes por semana"
        case .monthly: "Ex.: terminar 1 livro por mês"
        case .deadline: "Ex.: 12 livros no ano, chegar a um peso, etapas"
        }
    }

    /// "por dia", used in the target label.
    var periodName: String {
        switch self {
        case .daily, .weekdays: "por dia"
        case .weekly: "por semana"
        case .monthly: "por mês"
        case .deadline: ""
        }
    }

    var period: PeriodKind? {
        switch self {
        case .daily: .daily
        case .weekdays: .weekdays([])
        case .weekly: .weekly
        case .monthly: .monthly
        case .deadline: nil
        }
    }

    init(period: PeriodKind) {
        switch period {
        case .daily: self = .daily
        case .weekdays: self = .weekdays
        case .weekly: self = .weekly
        case .monthly: self = .monthly
        }
    }
}

enum TargetKind: String, CaseIterable, Identifiable {
    case check, count, quantity
    var id: String { rawValue }
    var title: String {
        switch self {
        case .check: "Fiz / não fiz"
        case .count: "Vezes"
        case .quantity: "Quantidade"
        }
    }
}

enum DeadlineKind: String, CaseIterable, Identifiable {
    case cumulative, targetValue, milestones
    var id: String { rawValue }
    var title: String {
        switch self {
        case .cumulative: "Somar"
        case .targetValue: "Valor"
        case .milestones: "Etapas"
        }
    }
    var explanation: String {
        switch self {
        case .cumulative: "Somar até um total, como 12 livros."
        case .targetValue: "Ir de um valor a outro, como o peso."
        case .milestones: "Etapas, cada uma com seu peso."
        }
    }
}

/// Ready-made values by area, used to prefill the form. Never saved by themselves.
struct AreaSuggestion {
    let frequency: Frequency
    let title: String
    let target: TargetKind
    let count: Int
    let quantity: Double?
    let unit: String
    let deadlineKind: DeadlineKind

    static func of(_ area: Area) -> AreaSuggestion {
        switch area {
        case .college: AreaSuggestion(frequency: .weekdays, title: "Estudar", target: .quantity, count: 1, quantity: 60, unit: "minutos", deadlineKind: .milestones)
        case .work: AreaSuggestion(frequency: .weekly, title: "Revisar a semana", target: .check, count: 1, quantity: nil, unit: "", deadlineKind: .milestones)
        case .gym: AreaSuggestion(frequency: .weekly, title: "Treinar", target: .count, count: 4, quantity: nil, unit: "", deadlineKind: .cumulative)
        case .reading: AreaSuggestion(frequency: .daily, title: "Ler", target: .quantity, count: 1, quantity: 15, unit: "páginas", deadlineKind: .cumulative)
        case .food: AreaSuggestion(frequency: .daily, title: "Levar marmita", target: .check, count: 1, quantity: nil, unit: "", deadlineKind: .cumulative)
        case .weight: AreaSuggestion(frequency: .deadline, title: "Chegar ao peso", target: .check, count: 1, quantity: nil, unit: "kg", deadlineKind: .targetValue)
        }
    }
}

/// Everything the goal form edits, as plain values. Turns into a `Goal` only when valid.
struct GoalDraft: Equatable {
    var area: Area
    var frequency: Frequency
    var title = ""
    // Recurring
    var target: TargetKind = .check
    var count = 1
    var quantityText = ""
    var unit = ""
    var weekdays: Set<Weekday> = [.monday, .tuesday, .wednesday, .thursday, .friday]
    var difficulty: Difficulty = GameBalance.standard.defaultMissionDifficulty
    // Deadline
    var deadlineKind: DeadlineKind = .cumulative
    var totalText = ""
    var initialText = ""
    var targetValueText = ""
    var checkInWeekly = true
    var milestones: [String] = [""]
    // Common
    var importance = GameBalance.standard.defaultImportance
    var start: DayKey
    var end: DayKey
    var isPinned = false

    /// A new draft for an area and frequency, prefilled with the area's suggestion.
    init(area: Area, frequency: Frequency, today: DayKey) {
        self.area = area
        self.frequency = frequency
        let range = GoalDefaults.dateRange(today: today)
        start = range.lowerBound
        end = range.upperBound
        let suggestion = AreaSuggestion.of(area)
        if frequency == suggestion.frequency {
            title = suggestion.title
        }
        if frequency == .deadline {
            deadlineKind = suggestion.deadlineKind
            unit = suggestion.unit
            if area == .reading { unit = "livros" }
        } else if frequency == suggestion.frequency {
            target = suggestion.target
            count = suggestion.count
            quantityText = suggestion.quantity.map(Formatting.amount) ?? ""
            unit = suggestion.unit
        }
    }

    /// A draft that edits an existing goal.
    init(goal: Goal) {
        area = goal.area
        title = goal.title
        importance = goal.importance
        start = goal.start
        end = goal.end
        isPinned = goal.isPinned
        switch goal.kind {
        case .recurring(let recurrence, let difficulty):
            let rule = recurrence.currentRule
            frequency = Frequency(period: rule.period)
            if case .weekdays(let days) = rule.period { weekdays = days }
            self.difficulty = difficulty
            switch rule.target {
            case .check: target = .check
            case .count(let n): target = .count; count = n
            case .quantity(let q, let u): target = .quantity; quantityText = Formatting.amount(q); unit = u
            }
        case .cumulative(let total, let unit):
            frequency = .deadline
            deadlineKind = .cumulative
            totalText = Formatting.amount(total)
            self.unit = unit
        case .targetValue(let spec):
            frequency = .deadline
            deadlineKind = .targetValue
            initialText = Formatting.amount(spec.initial)
            targetValueText = Formatting.amount(spec.target)
            unit = spec.unit
            checkInWeekly = spec.checkIn != nil
        case .milestones(let list):
            frequency = .deadline
            deadlineKind = .milestones
            milestones = list.map(\.title)
        }
    }

    var isRecurring: Bool { frequency != .deadline }

    /// The rule the form describes, if complete.
    var rule: RecurrenceRule? {
        guard let period = frequency.period else { return nil }
        let p: PeriodKind = frequency == .weekdays ? .weekdays(weekdays) : period
        switch target {
        case .check: return RecurrenceRule(period: p, target: .check)
        case .count: return RecurrenceRule(period: p, target: .count(count))
        case .quantity:
            guard let q = Formatting.parseAmount(quantityText) else { return nil }
            return RecurrenceRule(period: p, target: .quantity(q, unit: unit.trimmingCharacters(in: .whitespaces)))
        }
    }

    /// Problems to show under the form, in plain Portuguese. Empty when the goal can be saved.
    func problems(existing: Goal? = nil, today: DayKey) -> [String] {
        var list: [String] = []
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { list.append("Dê um nome à meta.") }
        if end < start { list.append("O prazo vem antes do início.") }
        if isRecurring {
            if frequency == .weekdays && weekdays.isEmpty { list.append("Escolha pelo menos um dia da semana.") }
            if target == .count && count < 1 { list.append("O número de vezes precisa ser pelo menos 1.") }
            if target == .quantity {
                if (Formatting.parseAmount(quantityText) ?? 0) <= 0 { list.append("Informe uma quantidade maior que zero.") }
                if unit.trimmingCharacters(in: .whitespaces).isEmpty { list.append("Informe a unidade (páginas, minutos…).") }
            }
        } else {
            switch deadlineKind {
            case .cumulative:
                if (Formatting.parseAmount(totalText) ?? 0) <= 0 { list.append("Informe um total maior que zero.") }
            case .targetValue:
                let initial = Formatting.parseAmount(initialText), target = Formatting.parseAmount(targetValueText)
                if initial == nil || target == nil { list.append("Informe o valor atual e o alvo.") }
                else if initial == target { list.append("O alvo precisa ser diferente do valor atual.") }
            case .milestones:
                if cleanMilestones.isEmpty { list.append("Escreva pelo menos uma etapa.") }
            }
        }
        if list.isEmpty, let goal = makeGoal(existing: existing, today: today), !goal.isValid {
            list.append("Revise os campos da meta.")
        }
        return list
    }

    private var cleanMilestones: [String] {
        milestones.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    /// The goal described by the form. Editing keeps the id, the history of the
    /// recurrence (a new rule starts in the next period), pauses, closure and the
    /// ids of milestones that keep their name.
    func makeGoal(existing: Goal? = nil, today: DayKey) -> Goal? {
        let kind: GoalKind
        if isRecurring {
            guard let rule else { return nil }
            var recurrence = Recurrence(rule, from: start)
            // Once the goal has started, a new rule takes effect in the next period;
            // before that, the recurrence simply starts over from the chosen start.
            if let existing, case .recurring(var old, _) = existing.kind, today >= existing.start, start == existing.start {
                old.change(to: rule, on: today)
                recurrence = old
            }
            kind = .recurring(recurrence, difficulty: difficulty)
        } else {
            switch deadlineKind {
            case .cumulative:
                guard let total = Formatting.parseAmount(totalText) else { return nil }
                kind = .cumulative(total: total, unit: unit.trimmingCharacters(in: .whitespaces))
            case .targetValue:
                guard let initial = Formatting.parseAmount(initialText), let target = Formatting.parseAmount(targetValueText) else { return nil }
                var checkIn: Recurrence?
                if checkInWeekly {
                    if let existing, case .targetValue(let old) = existing.kind, let oldCheckIn = old.checkIn {
                        checkIn = oldCheckIn
                    } else {
                        checkIn = Recurrence(GoalDefaults.weighInRule(), from: start)
                    }
                }
                kind = .targetValue(TargetValueSpec(initial: initial, target: target, unit: unit.trimmingCharacters(in: .whitespaces),
                                                    checkIn: checkIn, smoothsRecentValues: area == .weight))
            case .milestones:
                var oldByTitle: [String: Milestone] = [:]
                if let existing, case .milestones(let old) = existing.kind {
                    for m in old where oldByTitle[m.title] == nil { oldByTitle[m.title] = m }
                }
                kind = .milestones(cleanMilestones.map { title in oldByTitle[title] ?? Milestone(title: title) })
            }
        }
        return Goal(
            id: existing?.id ?? UUID(), area: area, title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            start: start, end: end, importance: importance, kind: kind,
            pauses: existing?.pauses ?? [], closure: existing?.closure, isPinned: isPinned
        )
    }
}
