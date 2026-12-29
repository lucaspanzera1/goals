import Engine
import Foundation
import Testing
@testable import Goals

@Suite("Mission form")
struct MissionDraftTests {
    let today = DayKey(year: 2027, month: 3, day: 10)

    @Test func oneOffWithDueDay() throws {
        var draft = MissionDraft(category: .work, today: today)
        #expect(draft.problems(linkedGoal: nil) == ["Dê um nome à missão."])
        draft.title = "Entregar relatório"
        draft.hasDue = true
        draft.due = today.adding(days: 2)
        let mission = try #require(draft.makeMission(linkedGoal: nil, today: today))
        #expect(mission.schedule == .once(due: today.adding(days: 2)))
        #expect(mission.createdOn == today && mission.contribution == 0)
    }

    @Test func linkedToACumulativeGoalAddsPerTime() throws {
        let goal = Goal(category: .reading, title: "12 livros", start: today, end: today.endOfYear, kind: .cumulative(total: 12, unit: "livros"))
        var draft = MissionDraft(category: .college, today: today, goal: goal)
        #expect(draft.category == .reading)
        draft.title = "Terminar um livro"
        draft.contributionText = ""
        #expect(draft.problems(linkedGoal: goal) == ["Informe quanto cada vez soma à meta."])
        draft.contributionText = "1"
        let mission = try #require(draft.makeMission(linkedGoal: goal, today: today))
        #expect(mission.goalID == goal.id && mission.contribution == 1)
    }

    @Test func editingKeepsIdCreationDayAndHistory() throws {
        var draft = MissionDraft(category: .gym, today: today)
        draft.title = "Alongar"
        draft.when = .weekly
        draft.target = .count
        draft.count = 2
        let original = try #require(draft.makeMission(linkedGoal: nil, today: today))
        var edit = MissionDraft(mission: original, today: today.adding(days: 3))
        #expect(edit.when == .weekly && edit.count == 2)
        edit.count = 3
        let edited = try #require(edit.makeMission(existing: original, linkedGoal: nil, today: today.adding(days: 3)))
        #expect(edited.id == original.id && edited.createdOn == today)
        guard case .recurring(let recurrence) = edited.schedule else { Issue.record("schedule"); return }
        #expect(recurrence.rule(on: today.adding(days: 3))?.target == .count(2))
        #expect(recurrence.rule(on: today.endOfWeek.adding(days: 1))?.target == .count(3))
    }

    @Test func summaries() {
        #expect(GoalSummary.rule(RecurrenceRule(period: .daily, target: .quantity(15, unit: "páginas"))) == "Todo dia · 15 páginas")
        #expect(GoalSummary.rule(RecurrenceRule(period: .weekly, target: .count(4))) == "Toda semana · 4x")
        #expect(GoalSummary.rule(RecurrenceRule(period: .weekdays([.friday, .monday]), target: .check)) == "SEG SEX")
    }
}
