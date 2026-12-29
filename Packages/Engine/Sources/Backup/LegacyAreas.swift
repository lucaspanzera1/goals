import Engine
import Foundation

/// The six fixed areas of format 1 and schema V1, used only to migrate old data:
/// each becomes a category with a stable id, its old name and icon.
public enum LegacyAreas {
    public struct Area: Sendable {
        public let key: String
        public let name: String
        public let icon: String
        public let id: CategoryID
    }

    public static let all: [Area] = [
        ("college", "Faculdade", "graduationcap"), ("work", "Trabalho", "briefcase"), ("gym", "Academia", "dumbbell"),
        ("reading", "Leitura", "book"), ("food", "Comida", "fork.knife"), ("weight", "Peso", "scalemass"),
    ].enumerated().map { index, area in
        Area(key: area.0, name: area.1, icon: area.2,
             id: CategoryID(UUID(uuidString: String(format: "A0000000-0000-4000-8000-%012d", index + 1))!))
    }

    public static func id(forKey key: String) -> CategoryID? {
        all.first { $0.key == key }?.id
    }

    /// The six categories, in the old order, with the old area pauses.
    public static func categories(pauses: [String: [DayRange]]) -> [GoalCategory] {
        all.enumerated().map { index, area in
            GoalCategory(id: area.id, name: area.name, icon: area.icon, order: index, pauses: pauses[area.key] ?? [], template: area.key)
        }
    }

    /// The old app named the weigh-in after the area: keep that name on migrated weight goals.
    public static let weighInTitle = "Registrar peso"
}
