#if DEBUG
import Engine
import Foundation

/// Fictitious Home data for the gallery. Never shown outside DEBUG.
enum HomeDemo: String, CaseIterable, Identifiable {
    case low, medium, high, empty

    var id: String { rawValue }

    var title: String {
        switch self {
        case .low: "Atributos baixos"
        case .medium: "Atributos médios"
        case .high: "Atributos altos"
        case .empty: "Sem metas"
        }
    }

    var model: HomeModel {
        let day = DayKey(year: 2026, month: 12, day: 29)
        func item(_ title: String, _ key: String, _ detail: String, _ done: Bool) -> HomeModel.MissionItem {
            HomeModel.MissionItem(id: UUID(), title: title, category: Self.label(key), detail: detail, isDone: done)
        }
        switch self {
        case .low:
            return HomeModel(
                day: day, yearPercent: 8.4, level: 2, levelTitle: Levels.title(forLevel: 2), levelProgress: 0.4,
                attributes: Self.attributes([("college", 0.6), ("work", 1.8), ("gym", 0.2), ("reading", 2.7), ("food", 1.2), ("weight", 1.5)]),
                missions: [
                    item("Ler 15 páginas", "reading", "15/15 páginas", true),
                    item("Treinar", "gym", "0/4 na semana", false),
                    item("Registrar peso", "weight", "", false),
                ])
        case .medium:
            return HomeModel(
                day: day, yearPercent: 46.2, level: 6, levelTitle: Levels.title(forLevel: 6), levelProgress: 0.7,
                attributes: Self.attributes([("college", 5.3), ("work", 6.1), ("gym", 3.6), ("reading", 5.8), ("food", 4.7), ("weight", 4.2)]),
                missions: [
                    item("Ler 15 páginas", "reading", "10/15 páginas", false),
                    item("Treinar", "gym", "3/4 na semana", true),
                    item("Revisar matéria da semana", "college", "", false),
                ],
                extras: [
                    item("Beber 2 litros de água", "food", "1,5/2 litros", false),
                    item("Registrar peso", "weight", "", false),
                    item("Atualizar planilha de horas", "work", "", false),
                    item("Estudar inglês", "college", "Feita", true),
                ])
        case .high:
            return HomeModel(
                day: day, yearPercent: 91.7, level: 11, levelTitle: Levels.title(forLevel: 11), levelProgress: 0.2,
                attributes: Self.attributes([("college", 8.7), ("work", 8.2), ("gym", 9.6), ("reading", 9.1), ("food", 7.9), ("weight", 9.5)]),
                missions: [
                    item("Ler 15 páginas", "reading", "15/15 páginas", true),
                    item("Treinar", "gym", "4/4 na semana", true),
                    item("Levar marmita", "food", "Feita", true),
                ])
        case .empty:
            return HomeModel(day: day, yearPercent: nil, level: 1, levelTitle: Levels.title(forLevel: 1), levelProgress: 0.0,
                             attributes: [], missions: [], isEmpty: true, suggestions: CategoryTemplate.all)
        }
    }

    static func label(_ key: String) -> CategoryLabel {
        let template = CategoryTemplate.of(key)
        return CategoryLabel(name: template?.name ?? key, icon: template?.icon ?? IconCatalog.fallback)
    }

    static func attributes(_ values: [(String, Double)]) -> [HomeModel.AttributeItem] {
        values.map { key, value in
            HomeModel.AttributeItem(id: CategoryID(), category: label(key), level: AttributeLevel(exact: value))
        }
    }
}
#endif
