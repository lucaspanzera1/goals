import Foundation

public enum MissionSchedule: Hashable, Sendable {
    case recurring(Recurrence)
    /// A one-off mission, optionally with a due day.
    case once(due: DayKey?)
}

/// A mission created by hand. Missions of recurring goals are derived, not stored.
public struct Mission: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var category: CategoryID
    public var title: String
    public var difficulty: Difficulty
    public var schedule: MissionSchedule
    public var createdOn: DayKey
    /// Optional link to a goal of another type.
    public var goalID: UUID?
    /// Amount added to a linked cumulative goal per completion.
    public var contribution: Double
    public var archivedOn: DayKey?
    public var isPinned: Bool

    public init(
        id: UUID = UUID(), category: CategoryID, title: String,
        difficulty: Difficulty = GameBalance.standard.defaultMissionDifficulty,
        schedule: MissionSchedule, createdOn: DayKey, goalID: UUID? = nil,
        contribution: Double = 0, archivedOn: DayKey? = nil, isPinned: Bool = false
    ) {
        self.id = id
        self.category = category
        self.title = title
        self.difficulty = difficulty
        self.schedule = schedule
        self.createdOn = createdOn
        self.goalID = goalID
        self.contribution = contribution
        self.archivedOn = archivedOn
        self.isPinned = isPinned
    }

    public var activeRange: ClosedRange<DayKey>? {
        let end = archivedOn?.adding(days: -1) ?? .distantFuture
        return createdOn <= end ? createdOn...end : nil
    }
}
