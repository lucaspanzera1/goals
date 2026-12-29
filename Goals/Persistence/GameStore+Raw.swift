import Backup
import Foundation
import SwiftData

extension GameStore {
    /// The current data as a backup file: validated when possible, otherwise
    /// the stored records as they are (see `rawData`). Used for safety copies.
    func snapshotData(at date: Date) -> Data {
        if let state = try? loadState() {
            return BackupCodec.encode(BackupDocument(state: state, exportedAt: date))
        }
        return rawData(at: date)
    }

    /// Everything stored, without validation. In backup format if the records
    /// can be read; if some stored field is unreadable, a field-by-field dump
    /// with that field in base64, so nothing is lost.
    func rawData(at date: Date) -> Data {
        if let document = try? document(exportedAt: date) {
            return BackupCodec.encode(document)
        }
        return fieldDump(at: date)
    }

    private func fieldDump(at date: Date) -> Data {
        let context = container.mainContext
        func value(_ any: Any?) -> Any {
            switch any {
            case nil: return NSNull()
            case let uuid as UUID: return uuid.uuidString
            case let data as Data: return ["base64": data.base64EncodedString()]
            case let date as Date: return Timestamps.milliseconds(date)
            case let some?: return some
            }
        }
        func rows<T>(_ items: [T], _ fields: (T) -> [String: Any?]) -> [[String: Any]] {
            items.map { fields($0).mapValues(value) }
        }
        let goals = (try? context.fetch(FetchDescriptor<GoalModel>())) ?? []
        let missions = (try? context.fetch(FetchDescriptor<MissionModel>())) ?? []
        let logs = (try? context.fetch(FetchDescriptor<LogEntryModel>())) ?? []
        let plans = (try? context.fetch(FetchDescriptor<DayPlanModel>())) ?? []
        let categories = (try? context.fetch(FetchDescriptor<CategoryModel>())) ?? []
        let dump: [String: Any] = [
            "format": "raw-dump",
            "exportedAt": Timestamps.milliseconds(date),
            "goals": rows(goals) { g in [
                "id": g.id, "category": g.categoryID, "title": g.title, "start": g.start, "end": g.end,
                "importance": g.importance, "kind": g.kind, "difficulty": g.difficulty, "total": g.total,
                "unit": g.unit, "initial": g.initialValue, "target": g.targetValue,
                "smoothsRecentValues": g.smoothsRecentValues, "checkInTitle": g.checkInTitle, "recurrence": g.recurrenceData,
                "milestones": g.milestonesData, "pauses": g.pausesData, "closureKind": g.closureKind,
                "closureDay": g.closureDay, "isPinned": g.isPinned,
            ] },
            "missions": rows(missions) { m in [
                "id": m.id, "category": m.categoryID, "title": m.title, "difficulty": m.difficulty, "schedule": m.schedule,
                "recurrence": m.recurrenceData, "due": m.due, "createdOn": m.createdOn, "goalID": m.goalID,
                "contribution": m.contribution, "archivedOn": m.archivedOn, "isPinned": m.isPinned,
            ] },
            "logs": rows(logs) { l in [
                "id": l.id, "timestamp": l.timestamp, "day": l.day, "category": l.categoryID, "kind": l.kind,
                "refID": l.refID, "milestoneID": l.milestoneID, "amount": l.amount, "difficulty": l.difficulty,
                "linkedGoalID": l.linkedGoalID, "contribution": l.contribution,
            ] },
            "dayPlans": rows(plans) { p in ["day": p.day, "missionIDs": p.missionIDsData] },
            "categories": rows(categories) { c in [
                "id": c.id, "name": c.name, "icon": c.icon, "order": c.order, "pauses": c.pausesData, "archivedOn": c.archivedOn, "template": c.template,
            ] },
        ]
        return (try? JSONSerialization.data(withJSONObject: dump, options: [.prettyPrinted, .sortedKeys])) ?? Data()
    }
}
