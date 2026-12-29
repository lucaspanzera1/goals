import Engine
import Foundation

// MARK: - Engine → records

extension BackupDocument {
    /// A deterministic snapshot of `state`: collections are sorted, so the same
    /// state always produces the same bytes.
    public init(state: GameState, exportedAt: Date) {
        self.init(
            exportedAt: Timestamps.milliseconds(exportedAt),
            goals: state.goals.map(GoalRecord.init).sorted { $0.id.uuidString < $1.id.uuidString },
            missions: state.missions.map(MissionRecord.init).sorted { $0.id.uuidString < $1.id.uuidString },
            logs: state.logs.map(LogRecord.init).sorted { ($0.day, $0.timestamp, $0.id.uuidString) < ($1.day, $1.timestamp, $1.id.uuidString) },
            dayPlans: state.dayPlans.map { DayPlanRecord(day: $0.day.description, missionIDs: $0.missionIDs) }.sorted { $0.day < $1.day },
            areaPauses: state.areaPauses.flatMap { area, ranges in
                ranges.map { AreaPauseRecord(area: area.rawValue, start: $0.start.description, end: $0.end?.description) }
            }.sorted { ($0.area, $0.start) < ($1.area, $1.start) }
        )
    }
}

extension GoalRecord {
    public init(_ goal: Goal) {
        self.init(
            id: goal.id, area: goal.area.rawValue, title: goal.title, start: goal.start.description,
            end: goal.end.description, importance: goal.importance, kind: "",
            pauses: goal.pauses.map(PauseRecord.init), closure: goal.closure.map(ClosureRecord.init), isPinned: goal.isPinned
        )
        switch goal.kind {
        case .recurring(let recurrence, let difficulty):
            kind = "recurring"
            self.difficulty = difficulty.rawValue
            self.recurrence = recurrence.versions.map(RecurrenceVersionRecord.init)
        case .cumulative(let total, let unit):
            kind = "cumulative"
            self.total = total
            self.unit = unit
        case .targetValue(let spec):
            kind = "targetValue"
            initial = spec.initial
            target = spec.target
            unit = spec.unit
            smoothsRecentValues = spec.smoothsRecentValues
            recurrence = spec.checkIn?.versions.map(RecurrenceVersionRecord.init)
        case .milestones(let milestones):
            kind = "milestones"
            self.milestones = milestones.map { MilestoneRecord(id: $0.id, title: $0.title, weight: $0.weight) }
        }
    }
}

extension RecurrenceVersionRecord {
    public init(_ version: RecurrenceVersion) {
        let period: String
        var weekdays: [Int]?
        switch version.rule.period {
        case .daily: period = "daily"
        case .weekdays(let days): period = "weekdays"; weekdays = days.map(\.rawValue).sorted()
        case .weekly: period = "weekly"
        case .monthly: period = "monthly"
        }
        let target: String
        var unit: String?
        switch version.rule.target {
        case .check: target = "check"
        case .count: target = "count"
        case .quantity(_, let u): target = "quantity"; unit = u
        }
        self.init(effectiveFrom: version.effectiveFrom.description, period: period, weekdays: weekdays,
                  target: target, amount: version.rule.target.amount, unit: unit)
    }
}

extension PauseRecord {
    public init(_ range: DayRange) {
        self.init(start: range.start.description, end: range.end?.description)
    }
}

extension ClosureRecord {
    public init(_ closure: GoalClosure) {
        switch closure {
        case .archived(let day): self.init(kind: "archived", day: day.description)
        case .removedFromYear(let day): self.init(kind: "removedFromYear", day: day.description)
        }
    }
}

extension MissionRecord {
    public init(_ mission: Mission) {
        var schedule = "once"
        var recurrence: [RecurrenceVersionRecord]?
        var due: String?
        switch mission.schedule {
        case .recurring(let r): schedule = "recurring"; recurrence = r.versions.map(RecurrenceVersionRecord.init)
        case .once(let d): due = d?.description
        }
        self.init(
            id: mission.id, area: mission.area.rawValue, title: mission.title, difficulty: mission.difficulty.rawValue,
            schedule: schedule, recurrence: recurrence, due: due, createdOn: mission.createdOn.description,
            goalID: mission.goalID, contribution: mission.contribution, archivedOn: mission.archivedOn?.description,
            isPinned: mission.isPinned
        )
    }
}

