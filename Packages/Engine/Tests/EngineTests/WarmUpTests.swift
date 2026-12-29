import Foundation
import Testing
@testable import Engine

@Suite("Warm-up: recurring goals started in the last days of the year")
struct WarmUpTests {
    let engine = GameEngine()
    let dec29 = F.day(2026, 12, 29)

    func daily(from start: DayKey, to end: DayKey = F.day(2027, 12, 31), category: CategoryID = .reading) -> Goal {
        F.recurring(category, .daily, .check, from: start, to: end)
    }

    @Test func warmUpOnlyForRecurringGoalsStartedInTheWindowAndEndingLater() {
        #expect(daily(from: dec29).isWarmingUp())
        #expect(daily(from: F.day(2026, 12, 2)).isWarmingUp())          // 29 days before Dec 31
        #expect(!daily(from: F.day(2026, 12, 1)).isWarmingUp())         // 30 days: outside the window
        #expect(!daily(from: dec29, to: F.day(2026, 12, 31)).isWarmingUp()) // ends the same year
        let books = Goal(category: .reading, title: "Livros", start: dec29, end: F.day(2027, 12, 31), kind: .cumulative(total: 12, unit: "livros"))
        #expect(!books.isWarmingUp())
    }

    @Test func homeShowsWarmUpWithDaysLeftWhileEntriesStillGiveRespect() {
        let g = daily(from: dec29)
        let state = GameState(goals: [g], logs: [F.did(g.id, on: dec29)])
        #expect(engine.yearSummary(of: state, year: 2026, today: dec29) == .warmUp(year: 2027, daysLeft: 3))
        #expect(engine.yearSummary(of: state, year: 2026, today: F.day(2026, 12, 31)) == .warmUp(year: 2027, daysLeft: 1))
        #expect(engine.progress(of: g, in: state, today: dec29, scope: .year(2026)) == nil)
        let snapshot = engine.snapshot(of: state, today: dec29)
        #expect(snapshot.respect == 20)
        #expect((snapshot.attributes[.reading]?.value ?? 0) > 0)
    }

    @Test func countsFromJanuaryFirstWithoutTheDecemberDays() {
        let g = daily(from: dec29)
        let logs = [F.did(g.id, on: dec29), F.did(g.id, on: F.day(2026, 12, 30)), F.did(g.id, on: F.day(2027, 1, 1))]
        let state = GameState(goals: [g], logs: logs)
        guard case .progress(let y) = engine.yearSummary(of: state, year: 2027, today: F.day(2027, 1, 1)) else {
            Issue.record("expected progress on Jan 1"); return
        }
        // 1 of 365 days of 2027 done; the December entries do not count.
        #expect(y.percent == YearProgressCalculator.percent(min(1, (1.0 / 365) / 0.8)))
    }

    @Test func dayChangingAtThreeKeepsWarmUpUntilThreeOnJanuaryFirst() {
        let calendar = DayCalendar(timeZone: TimeZone(identifier: "America/Sao_Paulo")!, dayStartHour: 3)
        var c = Calendar(identifier: .gregorian)
        c.timeZone = calendar.timeZone
        let beforeThree = c.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 2, minute: 59))!
        let atThree = c.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 3))!
        let state = GameState(goals: [daily(from: dec29)])
        let night = calendar.dayKey(for: beforeThree)
        #expect(night == F.day(2026, 12, 31))
        #expect(engine.yearSummary(of: state, year: night.year, today: night) == .warmUp(year: 2027, daysLeft: 1))
        let morning = calendar.dayKey(for: atThree)
        #expect(morning == F.day(2027, 1, 1))
        guard case .progress = engine.yearSummary(of: state, year: morning.year, today: morning) else {
            Issue.record("expected progress at 03:00 on Jan 1"); return
        }
    }

    @Test func anyGoalCountingThisYearShowsThePercentageInstead() {
        let warming = daily(from: dec29)
        let counting = daily(from: F.day(2026, 6, 1), category: .gym)
        let state = GameState(goals: [warming, counting])
        guard case .progress(let y) = engine.yearSummary(of: state, year: 2026, today: dec29) else {
            Issue.record("expected progress"); return
        }
        #expect(y.goals.map(\.goalID) == [counting.id])
    }

    @Test func removedOrPausedWarmUpGoalsDoNotTriggerWarmUp() {
        var removed = daily(from: dec29)
        removed.closure = .removedFromYear(on: dec29)
        #expect(engine.yearSummary(of: GameState(goals: [removed]), year: 2026, today: dec29) == .noGoals)
        let paused = daily(from: dec29, category: .college)
        let state = GameState(goals: [paused], areaPauses: [.college: [DayRange(start: dec29)]])
        #expect(engine.yearSummary(of: state, year: 2026, today: dec29) == .noGoals)
    }
}
