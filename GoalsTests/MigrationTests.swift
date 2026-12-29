import Foundation
import SwiftData
import Testing
import Backup
import Engine
@testable import Goals

private final class FixtureBundle {}

/// Real V1 data, written by the V1 app before categories existed, must give the same
/// year percentage, attributes and level after moving to V2.
@MainActor
@Suite struct MigrationTests {
    struct Expected: Decodable {
        struct Attribute: Decodable { var value: Double; var peak: Double }
        var today: String
        var level: Int
        var respect: Int
        var yearPercent: Double
        var attributes: [String: Attribute]
    }

    static func fixture(_ name: String, _ ext: String) throws -> URL {
        try #require(Bundle(for: FixtureBundle.self).url(forResource: name, withExtension: ext))
    }

    static var expected: Expected {
        get throws { try JSONDecoder().decode(Expected.self, from: Data(contentsOf: fixture("v1-expected", "json"))) }
    }

    static let today = DayKey(year: 2027, month: 3, day: 15)

    /// Compares everything the user sees as a result of the history.
    func check(_ state: GameState) throws {
        let expected = try Self.expected
        let engine = GameEngine()
        let snapshot = engine.snapshot(of: state, today: Self.today)
        #expect(snapshot.level == expected.level)
        #expect(snapshot.respect == expected.respect)
        guard case .progress(let progress) = engine.yearSummary(of: state, year: 2027, today: Self.today) else {
            Issue.record("no year progress"); return
        }
        #expect(progress.percent == expected.yearPercent)
        #expect(snapshot.attributes.count == expected.attributes.count)
        for (key, value) in expected.attributes {
            let id = try #require(LegacyAreas.id(forKey: key))
            let attribute = snapshot.attributes[id] ?? .zero
            #expect(abs(attribute.value - value.value) < 1e-9, "\(key)")
            #expect(abs(attribute.peak - value.peak) < 1e-9, "\(key)")
        }
        // The six old areas are categories now, with their names and icons, nothing archived.
        #expect(state.categories.sorted { $0.order < $1.order }.map(\.name)
                == ["Faculdade", "Trabalho", "Academia", "Leitura", "Comida", "Peso"])
        #expect(state.categories.allSatisfy { $0.archivedOn == nil && IconCatalog.symbol($0.icon) == $0.icon })
        // The weigh-in keeps its name now that it no longer comes from the area.
        let weighIns = state.goals.compactMap { goal -> String? in
            guard case .targetValue(let spec) = goal.kind, spec.checkIn != nil else { return nil }
            return spec.checkInTitle
        }
        #expect(!weighIns.isEmpty && weighIns.allSatisfy { $0 == "Registrar peso" })
    }

    @Test func v1StoreMigratesWithoutChangingResults() throws {
        let folder = temporaryDirectory()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "default.store")
        try FileManager.default.copyItem(at: Self.fixture("v1", "store"), to: url)

        let store = GameStore(container: try Persistence.makeContainer(url: url))
        let state = try store.loadState()
        try check(state)
        #expect(state.goals.count > 0 && state.logs.count > 0)

        // A format 1 copy of the old data is left next to the store, once.
        let copy = folder.appending(path: "goals-before-v2.json")
        let (document, _) = try BackupCodec.decode(Data(contentsOf: copy))
        #expect(document.version == BackupDocument.currentVersion)
        #expect(document.goals.count == state.goals.count && document.logs.count == state.logs.count)

        // Opening again is a no-op: same data, no duplicated categories.
        let reopened = try GameStore(container: Persistence.makeContainer(url: url)).loadState()
        #expect(normalized(reopened) == normalized(state))
    }

    @Test func v1BackupImportsWithoutChangingResults() throws {
        let raw = try Data(contentsOf: Self.fixture("v1-backup", "json"))
        #expect(String(decoding: raw, as: UTF8.self).contains("\"version\" : 1"))
        let (document, state) = try BackupCodec.decode(raw)
        #expect(document.version == BackupDocument.currentVersion)
        try check(state)

        // Store and backup paths agree, and a format 2 round trip keeps everything.
        let again = try BackupCodec.decode(BackupCodec.encode(BackupDocument(state: state, exportedAt: Date()))).state
        #expect(normalized(again) == normalized(state))
    }
}