extension LogRecord {
    public init(_ log: LogEntry) {
        let kind: String
        let refID: UUID
        var milestoneID: UUID?
        switch log.kind {
        case .mission(let id): kind = "mission"; refID = id
        case .measurement(let id): kind = "measurement"; refID = id
        case .milestone(let goalID, let mID): kind = "milestone"; refID = goalID; milestoneID = mID
        case .increment(let id): kind = "increment"; refID = id
        }
        self.init(
            id: log.id, timestamp: Timestamps.milliseconds(log.timestamp), day: log.day.description,
            area: log.area.rawValue, kind: kind, refID: refID, milestoneID: milestoneID, amount: log.amount,
            difficulty: log.difficulty.rawValue, linkedGoalID: log.linkedGoalID, contribution: log.contribution
        )
    }
}

// MARK: - Records → engine (validating)

extension BackupDocument {
    /// Checks format and version, then rebuilds the state. Throws on the first problem.
    public func gameState() throws -> GameState {
        guard Self.isKnownFormat(format) else { throw BackupError.wrongFormat }
        guard (1...Self.currentVersion).contains(version) else { throw BackupError.unsupportedVersion(version) }
        try unique(goals.map(\.id) + missions.map(\.id))
        try unique(logs.map(\.id))
        var planDays = Set<String>()
        for plan in dayPlans where !planDays.insert(plan.day).inserted { throw BackupError.duplicateDayPlan(plan.day) }

        var areaPauses: [Area: [DayRange]] = [:]
        for record in self.areaPauses {
            areaPauses[try parseArea(record.area), default: []].append(try parseRange(record.start, record.end))
        }
        return GameState(
            goals: try goals.map { try $0.goal() },
            missions: try missions.map { try $0.mission() },
            logs: try logs.map { try $0.entry() },
            dayPlans: try dayPlans.map { DayPlan(day: try parseDay($0.day), missionIDs: $0.missionIDs) },
            areaPauses: areaPauses
        )
    }

    private func unique(_ ids: [UUID]) throws {
        var seen = Set<UUID>()
        for id in ids where !seen.insert(id).inserted { throw BackupError.duplicateID(id) }
    }
}

extension GoalRecord {
    public func goal() throws -> Goal {
        guard (1...3).contains(importance) else { throw BackupError.invalidValue(field: "goal.importance") }
        let kind: GoalKind
        switch self.kind {
        case "recurring":
            guard let difficulty = Difficulty(rawValue: difficulty ?? "") else { throw BackupError.invalidValue(field: "goal.difficulty") }
            kind = .recurring(try recurrenceHistory(recurrence), difficulty: difficulty)
        case "cumulative":
            guard let total, total > 0 else { throw BackupError.invalidValue(field: "goal.total") }
            kind = .cumulative(total: total, unit: unit ?? "")
        case "targetValue":
            guard let initial, let target else { throw BackupError.invalidValue(field: "goal.target") }
            let checkIn = try recurrence.map { try recurrenceHistory($0) }
            kind = .targetValue(TargetValueSpec(initial: initial, target: target, unit: unit ?? "",
                                                checkIn: checkIn, smoothsRecentValues: smoothsRecentValues ?? false))
        case "milestones":
            guard let milestones, !milestones.isEmpty else { throw BackupError.invalidValue(field: "goal.milestones") }
            kind = .milestones(milestones.map { Milestone(id: $0.id, title: $0.title, weight: $0.weight) })
        default:
            throw BackupError.invalidValue(field: "goal.kind")
        }
        let closure: GoalClosure? = try self.closure.map { record throws in
            let day = try parseDay(record.day)
            switch record.kind {
            case "archived": return .archived(on: day)
            case "removedFromYear": return .removedFromYear(on: day)
            default: throw BackupError.invalidValue(field: "goal.closure")
            }
        }
        let start = try parseDay(start), end = try parseDay(end)
        guard start <= end else { throw BackupError.invalidValue(field: "goal.end") }
        return Goal(
            id: id, area: try parseArea(area), title: title, start: start, end: end, importance: importance,
            kind: kind, pauses: try pauses.map { try parseRange($0.start, $0.end) }, closure: closure, isPinned: isPinned
        )
    }
}

