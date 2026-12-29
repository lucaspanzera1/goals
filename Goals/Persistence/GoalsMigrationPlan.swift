import Backup
import Foundation
import SwiftData

enum GoalsMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    static var stages: [MigrationStage] { [V1toV2.stage] }
}

/// V1 → V2: the six fixed areas become categories with stable ids (`LegacyAreas`).
/// Before anything changes, the V1 data is written next to the store as a
/// format 1 backup, which the app can import if something goes wrong.
enum V1toV2 {
    /// Area pauses live in a V1 table that V2 drops: read before, used after.
    nonisolated(unsafe) static var areaPauses: [AreaPauseRecord] = []

    static let stage = MigrationStage.custom(
        fromVersion: SchemaV1.self, toVersion: SchemaV2.self,
        willMigrate: { context in
            let pauses = try context.fetch(FetchDescriptor<SchemaV1.AreaPauseModel>())
            areaPauses = pauses.map { AreaPauseRecord(area: $0.area, start: $0.start, end: $0.end) }
            if let url = context.container.configurations.first?.url {
                try saveCopy(of: context, next: url)
            }
            pauses.forEach(context.delete)
            try context.save()
        },
        didMigrate: { context in
            try migrate(context)
            areaPauses = []
        }
    )

    /// Fills the categories and the category ids. Unknown areas stay empty, so
    /// loading fails into the recovery screen instead of guessing.
    static func migrate(_ context: ModelContext) throws {
        var pauses: [String: [PauseRecord]] = [:]
        for record in areaPauses { pauses[record.area, default: []].append(PauseRecord(start: record.start, end: record.end)) }
        for (index, area) in LegacyAreas.all.enumerated() {
            context.insert(CategoryModel(id: area.id.rawValue, name: area.name, icon: area.icon, order: index,
                                         pausesData: StoredJSON.encode(pauses[area.key] ?? []), archivedOn: nil, template: area.key))
        }
        for goal in try context.fetch(FetchDescriptor<GoalModel>()) {
            if let area = goal.legacyArea {
                goal.categoryID = LegacyAreas.id(forKey: area)?.rawValue
                if area == "weight", goal.kind == "targetValue", goal.recurrenceData != nil, goal.checkInTitle == nil {
                    goal.checkInTitle = LegacyAreas.weighInTitle
                }
            }
            goal.legacyArea = nil
        }
        for mission in try context.fetch(FetchDescriptor<MissionModel>()) {
            if let area = mission.legacyArea { mission.categoryID = LegacyAreas.id(forKey: area)?.rawValue }
            mission.legacyArea = nil
        }
        for log in try context.fetch(FetchDescriptor<LogEntryModel>()) {
            if let area = log.legacyArea { log.categoryID = LegacyAreas.id(forKey: area)?.rawValue }
            log.legacyArea = nil
        }
        try context.save()
    }

    /// The V1 data as a format 1 backup, beside the store. Written once.
    private static func saveCopy(of context: ModelContext, next storeURL: URL) throws {
        let copy = storeURL.deletingLastPathComponent().appendingPathComponent("goals-before-v2.json")
        guard !FileManager.default.fileExists(atPath: copy.path) else { return }
        func json<T: Decodable>(_ type: T.Type, _ data: Data?) -> T? { data.flatMap { try? JSONDecoder().decode(type, from: $0) } }
        let goals = try context.fetch(FetchDescriptor<SchemaV1.GoalModel>()).map { g in
            var r = GoalRecord(id: g.id, category: UUID(), title: g.title, start: g.start, end: g.end, importance: g.importance,
                               kind: g.kind, difficulty: g.difficulty, total: g.total, unit: g.unit, initial: g.initialValue,
                               target: g.targetValue, smoothsRecentValues: g.smoothsRecentValues,
                               recurrence: json([RecurrenceVersionRecord].self, g.recurrenceData),
                               milestones: json([MilestoneRecord].self, g.milestonesData),
                               pauses: json([PauseRecord].self, g.pausesData) ?? [],
                               closure: g.closureKind.flatMap { kind in g.closureDay.map { ClosureRecord(kind: kind, day: $0) } },
                               isPinned: g.isPinned)
            r.category = nil; r.area = g.area
            return r
        }
        let missions = try context.fetch(FetchDescriptor<SchemaV1.MissionModel>()).map { m in
            var r = MissionRecord(id: m.id, category: UUID(), title: m.title, difficulty: m.difficulty, schedule: m.schedule,
                                  recurrence: json([RecurrenceVersionRecord].self, m.recurrenceData), due: m.due,
                                  createdOn: m.createdOn, goalID: m.goalID, contribution: m.contribution,
                                  archivedOn: m.archivedOn, isPinned: m.isPinned)
            r.category = nil; r.area = m.area
            return r
        }
        let logs = try context.fetch(FetchDescriptor<SchemaV1.LogEntryModel>()).map { l in
            var r = LogRecord(id: l.id, timestamp: Timestamps.milliseconds(l.timestamp), day: l.day, category: UUID(),
                              kind: l.kind, refID: l.refID, milestoneID: l.milestoneID, amount: l.amount,
                              difficulty: l.difficulty, linkedGoalID: l.linkedGoalID, contribution: l.contribution)
            r.category = nil; r.area = l.area
            return r
        }
        let plans = try context.fetch(FetchDescriptor<SchemaV1.DayPlanModel>()).map { p in
            DayPlanRecord(day: p.day, missionIDs: json([UUID].self, p.missionIDsData) ?? [])
        }
        let document = BackupDocument(version: 1, exportedAt: Timestamps.milliseconds(Date()), goals: goals, missions: missions,
                                      logs: logs, dayPlans: plans, areaPauses: areaPauses)
        try BackupCodec.encode(document).write(to: copy, options: .atomic)
    }
}

enum Persistence {
    static var schema: Schema { Schema(versionedSchema: SchemaV2.self) }

    /// The app's container. `inMemory` is for tests and previews.
    static func makeContainer(inMemory: Bool = false, url: URL? = nil) throws -> ModelContainer {
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else if let url {
            configuration = ModelConfiguration(schema: schema, url: url)
        } else {
            configuration = ModelConfiguration(schema: schema)
        }
        return try ModelContainer(for: schema, migrationPlan: GoalsMigrationPlan.self, configurations: configuration)
    }
}
