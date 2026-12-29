import Foundation
import Testing
@testable import Engine

@Suite("Categories")
struct CategoryTests {
    let today = F.day(2027, 3, 10)

    func category(_ name: String, order: Int = 0, archivedOn: DayKey? = nil) -> GoalCategory {
        GoalCategory(name: name, icon: "book", order: order, archivedOn: archivedOn)
    }

    @Test func namesAreShortAndUnique() {
        let reading = category("Leitura")
        #expect(CategoryRules.problems(saving: category("  "), among: [], today: today) == [.emptyName])
        #expect(CategoryRules.problems(saving: category(String(repeating: "a", count: 21)), among: [], today: today) == [.nameTooLong])
        #expect(CategoryRules.problems(saving: category(String(repeating: "a", count: 20)), among: [], today: today).isEmpty)
        #expect(CategoryRules.problems(saving: category(" leitúra "), among: [reading], today: today) == [.duplicateName])
        // Renaming a category to its own name is fine.
        var renamed = reading; renamed.name = "LEITURA"
        #expect(CategoryRules.problems(saving: renamed, among: [reading], today: today).isEmpty)
    }

    @Test func atMostTwelveNotArchived() {
        let twelve = (0..<12).map { category("C\($0)", order: $0) }
        #expect(CategoryRules.problems(saving: category("Nova"), among: twelve, today: today) == [.tooManyActive])
        var withArchived = twelve; withArchived[0].archivedOn = F.day(2027, 1, 1)
        #expect(CategoryRules.problems(saving: category("Nova"), among: withArchived, today: today).isEmpty)
        // An archived one can be saved even when twelve are open.
        #expect(CategoryRules.problems(saving: category("Velha", archivedOn: F.day(2027, 1, 1)), among: twelve, today: today).isEmpty)
    }

    @Test func statusFollowsPausesAndArchiving() {
        var c = category("Faculdade")
        #expect(c.status(on: today) == .active)
        c.pauses = [DayRange(start: F.day(2027, 3, 1))]
        #expect(c.status(on: today) == .paused)
        c.archivedOn = today
        #expect(c.status(on: today) == .archived)
        #expect(c.status(on: today.adding(days: -1)) == .paused)
    }

    @Test func archivingNeedsNoActiveGoalOrMission() {
        let goal = F.recurring(.reading, .daily, .check, from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        var state = GameState(goals: [goal])
        #expect(!CategoryRules.canArchive(.reading, in: state, today: today))
        state.goals[0].closure = .archived(on: today)
        #expect(CategoryRules.canArchive(.reading, in: state, today: today))
        // A finished one-off mission does not block; an open one does.
        let once = Mission(category: .reading, title: "Uma vez", schedule: .once(due: nil), createdOn: F.day(2027, 1, 1))
        state.missions = [once]
        #expect(!CategoryRules.canArchive(.reading, in: state, today: today))
        state.logs = [F.did(once.id, on: F.day(2027, 2, 1))]
        #expect(CategoryRules.canArchive(.reading, in: state, today: today))
    }

    @Test func deletingNeedsNoHistoryAtAll() {
        let goal = F.recurring(.reading, .daily, .check, from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        #expect(CategoryRules.canDelete(.gym, in: GameState(goals: [goal])))
        #expect(!CategoryRules.canDelete(.reading, in: GameState(goals: [goal])))
        #expect(!CategoryRules.canDelete(.reading, in: GameState(logs: [F.did(goal.id, on: today)])))
    }

    @Test func rulesNeverReadTheName() {
        let goal = F.recurring(.weight, .daily, .check, from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        let logs = (0..<10).map { F.did(goal.id, on: F.day(2027, 1, 1).adding(days: $0), category: .weight) }
        let named = { (name: String) in
            GameState(goals: [goal], logs: logs, categories: [GoalCategory(id: .weight, name: name, icon: "scalemass", order: 0)])
        }
        let engine = GameEngine()
        #expect(engine.snapshot(of: named("Peso"), today: today) == engine.snapshot(of: named("Qualquer"), today: today))
        #expect(engine.yearSummary(of: named("Peso"), year: 2027, today: today) == engine.yearSummary(of: named("Qualquer"), year: 2027, today: today))
    }
}
