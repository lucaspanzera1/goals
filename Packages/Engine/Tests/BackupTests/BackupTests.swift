import Foundation
import Testing
@testable import Backup
@testable import Engine

/// Sorts every collection by id so states can be compared regardless of order.
func normalized(_ s: GameState) -> GameState {
    GameState(
        goals: s.goals.sorted { $0.id.uuidString < $1.id.uuidString },
        missions: s.missions.sorted { $0.id.uuidString < $1.id.uuidString },
        logs: s.logs.sorted { $0.id.uuidString < $1.id.uuidString },
        dayPlans: s.dayPlans.sorted { $0.day < $1.day },
        categories: s.categories.sorted { $0.id < $1.id }
    )
}

@Suite("Backup round trip")
struct BackupRoundTripTests {
    let exportedAt = Timestamps.date(milliseconds: 1_798_000_000_123)

    @Test func everythingSurvivesExportAndImport() throws {
        let state = SampleState.rich()
        let data = BackupCodec.encode(BackupDocument(state: state, exportedAt: exportedAt))
        let decoded = try BackupCodec.decode(data)
        #expect(normalized(decoded.state) == normalized(state))
        #expect(decoded.document.exportedAt == 1_798_000_000_123)
        // Same state, same bytes.
        #expect(BackupCodec.encode(BackupDocument(state: decoded.state, exportedAt: exportedAt)) == data)
    }

    @Test func preservesClosuresPausesPlansAndRuleHistory() throws {
        let state = try BackupCodec.decode(BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: exportedAt))).state
        let goals = Dictionary(uniqueKeysWithValues: state.goals.map { ($0.title, $0) })
        #expect(goals["Marmita"]?.closure == .archived(on: DayKey(year: 2027, month: 3, day: 1)))
        #expect(goals["Curso"]?.closure == .removedFromYear(on: DayKey(year: 2027, month: 4, day: 1)))
        #expect(goals["Treinar"]?.pauses.count == 2 && goals["Treinar"]?.pauses.last?.end == nil)
        guard case .recurring(let gym, _) = goals["Treinar"]?.kind else { Issue.record("kind"); return }
        #expect(gym.versions.count == 2)
        #expect(gym.versions[1].rule.period == .weekdays([.monday, .wednesday, .friday]))
        guard case .recurring(let reading, _) = goals["Ler todo dia"]?.kind else { Issue.record("kind"); return }
        #expect(reading.versions.map(\.rule.target) == [.quantity(15, unit: "páginas"), .quantity(20, unit: "páginas")])
        #expect(state.dayPlans.count == 2)
        #expect(state.category(LegacyAreas.id(forKey: "work")!)?.pauses.first?.end == nil)
        #expect(state.categories.first { $0.name == "Investimento" }?.archivedOn == DayKey(year: 2027, month: 5, day: 1))
    }

    @Test func emptyStateRoundTrips() throws {
        let data = BackupCodec.encode(BackupDocument(state: GameState(), exportedAt: exportedAt))
        #expect(try BackupCodec.decode(data).state == GameState())
    }

    @Test func timestampsKeepWholeMilliseconds() {
        let raw = Date(timeIntervalSince1970: 1_798_000_000.123456)
        let normalized = Timestamps.normalized(raw)
        #expect(Timestamps.milliseconds(normalized) == 1_798_000_000_123)
        #expect(Timestamps.normalized(normalized) == normalized)
    }
}

