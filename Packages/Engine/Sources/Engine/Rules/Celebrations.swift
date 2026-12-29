import Foundation

/// Something worth a full-screen celebration. A plain mission is not one:
/// it gets the small moment on its own row.
public enum CelebrationMoment: Hashable, Sendable {
    case levelUp(level: Int)
    case goalCompleted(goalID: UUID)
    case milestone(goalID: UUID, milestoneID: UUID)
    case dayComplete(DayKey)

    /// Higher first: level, goal, milestone, complete day.
    public var priority: Int {
        switch self {
        case .levelUp: 4
        case .goalCompleted: 3
        case .milestone: 2
        case .dayComplete: 1
        }
    }
}

/// One celebration: the most important moment, and the others that happened with it.
public struct Celebration: Hashable, Sendable {
    public var main: CelebrationMoment
    public var others: [CelebrationMoment]

    public init(main: CelebrationMoment, others: [CelebrationMoment]) {
        self.main = main
        self.others = others
    }
}

extension Celebration {
    /// Two celebrations waiting at once become one, still with the most important first.
    public func merged(with other: Celebration) -> Celebration {
        let all = [main] + others + [other.main] + other.others
        var seen = Set<CelebrationMoment>()
        // Only the highest level reached is told.
        let top = all.compactMap { if case .levelUp(let level) = $0 { level } else { nil } }.max()
        let unique = all.filter { moment in
            if case .levelUp(let level) = moment, level != top { return false }
            return seen.insert(moment).inserted
        }
        let sorted = unique.enumerated().sorted { ($0.element.priority, -$0.offset) > ($1.element.priority, -$1.offset) }.map(\.element)
        return Celebration(main: sorted[0], others: Array(sorted.dropFirst()))
    }
}

/// What was already celebrated. Undoing never removes anything from here,
/// so redoing an action does not celebrate it again.
public struct CelebrationMemory: Hashable, Sendable, Codable {
    public var keys: Set<String>
    public var highestLevel: Int

    public init(keys: Set<String> = [], highestLevel: Int = 1) {
        self.keys = keys
        self.highestLevel = highestLevel
    }

    /// This memory plus everything in `snapshot` (after importing a backup).
    public func including(_ snapshot: GameSnapshot) -> CelebrationMemory {
        CelebrationMemory(keys: keys.union(snapshot.respectEvents.map(\.key)), highestLevel: max(highestLevel, snapshot.level))
    }

    /// Everything in `snapshot` counts as celebrated (first launch, imported backup).
    public static func baseline(_ snapshot: GameSnapshot) -> CelebrationMemory {
        CelebrationMemory(keys: Set(snapshot.respectEvents.map(\.key)), highestLevel: snapshot.level)
    }
}

public enum CelebrationPlanner {
    /// The celebration for what `after` has that was never celebrated, and the memory updated.
    /// Missions alone return nil. Several moments together give a single celebration.
    public static func next(after snapshot: GameSnapshot, memory: CelebrationMemory) -> (Celebration?, CelebrationMemory) {
        var memory = memory
        var moments: [CelebrationMoment] = []
        for event in snapshot.respectEvents where !memory.keys.contains(event.key) {
            memory.keys.insert(event.key)
            if let moment = moment(for: event) { moments.append(moment) }
        }
        if snapshot.level > memory.highestLevel {
            moments.append(.levelUp(level: snapshot.level))
            memory.highestLevel = snapshot.level
        }
        let sorted = moments.enumerated().sorted { ($0.element.priority, -$0.offset) > ($1.element.priority, -$1.offset) }.map(\.element)
        guard let main = sorted.first else { return (nil, memory) }
        return (Celebration(main: main, others: Array(sorted.dropFirst())), memory)
    }

    static func moment(for event: RespectEvent) -> CelebrationMoment? {
        let parts = event.key.split(separator: ":").map(String.init)
        switch event.kind {
        case .mission: return nil
        case .dayComplete: return .dayComplete(event.day)
        case .goalCompleted:
            return parts.count == 2 ? UUID(uuidString: parts[1]).map { .goalCompleted(goalID: $0) } : nil
        case .milestone:
            guard parts.count == 3, let goal = UUID(uuidString: parts[1]), let milestone = UUID(uuidString: parts[2]) else { return nil }
            return .milestone(goalID: goal, milestoneID: milestone)
        }
    }
}
