import Backup
import Foundation

/// Conversions between stored models and backup records. Nothing here
/// interprets the data: validation happens when records become engine types.
enum StoredJSON {
    static func encode<T: Encodable>(_ value: T) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try! encoder.encode(value)
    }

    static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do { return try JSONDecoder().decode(type, from: data) } catch { throw StoreError.corrupted }
    }
}

enum StoreError: Error, Equatable {
    /// Stored data could not be read back.
    case corrupted
    /// Only items without history can be deleted.
    case hasHistory
}

extension GoalModel {
    convenience init(record r: GoalRecord) {
        self.init(
            id: r.id, categoryID: r.category ?? UUID(), title: r.title, start: r.start, end: r.end, importance: r.importance, kind: r.kind,
            difficulty: r.difficulty, total: r.total, unit: r.unit, initialValue: r.initial, targetValue: r.target,
            smoothsRecentValues: r.smoothsRecentValues, checkInTitle: r.checkInTitle, recurrenceData: r.recurrence.map(StoredJSON.encode),
            milestonesData: r.milestones.map(StoredJSON.encode), pausesData: StoredJSON.encode(r.pauses),
            closureKind: r.closure?.kind, closureDay: r.closure?.day, isPinned: r.isPinned
        )
    }

    func record() throws -> GoalRecord {
        var closure: ClosureRecord?
        if let closureKind, let closureDay { closure = ClosureRecord(kind: closureKind, day: closureDay) }
        guard let categoryID else { throw StoreError.corrupted }
        var record = GoalRecord(
            id: id, category: categoryID, title: title, start: start, end: end, importance: importance, kind: kind,
            difficulty: difficulty, total: total, unit: unit, initial: initialValue, target: targetValue,
            smoothsRecentValues: smoothsRecentValues,
            recurrence: try recurrenceData.map { try StoredJSON.decode([RecurrenceVersionRecord].self, from: $0) },
            milestones: try milestonesData.map { try StoredJSON.decode([MilestoneRecord].self, from: $0) },
            pauses: try StoredJSON.decode([PauseRecord].self, from: pausesData),
            closure: closure, isPinned: isPinned
        )
        record.checkInTitle = checkInTitle
        return record
    }
}

extension MissionModel {
    convenience init(record r: MissionRecord) {
        self.init(
            id: r.id, categoryID: r.category ?? UUID(), title: r.title, difficulty: r.difficulty, schedule: r.schedule,
            recurrenceData: r.recurrence.map(StoredJSON.encode), due: r.due, createdOn: r.createdOn,
            goalID: r.goalID, contribution: r.contribution, archivedOn: r.archivedOn, isPinned: r.isPinned
        )
    }

    func record() throws -> MissionRecord {
        guard let categoryID else { throw StoreError.corrupted }
        return MissionRecord(
            id: id, category: categoryID, title: title, difficulty: difficulty, schedule: schedule,
            recurrence: try recurrenceData.map { try StoredJSON.decode([RecurrenceVersionRecord].self, from: $0) },
            due: due, createdOn: createdOn, goalID: goalID, contribution: contribution,
            archivedOn: archivedOn, isPinned: isPinned
        )
    }
}

extension LogEntryModel {
    convenience init(record r: LogRecord) {
        self.init(
            id: r.id, timestamp: Timestamps.date(milliseconds: r.timestamp), day: r.day, categoryID: r.category ?? UUID(), kind: r.kind,
            refID: r.refID, milestoneID: r.milestoneID, amount: r.amount, difficulty: r.difficulty,
            linkedGoalID: r.linkedGoalID, contribution: r.contribution
        )
    }

    func record() throws -> LogRecord {
        guard let categoryID else { throw StoreError.corrupted }
        return LogRecord(
            id: id, timestamp: Timestamps.milliseconds(timestamp), day: day, category: categoryID, kind: kind, refID: refID,
            milestoneID: milestoneID, amount: amount, difficulty: difficulty, linkedGoalID: linkedGoalID,
            contribution: contribution
        )
    }
}

extension DayPlanModel {
    convenience init(record r: DayPlanRecord) {
        self.init(day: r.day, missionIDsData: StoredJSON.encode(r.missionIDs))
    }

    func record() throws -> DayPlanRecord {
        DayPlanRecord(day: day, missionIDs: try StoredJSON.decode([UUID].self, from: missionIDsData))
    }
}

extension CategoryModel {
    convenience init(record r: CategoryRecord) {
        self.init(id: r.id, name: r.name, icon: r.icon, order: r.order, pausesData: StoredJSON.encode(r.pauses),
                  archivedOn: r.archivedOn, template: r.template)
    }

    func record() throws -> CategoryRecord {
        CategoryRecord(id: id, name: name, icon: icon, order: order,
                       pauses: try StoredJSON.decode([PauseRecord].self, from: pausesData), archivedOn: archivedOn,
                       template: template)
    }
}