extension MissionRecord {
    public func mission() throws -> Mission {
        guard let difficulty = Difficulty(rawValue: difficulty) else { throw BackupError.invalidValue(field: "mission.difficulty") }
        let schedule: MissionSchedule
        switch self.schedule {
        case "recurring": schedule = .recurring(try recurrenceHistory(recurrence))
        case "once": schedule = .once(due: try due.map { try parseDay($0) })
        default: throw BackupError.invalidValue(field: "mission.schedule")
        }
        return Mission(
            id: id, area: try parseArea(area), title: title, difficulty: difficulty, schedule: schedule,
            createdOn: try parseDay(createdOn), goalID: goalID, contribution: contribution,
            archivedOn: try archivedOn.map { try parseDay($0) }, isPinned: isPinned
        )
    }
}

extension LogRecord {
    public func entry() throws -> LogEntry {
        guard let difficulty = Difficulty(rawValue: difficulty) else { throw BackupError.invalidValue(field: "log.difficulty") }
        let kind: LogKind
        switch self.kind {
        case "mission": kind = .mission(refID)
        case "measurement": kind = .measurement(goalID: refID)
        case "increment": kind = .increment(goalID: refID)
        case "milestone":
            guard let milestoneID else { throw BackupError.invalidValue(field: "log.milestoneID") }
            kind = .milestone(goalID: refID, milestoneID: milestoneID)
        default: throw BackupError.invalidValue(field: "log.kind")
        }
        return LogEntry(
            id: id, timestamp: Timestamps.date(milliseconds: timestamp), day: try parseDay(day), area: try parseArea(area),
            kind: kind, amount: amount, difficulty: difficulty, linkedGoalID: linkedGoalID, contribution: contribution
        )
    }
}

extension RecurrenceVersionRecord {
    public func version() throws -> RecurrenceVersion {
        let period: PeriodKind
        switch self.period {
        case "daily": period = .daily
        case "weekly": period = .weekly
        case "monthly": period = .monthly
        case "weekdays":
            let days = (weekdays ?? []).compactMap(Weekday.init(rawValue:))
            guard !days.isEmpty, days.count == weekdays?.count else { throw BackupError.invalidValue(field: "recurrence.weekdays") }
            period = .weekdays(Set(days))
        default: throw BackupError.invalidValue(field: "recurrence.period")
        }
        guard amount > 0, amount.isFinite else { throw BackupError.invalidValue(field: "recurrence.amount") }
        let target: RecurringTarget
        switch self.target {
        case "check": target = .check
        case "count":
            guard amount == amount.rounded() else { throw BackupError.invalidValue(field: "recurrence.amount") }
            target = .count(Int(amount))
        case "quantity": target = .quantity(amount, unit: unit ?? "")
        default: throw BackupError.invalidValue(field: "recurrence.target")
        }
        return RecurrenceVersion(effectiveFrom: try parseDay(effectiveFrom), rule: RecurrenceRule(period: period, target: target))
    }
}

// MARK: - Helpers

private func recurrenceHistory(_ records: [RecurrenceVersionRecord]?) throws -> Recurrence {
    guard let records, !records.isEmpty else { throw BackupError.invalidValue(field: "recurrence") }
    let versions = try records.map { try $0.version() }
    guard Set(versions.map(\.effectiveFrom)).count == versions.count else { throw BackupError.invalidValue(field: "recurrence.effectiveFrom") }
    return Recurrence(versions: versions)
}

private func parseDay(_ string: String) throws -> DayKey {
    guard string.count == 10, let key = DayKey(string), key.description == string else { throw BackupError.invalidDay(string) }
    return key
}

private func parseArea(_ raw: String) throws -> Area {
    guard let area = Area(rawValue: raw) else { throw BackupError.invalidValue(field: "area") }
    return area
}

private func parseRange(_ start: String, _ end: String?) throws -> DayRange {
    let range = DayRange(start: try parseDay(start), end: try end.map { try parseDay($0) })
    if let e = range.end, e < range.start { throw BackupError.invalidValue(field: "pause.end") }
    return range
}
