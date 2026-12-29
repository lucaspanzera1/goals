import Backup
import Engine
import Foundation
import SwiftData
import Testing
@testable import Goals

@MainActor
@Suite("Data protection")
struct DataProtectionTests {
    let t0 = Timestamps.date(milliseconds: 1_798_000_000_000)

    func makeStore() throws -> GameStore {
        try GameStore.withTestCategories()
    }

    func goalCount(_ store: GameStore) throws -> Int {
        try store.container.mainContext.fetchCount(FetchDescriptor<GoalModel>())
    }

    static let missingCategory = UUID(uuidString: "DEADBEEF-0000-4000-8000-000000000001")!

    /// A goal in a category that does not exist: valid storage, invalid data.
    func insertInvalidGoal(_ store: GameStore, title: String = "Meta estranha") throws {
        let record = GoalRecord(id: UUID(), category: Self.missingCategory, title: title, start: "2027-01-01", end: "2027-12-31",
                                importance: 2, kind: "cumulative", total: 3, unit: "x")
        store.container.mainContext.insert(GoalModel(record: record))
        try store.container.mainContext.save()
    }

    // MARK: Recovery

    @Test func invalidStoredDataOpensRecoveryAndKeepsTheDatabase() throws {
        let store = try makeStore()
        try store.replaceAll(with: SampleState.rich())
        try insertInvalidGoal(store)
        let before = store.rawData(at: t0)

        guard case .recovery(_, let reason) = Startup.evaluate(store) else {
            Issue.record("expected recovery"); return
        }
        #expect(reason.contains("categoria que não existe"))
        #expect(try goalCount(store) == 8)
        #expect(store.rawData(at: t0) == before) // evaluating changed nothing
    }

    @Test func rawExportKeepsInvalidRecords() throws {
        let store = try makeStore()
        try insertInvalidGoal(store, title: "Guardar isto")
        let raw = try #require(String(data: store.rawData(at: t0), encoding: .utf8))
        #expect(raw.contains("Guardar isto") && raw.contains(Self.missingCategory.uuidString))
    }

    @Test func rawExportSurvivesUnreadableFields() throws {
        let store = try makeStore()
        try store.replaceAll(with: SampleState.rich())
        let goal = try #require(try store.container.mainContext.fetch(FetchDescriptor<GoalModel>()).first)
        goal.pausesData = Data([0xFF, 0x00, 0x13])
        try store.container.mainContext.save()

        guard case .recovery = Startup.evaluate(store) else { Issue.record("expected recovery"); return }
        let raw = try #require(String(data: store.rawData(at: t0), encoding: .utf8))
        #expect(raw.contains("raw-dump") && raw.contains("base64") && raw.contains(goal.title))
    }

    @Test func importingFromRecoveryKeepsACopyOfTheBrokenData() throws {
        let store = try makeStore()
        try insertInvalidGoal(store, title: "Antes da recuperação")
        let copies = SafetyCopyStore(directory: temporaryDirectory())
        let service = BackupService(store: store, safetyCopies: copies)
        let backup = BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: t0))

        try service.confirm(try service.prepareImport(backup), at: t0)

        guard case .ready = Startup.evaluate(store) else { Issue.record("expected ready"); return }
        let saved = try #require(copies.list().first)
        #expect(try String(data: copies.data(of: saved), encoding: .utf8)?.contains("Antes da recuperação") == true)
    }

    // MARK: Safety copies

    @Test func everyImportFirstSavesTheCurrentData() throws {
        let store = try makeStore()
        let copies = SafetyCopyStore(directory: temporaryDirectory())
        let service = BackupService(store: store, safetyCopies: copies)
        try store.replaceAll(with: SampleState.rich())
        let original = try service.export(at: t0)

        try service.confirm(try service.prepareImport(BackupCodec.encode(BackupDocument(state: GameState(), exportedAt: t0))), at: t0)
        #expect(store.isEmpty)
        #expect(try copies.list().map { try copies.data(of: $0) } == [original])
    }

    @Test func keepsTheThreeNewestAndRestoresOne() throws {
        let store = try makeStore()
        let copies = SafetyCopyStore(directory: temporaryDirectory())
        let service = BackupService(store: store, safetyCopies: copies)
        let jan1 = DayKey(year: 2027, month: 1, day: 1)
        func state(_ n: Int) -> GameState {
            GameState(goals: [Goal(category: .reading, title: "Versão \(n)", start: jan1, end: jan1.endOfYear, kind: .cumulative(total: 1, unit: "x"))],
                      categories: LegacyAreas.categories(pauses: [:]))
        }
        try store.replaceAll(with: state(0))
        for n in 1...4 {
            let data = BackupCodec.encode(BackupDocument(state: state(n), exportedAt: t0))
            try service.confirm(try service.prepareImport(data), at: t0.addingTimeInterval(Double(n)))
        }
        let list = copies.list()
        #expect(list.count == 3)
        #expect(list.map(\.createdAt) == [4, 3, 2].map { t0.addingTimeInterval(Double($0)) })

        // The newest copy holds version 3 (the data replaced by the 4th import).
        try service.confirm(try service.prepareRestore(list[0]), at: t0.addingTimeInterval(5))
        #expect(try store.loadState().goals.map(\.title) == ["Versão 3"])
        #expect(copies.list().count == 3)
    }

    @Test func importDoesNotHappenIfTheCopyFails() throws {
        let store = try makeStore()
        try store.replaceAll(with: SampleState.rich())
        // A file where the copies directory should be: writing a copy fails.
        let blocker = temporaryDirectory()
        try Data("x".utf8).write(to: blocker)
        defer { try? FileManager.default.removeItem(at: blocker) }
        let service = BackupService(store: store, safetyCopies: SafetyCopyStore(directory: blocker))
        let before = try service.export(at: t0)

        let pending = try service.prepareImport(BackupCodec.encode(BackupDocument(state: GameState(), exportedAt: t0)))
        #expect(throws: (any Error).self) { try service.confirm(pending, at: t0) }
        #expect(try service.export(at: t0) == before)
    }
}
