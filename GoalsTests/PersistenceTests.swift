import Backup
import Engine
import Foundation
import SwiftData
import Testing
@testable import Goals

@MainActor
@Suite("Persistence and backup")
struct PersistenceTests {
    let exportedAt = Timestamps.date(milliseconds: 1_798_000_000_000)

    func makeStore() throws -> GameStore {
        try GameStore.withTestCategories()
    }

    func makeService(_ store: GameStore) -> BackupService {
        BackupService(store: store, safetyCopies: SafetyCopyStore(directory: temporaryDirectory()))
    }

    @Test func exportEraseImportRestoresTheSameState() throws {
        let store = try makeStore()
        let service = makeService(store)
        try store.replaceAll(with: SampleState.rich())

        let exported = try service.export(at: exportedAt)
        try store.eraseAll()
        #expect(store.isEmpty)
        #expect(try store.loadState() == GameState())

        try service.confirm(try service.prepareImport(exported), at: exportedAt)
        #expect(try service.export(at: exportedAt) == exported)
        #expect(normalized(try store.loadState()) == normalized(SampleState.rich()))
    }

    @Test func invalidFilesChangeNothing() throws {
        let store = try makeStore()
        let service = makeService(store)
        try store.replaceAll(with: SampleState.rich())
        let before = try service.export(at: exportedAt)

        var broken = try JSONSerialization.jsonObject(with: before) as! [String: Any]
        var goals = broken["goals"] as! [[String: Any]]
        goals[0]["start"] = "2027-13-01"
        broken["goals"] = goals
        let invalidInputs: [Data] = [
            Data("{}".utf8),
            Data("not a backup".utf8),
            try JSONSerialization.data(withJSONObject: broken),
            Data(),
        ]
        for data in invalidInputs {
            #expect(throws: BackupError.self) { try service.prepareImport(data) }
        }
        #expect(try service.export(at: exportedAt) == before)
    }

    @Test func importWaitsForConfirmation() throws {
        let store = GameStore(container: try Persistence.makeContainer(inMemory: true))
        let service = makeService(store)
        let data = BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: exportedAt))

        let pending = try service.prepareImport(data)
        #expect(store.isEmpty) // nothing written yet
        #expect(pending.goalCount == 7 && pending.missionCount == 3 && pending.logCount == 7)
        #expect(pending.confirmationMessage.contains("7 metas"))

        try service.confirm(pending, at: exportedAt)
        #expect(!store.isEmpty)
    }

    @Test func importReplacesInsteadOfMerging() throws {
        let store = try makeStore()
        let service = makeService(store)
        let jan1 = DayKey(year: 2027, month: 1, day: 1)
        let other = Goal(category: .food, title: "Outra", start: jan1, end: jan1.endOfYear, kind: .cumulative(total: 1, unit: "x"))
        try store.replaceAll(with: GameState(goals: [other]))

        let data = BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: exportedAt))
        try service.confirm(try service.prepareImport(data), at: exportedAt)
        #expect(try !store.loadState().goals.contains { $0.id == other.id })
    }

    @Test func dataSurvivesReopeningTheStore() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "goals-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }
        do {
            let store = GameStore(container: try Persistence.makeContainer(url: url))
            try store.replaceAll(with: SampleState.rich())
        }
        let reopened = GameStore(container: try Persistence.makeContainer(url: url))
        #expect(normalized(try reopened.loadState()) == normalized(SampleState.rich()))
    }

    @Test func schemaIsVersioned() {
        #expect(SchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(SchemaV2.versionIdentifier == Schema.Version(2, 0, 0))
        #expect(GoalsMigrationPlan.schemas.count == 2 && GoalsMigrationPlan.stages.count == 1)
        #expect(BackupDocument.currentVersion == 2)
    }

    @Test func backupFileNameUsesTheDay() {
        #expect(BackupService.fileName(for: DayKey(year: 2027, month: 1, day: 4)) == "goals-backup-2027-01-04.json")
    }
}

/// Sorts every collection so states can be compared regardless of storage order.
func normalized(_ s: GameState) -> GameState {
    GameState(
        goals: s.goals.sorted { $0.id.uuidString < $1.id.uuidString },
        missions: s.missions.sorted { $0.id.uuidString < $1.id.uuidString },
        logs: s.logs.sorted { $0.id.uuidString < $1.id.uuidString },
        dayPlans: s.dayPlans.sorted { $0.day < $1.day },
        categories: s.categories.sorted { $0.id < $1.id }
    )
}

func temporaryDirectory() -> URL {
    FileManager.default.temporaryDirectory.appending(path: "goals-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
}
