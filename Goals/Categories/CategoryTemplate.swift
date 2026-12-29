import Engine

/// A ready-made category the user can add with one tap, and the goal values
/// it suggests. A category made up by the user has no template: neutral defaults.
struct CategoryTemplate: Identifiable, Equatable {
    let key: String
    let name: String
    let icon: String
    let goal: GoalSuggestion
    var id: String { key }

    static let all: [CategoryTemplate] = [
        CategoryTemplate(key: "college", name: "Faculdade", icon: "graduationcap",
                         goal: GoalSuggestion(frequency: .weekdays, title: "Estudar", target: .quantity, quantity: 60, unit: "minutos", deadlineKind: .milestones)),
        CategoryTemplate(key: "work", name: "Trabalho", icon: "briefcase",
                         goal: GoalSuggestion(frequency: .weekly, title: "Revisar a semana", deadlineKind: .milestones)),
        CategoryTemplate(key: "gym", name: "Academia", icon: "dumbbell",
                         goal: GoalSuggestion(frequency: .weekly, title: "Treinar", target: .count, count: 4, deadlineKind: .cumulative)),
        CategoryTemplate(key: "reading", name: "Leitura", icon: "book",
                         goal: GoalSuggestion(frequency: .daily, title: "Ler", target: .quantity, quantity: 15, unit: "páginas",
                                              deadlineKind: .cumulative, deadlineUnit: "livros")),
        CategoryTemplate(key: "food", name: "Comida", icon: "fork.knife",
                         goal: GoalSuggestion(frequency: .daily, title: "Levar marmita", deadlineKind: .cumulative)),
        CategoryTemplate(key: "weight", name: "Peso", icon: "scalemass",
                         goal: GoalSuggestion(frequency: .deadline, title: "Chegar ao peso", deadlineKind: .targetValue, deadlineUnit: "kg",
                                              value: ValueOptions(smoothsRecentValues: true, checkInWeekly: true, checkInTitle: "Registrar peso"))),
        CategoryTemplate(key: "investment", name: "Investimento", icon: "chart.line.uptrend.xyaxis",
                         goal: GoalSuggestion(frequency: .monthly, title: "Aportar", target: .quantity, quantity: 300, unit: Formatting.currencyUnit,
                                              deadlineKind: .cumulative, deadlineUnit: Formatting.currencyUnit)),
        CategoryTemplate(key: "sleep", name: "Sono", icon: "bed.double",
                         goal: GoalSuggestion(frequency: .daily, title: "Dormir 7 horas", deadlineKind: .cumulative)),
        CategoryTemplate(key: "projects", name: "Projetos", icon: "hammer",
                         goal: GoalSuggestion(frequency: .weekly, title: "Avançar no projeto", target: .count, count: 3, deadlineKind: .milestones)),
    ]

    static func of(_ key: String?) -> CategoryTemplate? {
        all.first { $0.key == key }
    }

    /// Suggestions not added yet: neither the same template nor the same name.
    static func available(among categories: [GoalCategory]) -> [CategoryTemplate] {
        let keys = Set(categories.compactMap(\.template))
        let names = Set(categories.map { IconCatalog.fold($0.name) })
        return all.filter { !keys.contains($0.key) && !names.contains(IconCatalog.fold($0.name)) }
    }
}

/// Options of a value goal (go from one value to another).
struct ValueOptions: Equatable {
    /// "Usar a média dos últimos 7 dias".
    var smoothsRecentValues = false
    /// A weekly mission to register the value.
    var checkInWeekly = true
    var checkInTitle = ValueOptions.neutralCheckInTitle

    static let neutralCheckInTitle = "Registrar valor"
}

/// Values that prefill the goal form. Never saved by themselves.
struct GoalSuggestion: Equatable {
    var frequency: Frequency
    var title: String = ""
    var target: TargetKind = .check
    var count = 1
    var quantity: Double?
    var unit = ""
    var deadlineKind: DeadlineKind = .cumulative
    var deadlineUnit = ""
    var value = ValueOptions()

    /// A category made up by the user: every week, done / not done.
    static let neutral = GoalSuggestion(frequency: .weekly)
}
