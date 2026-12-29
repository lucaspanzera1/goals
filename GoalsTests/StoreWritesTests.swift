import Engine
import Foundation
import Testing
@testable import Goals

@MainActor
@Suite("Store: daily writes")
struct StoreWritesTests {
    let day = DayKey(year: 2027, month: 3, day: 10)

    func makeStore() throws -> GameStore {
        GameStore(container: try Persistence.makeContainer(inMemory: true))
    }

    func goal(title: String = "Ler") -> Goal {
        Goal(area: .reading, title: title, start: DayKey(year: 2027, month: 1, day: 1), end: DayKey(year: 2027, month: 12, day: 31),
             kind: .recurring(Recurrence(RecurrenceRule(period: .daily, target: .quantity(15, unit: "páginas")), from: day), difficulty: .medium))
    }

    @Test func savingAGoalTwiceReplacesIt() throws {
        let store = try makeStore()
        var g = goal()
        try store.save(goal: g)
        g.title = "Ler mais"
        try store.save(goal: g)
        let state = try store.loadState()
        #expect(state.goals.count == 1)
        #expect(state.goals.first?.title == "Ler mais")
    }

    @Test func invalidGoalIsNotStored() throws {
        let store = try makeStore()
        var g = goal()
        g.importance = 9
        #expect(throws: (any Error).self) { try store.save(goal: g) }
        #expect(try store.loadState().goals.isEmpty)
    }

    @Test func logsAreInsertedAndDeletedOneByOne() throws {
        let store = try makeStore()
        let g = goal()
        try store.save(goal: g)
        let a = LogEntry(timestamp: Date(timeIntervalSince1970: 1), day: day, area: .reading, kind: .mission(g.id), amount: 10)
        let b = LogEntry(timestamp: Date(timeIntervalSince1970: 2), day: day, area: .reading, kind: .mission(g.id), amount: 5)
        try store.insert(log: a)
        try store.insert(log: b)
        try store.deleteLog(id: b.id)
        #expect(try store.loadState().logs.map(\.id) == [a.id])
    }

    @Test func onePlanPerDay() throws {
        let store = try makeStore()
        let ids = [UUID(), UUID()]
        try store.save(plan: DayPlan(day: day, missionIDs: ids))
        try store.save(plan: DayPlan(day: day, missionIDs: [ids[1]]))
        try store.save(plan: DayPlan(day: day.adding(days: 1), missionIDs: ids))
        let plans = try store.loadState().dayPlans.sorted { $0.day < $1.day }
        #expect(plans.map(\.missionIDs) == [[ids[1]], ids])
    }

    @Test func onlyItemsWithoutHistoryCanBeDeleted() throws {
        let store = try makeStore()
        let fresh = goal(title: "Nova")
        let used = goal(title: "Usada")
        try store.save(goal: fresh)
        try store.save(goal: used)
        try store.insert(log: LogEntry(timestamp: Date(), day: day, area: .reading, kind: .mission(used.id)))
        try store.deleteGoal(id: fresh.id)
        #expect(throws: StoreError.hasHistory) { try store.deleteGoal(id: used.id) }
        #expect(try store.loadState().goals.map(\.id) == [used.id])
    }
}
