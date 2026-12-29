import Foundation

/// Stable identity of a category. Names can change; this never does.
public struct CategoryID: Hashable, Sendable, Comparable, CustomStringConvertible {
    public let rawValue: UUID

    public init(_ rawValue: UUID = UUID()) {
        self.rawValue = rawValue
    }

    public static func < (lhs: CategoryID, rhs: CategoryID) -> Bool { lhs.rawValue.uuidString < rhs.rawValue.uuidString }
    public var description: String { rawValue.uuidString }
}

public enum CategoryStatus: Hashable, Sendable {
    case active, paused, archived
}

/// A category created by the user: name, icon, order and state. Nothing in
/// the rules depends on the name or the icon.
public struct GoalCategory: Identifiable, Hashable, Sendable {
    public var id: CategoryID
    public var name: String
    /// SF Symbol name. The app shows a default for one it does not know.
    public var icon: String
    /// Position in the user's order, smallest first.
    public var order: Int
    /// While paused, attributes do not decay and goals and missions do not run.
    public var pauses: [DayRange]
    /// First day the category is archived.
    public var archivedOn: DayKey?
    /// Key of the suggestion it came from, so goal defaults survive a rename. Never read by the rules.
    public var template: String?

    public init(id: CategoryID = CategoryID(), name: String, icon: String, order: Int,
                pauses: [DayRange] = [], archivedOn: DayKey? = nil, template: String? = nil) {
        self.id = id
        self.name = name
        self.icon = icon
        self.order = order
        self.pauses = pauses
        self.archivedOn = archivedOn
        self.template = template
    }

    public func isPaused(on day: DayKey) -> Bool { pauses.covers(day) }

    public func status(on day: DayKey) -> CategoryStatus {
        if let archivedOn, archivedOn <= day { return .archived }
        return isPaused(on: day) ? .paused : .active
    }
}

public enum CategoryValidationError: Hashable, Sendable {
    case emptyName
    case nameTooLong
    case duplicateName
    case tooManyActive
}

/// Rules for creating, archiving and deleting categories.
public enum CategoryRules {
    public static func normalizedName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func key(_ name: String) -> String {
        normalizedName(name).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pt_BR"))
    }

    /// Problems with saving `category` among `all` (which may contain an older version of it).
    public static func problems(saving category: GoalCategory, among all: [GoalCategory], today: DayKey,
                                balance: GameBalance = .standard) -> [CategoryValidationError] {
        var errors: [CategoryValidationError] = []
        let name = normalizedName(category.name)
        if name.isEmpty { errors.append(.emptyName) }
        if name.count > balance.categoryNameMaxLength { errors.append(.nameTooLong) }
        let others = all.filter { $0.id != category.id }
        if !name.isEmpty, others.contains(where: { key($0.name) == key(name) }) { errors.append(.duplicateName) }
        if category.status(on: today) != .archived {
            let open = others.filter { $0.status(on: today) != .archived }.count
            if open + 1 > balance.maxActiveCategories { errors.append(.tooManyActive) }
        }
        return errors
    }

    /// Archiving needs no active goal or mission in the category.
    public static func canArchive(_ id: CategoryID, in state: GameState, today: DayKey) -> Bool {
        let goals = state.goals.contains { $0.category == id && $0.closure == nil && $0.effectiveEnd >= today }
        let missions = state.missions.contains { mission in
            guard mission.category == id, mission.activeRange?.contains(today) == true else { return false }
            if case .once = mission.schedule {
                return !state.logs.contains { $0.kind == .mission(mission.id) }
            }
            return true
        }
        return !goals && !missions
    }

    /// Deleting needs no goal, mission or record at all.
    public static func canDelete(_ id: CategoryID, in state: GameState) -> Bool {
        !state.goals.contains { $0.category == id }
            && !state.missions.contains { $0.category == id }
            && !state.logs.contains { $0.category == id }
    }
}