@Suite("Invalid backups")
struct InvalidBackupTests {
    func document() -> [String: Any] {
        let data = BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: Date(timeIntervalSince1970: 0)))
        return try! JSONSerialization.jsonObject(with: data) as! [String: Any]
    }

    func decode(_ object: Any) -> BackupError? {
        let data = try! JSONSerialization.data(withJSONObject: object)
        do { _ = try BackupCodec.decode(data); return nil } catch { return error as? BackupError }
    }

    func editing(_ collection: String, at index: Int = 0, _ change: (inout [String: Any]) -> Void) -> [String: Any] {
        var doc = document()
        var items = doc[collection] as! [[String: Any]]
        change(&items[index])
        doc[collection] = items
        return doc
    }

    @Test func rejectsUnreadableAndForeignFiles() {
        #expect(throws: BackupError.notReadable) { try BackupCodec.decode(Data("not json".utf8)) }
        #expect(decode(["hello": "world"]) == .wrongFormat)
        var doc = document(); doc["format"] = "other-app"
        #expect(decode(doc) == .wrongFormat)
    }

    @Test func rejectsNewerVersions() {
        var doc = document(); doc["version"] = 3
        #expect(decode(doc) == .unsupportedVersion(3))
    }

    @Test func rejectsMissingCollections() {
        var doc = document(); doc.removeValue(forKey: "logs")
        #expect(decode(doc) == .notReadable)
    }

    @Test func rejectsBadValues() {
        #expect(decode(editing("goals") { $0["start"] = "2027-02-30" }) == .invalidDay("2027-02-30"))
        #expect(decode(editing("goals") { $0["category"] = UUID().uuidString }) == .unknownCategory)
        #expect(decode(editing("goals") { $0["importance"] = 5 }) == .invalidValue(field: "goal.importance"))
        #expect(decode(editing("logs") { $0["kind"] = "teleport" }) == .invalidValue(field: "log.kind"))
        #expect(decode(editing("missions") { $0["schedule"] = "sometimes" }) == .invalidValue(field: "mission.schedule"))
    }

    @Test func rejectsBrokenRecurrences() {
        let recurringIndex = (document()["goals"] as! [[String: Any]]).firstIndex { $0["kind"] as? String == "recurring" }!
        #expect(decode(editing("goals", at: recurringIndex) { $0["recurrence"] = [] }) == .invalidValue(field: "recurrence"))
        #expect(decode(editing("goals", at: recurringIndex) {
            $0["recurrence"] = [["effectiveFrom": "2027-01-01", "period": "weekdays", "weekdays": [8], "target": "check", "amount": 1]]
        }) == .invalidValue(field: "recurrence.weekdays"))
        #expect(decode(editing("goals", at: recurringIndex) {
            $0["recurrence"] = [["effectiveFrom": "2027-01-01", "period": "weekly", "target": "count", "amount": 2.5]]
        }) == .invalidValue(field: "recurrence.amount"))
    }

    @Test func rejectsDuplicatesAndInvertedPauses() {
        var doc = document()
        var goals = doc["goals"] as! [[String: Any]]
        goals.append(goals[0]); doc["goals"] = goals
        #expect(decode(doc) == .duplicateID(UUID(uuidString: goals[0]["id"] as! String)!))

        var plans = document()
        var list = plans["dayPlans"] as! [[String: Any]]
        list.append(list[0]); plans["dayPlans"] = list
        #expect(decode(plans) == .duplicateDayPlan(list[0]["day"] as! String))

        #expect(decode(editing("categories") { $0["pauses"] = [["start": "2027-01-10", "end": "2026-01-01"]] }) == .invalidValue(field: "pause.end"))
    }
}

@Suite("Backup format name")
struct BackupFormatNameTests {
    @Test func newBackupsUseTheGoalsName() throws {
        let data = BackupCodec.encode(BackupDocument(state: GameState(), exportedAt: Date(timeIntervalSince1970: 0)))
        let object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        #expect(object["format"] as? String == "goals-backup")
    }

    @Test func backupsFromBeforeTheRenameStillImport() throws {
        let data = BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: Date(timeIntervalSince1970: 0)))
        var object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        object["format"] = "cem-backup"
        let legacy = try JSONSerialization.data(withJSONObject: object)
        #expect(normalized(try BackupCodec.decode(legacy).state) == normalized(SampleState.rich()))
    }
}

@Suite("Categories in backups")
struct CategoryBackupTests {
    func json(_ object: [String: Any]) -> Data { try! JSONSerialization.data(withJSONObject: object) }

