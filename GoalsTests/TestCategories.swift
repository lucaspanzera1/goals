import Backup
import Engine
import Foundation
@testable import Goals

/// Test categories with the ids the migration gives the old areas, and drafts
/// prefilled the way the app prefills them for each suggestion.
extension CategoryID {
    static let college = LegacyAreas.id(forKey: "college")!
    static let work = LegacyAreas.id(forKey: "work")!
    static let gym = LegacyAreas.id(forKey: "gym")!
    static let reading = LegacyAreas.id(forKey: "reading")!
    static let food = LegacyAreas.id(forKey: "food")!
    static let weight = LegacyAreas.id(forKey: "weight")!
}

extension GoalDraft {
    /// A draft for the category of a suggestion (`reading`, `weight`…), with its defaults.
    init(template key: String, frequency: Frequency, today: DayKey) {
        let id = LegacyAreas.id(forKey: key) ?? CategoryID()
        self.init(category: id, suggestion: CategoryTemplate.of(key)?.goal ?? .neutral, frequency: frequency, today: today)
    }
}

extension GameStore {
    /// An in-memory store that already has the six test categories, as after the first suggestions.
    static func withTestCategories() throws -> GameStore {
        let store = GameStore(container: try Persistence.makeContainer(inMemory: true))
        try store.save(categories: LegacyAreas.categories(pauses: [:]))
        return store
    }
}
