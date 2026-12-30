import Engine
import Foundation

/// Builds what the Home shows from the engine. Pure: same input, same output.
enum HomeBuilder {
    static func model(state: GameState, today: DayKey, plan: DayPlan?, engine: GameEngine) -> HomeModel {
        let balance = engine.balance
        let snapshot = engine.snapshot(of: state, today: today)
        let statuses = engine.missionStatuses(in: state, today: today)
        let byID = Dictionary(uniqueKeysWithValues: statuses.map { ($0.id, $0) })
        let mainIDs = (plan?.missionIDs ?? []).filter { byID[$0] != nil }
        let proposal = engine.proposePlan(for: state, today: today)
        let extraIDs = (proposal.main + proposal.extras).filter { !mainIDs.contains($0) }

        var yearPercent: Double?
        var yearMessage: String?
        var warmUp: (year: Int, daysLeft: Int)?
        switch engine.yearSummary(of: state, year: today.year, today: today) {
        case .progress(let progress): yearPercent = progress.percent
        case .warmUp(let year, let daysLeft): warmUp = (year, daysLeft)
        case .noGoals:
            if !state.goals.isEmpty {
                yearMessage = "Nenhuma meta conta em \(today.year). As novas entram no 100% do ano em que vencem ou, se forem recorrentes, a partir do início."
            }
        }

        func item(_ id: UUID) -> HomeModel.MissionItem? {
            byID[id].map {
                HomeModel.MissionItem(id: $0.id, title: MissionDetail.title($0, in: state), category: label(of: $0.category, in: state),
                                      detail: MissionDetail.text($0, balance: balance), isDone: QuickLog.showsDone($0),
                                      acceptsAmount: $0.rule?.target.isQuantity == true || $0.isMeasurement,
                                      unit: $0.isMeasurement ? measurementUnit(of: $0.id, in: state) : $0.unit,
                                      periodNote: MissionDetail.shortPeriodNote($0))
            }
        }

        return HomeModel(
            day: today, yearPercent: yearPercent, level: snapshot.level, levelTitle: Levels.title(forLevel: snapshot.level),
            levelProgress: Levels.progressToNextLevel(respect: snapshot.respect, balance: balance),
            attributes: state.categories
                .filter { $0.status(on: today) != .archived }
                .sorted { ($0.order, $0.name) < ($1.order, $1.name) }
                .map { category in
                    let value = snapshot.attributes[category.id] ?? .zero
                    let step = balance.attributeMax / Double(balance.attributeDisplayMax)
                    return HomeModel.AttributeItem(id: category.id, category: CategoryLabel(name: category.name, icon: category.icon),
                                                   level: AttributeLevel(exact: value.value / step, display: value.display(balance: balance)))
                },
            missions: mainIDs.compactMap(item),
            extras: extraIDs.compactMap(item),
            yearMessage: yearMessage,
            warmUp: warmUp,
            isEmpty: state.goals.isEmpty && state.missions.isEmpty,
            suggestions: state.goals.isEmpty && state.missions.isEmpty ? CategoryTemplate.available(among: state.categories) : []
        )
    }

    /// Name and icon of a category; a missing one shows a neutral label instead of failing.
    static func label(of id: CategoryID, in state: GameState) -> CategoryLabel {
        guard let category = state.category(id) else { return CategoryLabel(name: "Sem categoria", icon: IconCatalog.fallback) }
        return CategoryLabel(name: category.name, icon: category.icon)
    }

    private static func measurementUnit(of goalID: UUID, in state: GameState) -> String? {
        guard let goal = state.goals.first(where: { $0.id == goalID }), case .targetValue(let spec) = goal.kind else { return nil }
        return spec.unit
    }
}

/// The text on the right of a mission row.
enum MissionDetail {
    /// "Fiz / não fiz" and one-offs: nothing until done, then `Feita`.
    /// Times: `3/4 na semana`. Quantities: `10/15 páginas` or `R$ 100,00 de R$ 300,00`.
    static func text(_ status: MissionStatus, balance: GameBalance = .standard) -> String {
        let done = QuickLog.showsDone(status)
        guard let rule = status.rule else { return done ? MissionRow.doneDetail : "" }
        switch rule.target {
        case .check:
            return done ? MissionRow.doneDetail : ""
        case .count:
            return "\(Int(status.done.rounded()))/\(Int(status.target.rounded())) \(suffix(rule.period))"
        case .quantity(_, let unit):
            return Formatting.progress(status.done, of: status.target, unit: unit)
        }
    }

    /// A check-in is named for the action (an option of the value goal, such as
    /// "Registrar peso"), so "Feita" never reads as the goal being met. The goal keeps its own name.
    static func title(_ status: MissionStatus, in state: GameState) -> String {
        guard status.isMeasurement else { return status.title }
        guard let goal = state.goals.first(where: { $0.id == status.id }), case .targetValue(let spec) = goal.kind,
              let title = spec.checkInTitle, !title.isEmpty else { return ValueOptions.neutralCheckInTitle }
        return title
    }

    /// Why this period is different. A short week has a lower target
    /// (`Semana curta: 3 em vez de 4`); a month cut by the start or end of the goal
    /// keeps the full target and counts only if met. Nil when the period is whole.
    static func shortPeriodNote(_ status: MissionStatus) -> String? {
        if status.isOptionalPeriod { return monthNote }
        guard let rule = status.rule, case .weekly = rule.period, status.target < status.fullTarget - 1e-9 else { return nil }
        if Formatting.isCurrency(status.unit) {
            return "Semana curta: \(Formatting.money(status.target)) em vez de \(Formatting.money(status.fullTarget))"
        }
        let unit = status.unit.map { " \($0)" } ?? ""
        return "Semana curta: \(Formatting.amount(status.target)) em vez de \(Formatting.amount(status.fullTarget))\(unit)"
    }

    static let monthNote = "Mês incompleto: conta no 100% só se você bater o alvo. Se não bater, não conta contra."

    static func suffix(_ period: PeriodKind) -> String {
        switch period {
        case .daily, .weekdays: "hoje"
        case .weekly: "na semana"
        case .monthly: "no mês"
        }
    }
}
