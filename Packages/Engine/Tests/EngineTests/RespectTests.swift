import Foundation
import Testing
@testable import Engine

@Suite("Respect and levels")
struct RespectTests {
    let jan4 = F.day(2027, 1, 4)

    func respect(_ state: GameState, today: DayKey) -> [RespectEvent] {
        RespectLedger.events(in: state, completions: Completions.events(in: state), today: today)
    }

    @Test func missionRespectByDifficulty() {
        let g = F.recurring(.daily, .count(3), from: jan4, to: F.day(2027, 12, 31))
        let logs = [F.did(g.id, on: jan4, difficulty: .easy), F.did(g.id, on: jan4, difficulty: .medium, minute: 1), F.did(g.id, on: jan4, difficulty: .hard, minute: 2)]
        #expect(RespectLedger.total(respect(GameState(goals: [g], logs: logs), today: jan4)) == 10 + 20 + 35)
    }

    @Test func dayCompleteBonusNeedsEveryMainMission() {
        let a = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31))
        let b = F.recurring(.gym, .weekly, .count(3), from: jan4, to: F.day(2027, 12, 31))
        let plan = DayPlan(day: jan4, missionIDs: [a.id, b.id])
        let one = GameState(goals: [a, b], logs: [F.did(a.id, on: jan4)], dayPlans: [plan])
        #expect(!respect(one, today: jan4).contains { $0.kind == .dayComplete })
        var both = one
        both.logs.append(F.did(b.id, on: jan4, category: .gym)) // weekly: one time today counts for the day
        let events = respect(both, today: jan4)
        #expect(events.filter { $0.kind == .dayComplete }.map(\.points) == [15])
        #expect(RespectLedger.total(events) == 20 + 20 + 15)
    }

    @Test func noBonusWithZeroMainMissions() {
        let state = GameState(dayPlans: [DayPlan(day: jan4, missionIDs: [])])
        #expect(respect(state, today: jan4).isEmpty)
    }

    @Test func milestoneGivesHundredAndAllMilestonesCompleteTheGoal() {
        let a = Milestone(title: "Matrícula"), b = Milestone(title: "Entrega")
        let g = Goal(category: .college, title: "TCC", start: jan4, end: F.day(2027, 12, 31), kind: .milestones([a, b]))
        let first = GameState(goals: [g], logs: [F.milestone(g.id, a.id, on: jan4), F.milestone(g.id, a.id, on: jan4.adding(days: 1))])
        #expect(RespectLedger.total(respect(first, today: jan4.adding(days: 1))) == 100)
        var all = first
        all.logs.append(F.milestone(g.id, b.id, on: jan4.adding(days: 2)))
        #expect(RespectLedger.total(respect(all, today: jan4.adding(days: 2))) == 100 + 100 + 500)
    }

    @Test func cumulativeAndTargetValueCompletion() {
        let books = Goal(category: .reading, title: "Livros", start: jan4, end: F.day(2027, 12, 31), kind: .cumulative(total: 2, unit: "livros"))
        let state = GameState(goals: [books], logs: [F.increment(books.id, 1, on: jan4), F.increment(books.id, 1, on: F.day(2027, 3, 1))])
        #expect(RespectLedger.completionDay(of: books, in: state, today: F.day(2027, 3, 1)) == F.day(2027, 3, 1))

        let spec = TargetValueSpec(initial: 68, target: 72, unit: "kg", smoothsRecentValues: true)
        let weight = Goal(category: .weight, title: "Peso", start: jan4, end: F.day(2027, 12, 31), kind: .targetValue(spec))
        // One reading at 72 is averaged with 71 → 71.5, not yet; a week later the average is 72.
        let logs = [F.measured(weight.id, 71, on: F.day(2027, 5, 1)), F.measured(weight.id, 72, on: F.day(2027, 5, 3)), F.measured(weight.id, 72, on: F.day(2027, 5, 10))]
        #expect(RespectLedger.completionDay(of: weight, in: GameState(goals: [weight], logs: logs), today: F.day(2027, 5, 10)) == F.day(2027, 5, 10))
    }

    @Test func recurringCompletesAtDeadlineWithEightyPercent() {
        let g = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 1, 13)) // 10 days
        let eight = GameState(goals: [g], logs: (0..<8).map { F.did(g.id, on: jan4.adding(days: $0)) })
        #expect(RespectLedger.completionDay(of: g, in: eight, today: F.day(2027, 1, 13)) == nil) // deadline not over yet
        #expect(RespectLedger.completionDay(of: g, in: eight, today: F.day(2027, 1, 14)) == F.day(2027, 1, 14))
        #expect(respect(eight, today: F.day(2027, 1, 14)).contains { $0.kind == .goalCompleted && $0.points == 500 })

        let seven = GameState(goals: [g], logs: (0..<7).map { F.did(g.id, on: jan4.adding(days: $0)) })
        #expect(RespectLedger.completionDay(of: g, in: seven, today: F.day(2027, 2, 1)) == nil)
    }

    @Test func closingARecurringGoalEarlyArchivesWithoutBonus() {
        var g = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 1, 13))
        g.closure = .archived(on: F.day(2027, 1, 10))
        let state = GameState(goals: [g], logs: (0..<6).map { F.did(g.id, on: jan4.adding(days: $0)) }) // 6 of 6 active days
        #expect(RespectLedger.completionDay(of: g, in: state, today: F.day(2027, 2, 1)) == nil)
    }

    @Test func undoReturnsRespectAndCanLowerTheLevel() {
        let g = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31))
        let logs = (0..<5).map { F.did(g.id, on: jan4.adding(days: $0)) } // 5 × 20 = 100
        let today = jan4.adding(days: 4)
        let before = RespectLedger.total(respect(GameState(goals: [g], logs: logs), today: today))
        #expect(before == 100 && Levels.level(forRespect: before) == 2)
        let after = RespectLedger.total(respect(GameState(goals: [g], logs: Array(logs.dropLast())), today: today))
        #expect(after == 80 && Levels.level(forRespect: after) == 1)
    }

    @Test func levelThresholds() {
        #expect([0, 99, 100, 299, 300, 599, 600].map { Levels.level(forRespect: $0) } == [1, 1, 2, 2, 3, 3, 4])
        #expect(Levels.respectRequired(forLevel: 10) == 4500)
        #expect(Levels.level(forRespect: 4500) == 10 && Levels.level(forRespect: 4499) == 9)
        #expect(Levels.progressToNextLevel(respect: 200) == 0.5)
    }

    @Test func everyLevelHasATitle() {
        #expect(Levels.title(forLevel: 1) == "Arco emprestado")
        #expect(Levels.title(forLevel: 12) == "Nem precisou mirar")
        #expect(Levels.title(forLevel: 14) == "Nem precisou mirar 3")
        #expect(Set(Levels.titles).count == Levels.titles.count)
    }
}