    /// A format 1 file as the old app wrote it: fixed areas, area pauses.
    func formatOne() -> [String: Any] {
        [
            "format": "goals-backup", "version": 1, "exportedAt": 0,
            "goals": [[
                "id": "00000000-0000-0000-0000-000000000004", "area": "weight", "title": "Ganhar peso",
                "start": "2027-01-01", "end": "2027-06-30", "importance": 2, "kind": "targetValue",
                "initial": 68.4, "target": 74, "unit": "kg", "smoothsRecentValues": true,
                "recurrence": [["effectiveFrom": "2027-01-01", "period": "weekly", "target": "check", "amount": 1]],
                "pauses": [], "isPinned": false,
            ]],
            "missions": [[
                "id": "00000000-0000-0000-0000-000000000011", "area": "work", "title": "Relatório", "difficulty": "medium",
                "schedule": "once", "createdOn": "2027-01-04", "contribution": 0, "isPinned": false,
            ]],
            "logs": [[
                "id": "00000000-0000-0000-0000-000000000103", "timestamp": 0, "day": "2027-01-04", "area": "weight",
                "kind": "measurement", "refID": "00000000-0000-0000-0000-000000000004", "amount": 68.9,
                "difficulty": "easy", "contribution": 0,
            ]],
            "dayPlans": [],
            "areaPauses": [["area": "college", "start": "2027-01-01", "end": "2027-01-31"]],
        ]
    }

    @Test func formatOneBecomesSixCategoriesWithoutLosingAnything() throws {
        let decoded = try BackupCodec.decode(json(formatOne()))
        let state = decoded.state
        #expect(state.categories.map(\.name) == ["Faculdade", "Trabalho", "Academia", "Leitura", "Comida", "Peso"])
        #expect(state.categories.map(\.icon) == ["graduationcap", "briefcase", "dumbbell", "book", "fork.knife", "scalemass"])
        let weight = LegacyAreas.id(forKey: "weight")!
        #expect(state.goals.first?.category == weight && state.logs.first?.category == weight)
        #expect(state.missions.first?.category == LegacyAreas.id(forKey: "work"))
        #expect(state.category(LegacyAreas.id(forKey: "college")!)?.pauses == [DayRange(start: DayKey(year: 2027, month: 1, day: 1), end: DayKey(year: 2027, month: 1, day: 31))])
        guard case .targetValue(let spec) = state.goals.first?.kind else { Issue.record("kind"); return }
        #expect(spec.smoothsRecentValues && spec.checkInTitle == "Registrar peso")
        // It comes back in the current format.
        #expect(decoded.document.version == 2 && decoded.document.areaPauses == nil && decoded.document.categories?.count == 6)
        #expect(try BackupCodec.decode(BackupCodec.encode(decoded.document)).state == state)
    }

    @Test func formatOneRejectsUnknownAreas() {
        var doc = formatOne()
        var goals = doc["goals"] as! [[String: Any]]
        goals[0]["area"] = "music"; doc["goals"] = goals
        #expect(throws: BackupError.unknownCategory) { try BackupCodec.decode(json(doc)) }
    }

    @Test func formatTwoNeedsEveryCategoryItUses() throws {
        let data = BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: Date(timeIntervalSince1970: 0)))
        var object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        var goals = object["goals"] as! [[String: Any]]
        goals[0]["category"] = UUID().uuidString; object["goals"] = goals
        #expect(throws: BackupError.unknownCategory) { try BackupCodec.decode(json(object)) }
    }

    @Test func formatTwoRejectsRepeatedNames() throws {
        let data = BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: Date(timeIntervalSince1970: 0)))
        var object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        var categories = object["categories"] as! [[String: Any]]
        categories[1]["name"] = " faculdade "; object["categories"] = categories
        #expect(throws: BackupError.invalidValue(field: "category.name")) { try BackupCodec.decode(json(object)) }
    }

    @Test func unknownIconsAreKeptForTheAppToReplace() throws {
        var state = SampleState.rich()
        state.categories[0].icon = "not.a.symbol"
        let decoded = try BackupCodec.decode(BackupCodec.encode(BackupDocument(state: state, exportedAt: Date(timeIntervalSince1970: 0))))
        #expect(decoded.state.categories.first { $0.id == state.categories[0].id }?.icon == "not.a.symbol")
    }
}
