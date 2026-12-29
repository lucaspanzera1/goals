import Foundation
import Testing
@testable import Engine

@Suite("Closing goals early")
struct ClosureTests {
    let jan1 = F.day(2027, 1, 1)
    let dec31 = F.day(2027, 12, 31)
    let engine = GameEngine()

    func percent(_ state: GameState, today: DayKey) -> Double? {
        if case .progress(let y) = engine.yearSummary(of: state, year: 2027, today: today) { return y.percent }
        return nil
    }

    @Test func archivingADailyGoalAfterThreePerfectDaysDoesNotRaiseTheYear() throws {
        let open = F.recurring(.daily, .check, from: jan1, to: dec31)
        let logs = (0..<3).map { F.did(open.id, on: jan1.adding(days: $0)) }
        var archived = open
        archived.closure = .archived(on: F.day(2027, 1, 4))
        for today in [F.day(2027, 1, 4), F.day(2027, 2, 1), F.day(2028, 1, 1)] {
            let before = try #require(percent(GameState(goals: [open], logs: logs), today: today))
            let after = try #require(percent(GameState(goals: [archived], logs: logs), today: today))
            #expect(after <= before)
            #expect(after == before) // same periods planned, the ones after archiving are worth 0
        }
    }

    @Test func archivedProgressIsFrozen() throws {
        var g = Goal(category: .reading, title: "Livros", start: jan1, end: dec31, kind: .cumulative(total: 10, unit: "livros"))
        g.closure = .archived(on: F.day(2027, 3, 1))
        let logs = [F.increment(g.id, 4, on: F.day(2027, 2, 1)), F.increment(g.id, 6, on: F.day(2027, 4, 1))]
        #expect(try #require(percent(GameState(goals: [g], logs: logs), today: F.day(2027, 5, 1))) == 40)
    }

    @Test func archivedRecurringStopsGeneratingMissions() {
        var g = F.recurring(.daily, .check, from: jan1, to: dec31)
        g.closure = .archived(on: F.day(2027, 1, 4))
        #expect(engine.missionStatuses(in: GameState(goals: [g]), today: F.day(2027, 1, 3)).count == 1)
        #expect(engine.missionStatuses(in: GameState(goals: [g]), today: F.day(2027, 1, 4)).isEmpty)
        #expect(g.status(on: F.day(2027, 1, 4)) == .archived)
    }

    @Test func removedFromYearLeavesProgressAndWeightButKeepsRespectAndAttributes() throws {
        var removed = F.recurring(.gym, .daily, .check, from: jan1, to: dec31, importance: 3)
        let kept = Goal(category: .reading, title: "Livros", start: jan1, end: dec31, importance: 1, kind: .cumulative(total: 2, unit: "livros"))
        let logs = [F.did(removed.id, on: jan1, category: .gym), F.increment(kept.id, 2, on: jan1)]
        let today = F.day(2027, 1, 2)
        let withBoth = GameState(goals: [removed, kept], logs: logs)
        removed.closure = .removedFromYear(on: today)
        let withRemoved = GameState(goals: [removed, kept], logs: logs)
        #expect(try #require(percent(withRemoved, today: today)) == 100)
        #expect(try #require(percent(withBoth, today: today)) < 100)
        #expect(removed.status(on: today) == .removedFromYear)

        let before = engine.snapshot(of: withBoth, today: today)
        let after = engine.snapshot(of: withRemoved, today: today)
        #expect(after.attributes[.gym] == before.attributes[.gym])
        #expect(after.respect == before.respect)

        let onlyRemoved = GameState(goals: [removed], logs: logs)
        #expect(engine.yearSummary(of: onlyRemoved, year: 2027, today: today) == .noGoals)
    }

    @Test func neitherClosureGivesTheCompletionBonus() {
        var recurring = F.recurring(.daily, .check, from: jan1, to: F.day(2027, 1, 10))
        let perfect = (0..<10).map { F.did(recurring.id, on: jan1.adding(days: $0)) }
        let after = F.day(2027, 2, 1)
        #expect(RespectLedger.completionDay(of: recurring, in: GameState(goals: [recurring], logs: perfect), today: after) != nil)
        for closure in [GoalClosure.archived(on: F.day(2027, 1, 10)), .removedFromYear(on: F.day(2027, 1, 10))] {
            recurring.closure = closure
            #expect(RespectLedger.completionDay(of: recurring, in: GameState(goals: [recurring], logs: perfect), today: after) == nil)
        }

        var books = Goal(category: .reading, title: "Livros", start: jan1, end: dec31, kind: .cumulative(total: 2, unit: "livros"))
        books.closure = .removedFromYear(on: F.day(2027, 3, 1))
        let late = [F.increment(books.id, 2, on: F.day(2027, 4, 1))]
        #expect(RespectLedger.completionDay(of: books, in: GameState(goals: [books], logs: late), today: dec31) == nil)
        // Completed before closing: the bonus earned then is kept.
        let early = [F.increment(books.id, 2, on: F.day(2027, 2, 1))]
        #expect(RespectLedger.completionDay(of: books, in: GameState(goals: [books], logs: early), today: dec31) == F.day(2027, 2, 1))
    }

    @Test func closingCanBeUndone() throws {
        var g = F.recurring(.daily, .check, from: jan1, to: dec31)
        let logs = (0..<3).map { F.did(g.id, on: jan1.adding(days: $0)) }
        let today = F.day(2027, 1, 4)
        let original = try #require(percent(GameState(goals: [g], logs: logs), today: today))
        g.closure = .removedFromYear(on: today)
        #expect(percent(GameState(goals: [g], logs: logs), today: today) == nil)
        g.closure = nil
        #expect(try #require(percent(GameState(goals: [g], logs: logs), today: today)) == original)
    }
}

@Suite("Day complete bonus")
struct DayCompleteTests {
    let jan4 = F.day(2027, 1, 4)

    func dayBonuses(_ state: GameState, today: DayKey) -> [RespectEvent] {
        RespectLedger.events(in: state, completions: Completions.events(in: state), today: today).filter { $0.kind == .dayComplete }
    }

    @Test func requiresARecordMadeThatDay() {
        let weekly = F.recurring(.gym, .weekly, .count(1), from: jan4, to: F.day(2027, 12, 31))
        let tuesday = jan4.adding(days: 1)
        let metOnMonday = GameState(goals: [weekly], logs: [F.did(weekly.id, on: jan4, category: .gym)],
                                    dayPlans: [DayPlan(day: tuesday, missionIDs: [weekly.id])])
        #expect(dayBonuses(metOnMonday, today: tuesday).isEmpty)
        var loggedTuesday = metOnMonday
        loggedTuesday.logs.append(F.did(weekly.id, on: tuesday, category: .gym))
        #expect(dayBonuses(loggedTuesday, today: tuesday).count == 1)
    }

    @Test func countsOncePerDay() {
        let a = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31))
        let state = GameState(goals: [a], logs: [F.did(a.id, on: jan4)],
                              dayPlans: [DayPlan(day: jan4, missionIDs: [a.id]), DayPlan(day: jan4, missionIDs: [a.id])])
        #expect(dayBonuses(state, today: jan4).map(\.points) == [15])
    }
}
