import Foundation
import Testing
@testable import Engine

@Suite("Day planner")
struct DayPlannerTests {
    let jan4 = F.day(2027, 1, 4) // Monday
    let dec31 = F.day(2027, 12, 31)
    let engine = GameEngine()

    @Test func atMostThreeMainAndTheRestAreExtras() {
        let areas: [CategoryID] = [.reading, .gym, .food, .work]
        let goals = areas.map { F.recurring($0, .daily, .check, from: jan4.adding(days: -3), to: dec31) }
        // Raise the work attribute so it is the one left out.
        let state = GameState(goals: goals, logs: [F.did(goals[3].id, on: jan4.adding(days: -1), category: .work)])
        let plan = engine.proposePlan(for: state, today: jan4)
        #expect(plan.main.count == 3)
        #expect(plan.extras == [goals[3].id])
    }

    @Test func pinnedFirstThenAtRiskThenLowestAttribute() {
        let saturday = F.day(2027, 1, 9)
        let pinned = F.recurring(.work, .monthly, .check, from: jan4, to: dec31, pinned: true)
        let weeklyLate = F.recurring(.gym, .weekly, .count(4), from: jan4, to: dec31)  // 0 of 4 on Saturday
        let daily = F.recurring(.reading, .daily, .check, from: jan4, to: dec31)
        let relaxed = F.recurring(.food, .monthly, .check, from: jan4, to: dec31)    // plenty of time
        let state = GameState(goals: [relaxed, daily, weeklyLate, pinned])
        let statuses = engine.missionStatuses(in: state, today: saturday)
        let weekly = statuses.first { $0.id == weeklyLate.id }!
        #expect(weekly.isAtRisk && weekly.risk == 2) // 4 times left, 2 days left
        #expect(!statuses.first { $0.id == relaxed.id }!.isAtRisk)
        #expect(statuses.first { $0.id == daily.id }!.isAtRisk)
        let plan = engine.proposePlan(for: state, today: saturday)
        #expect(plan.main == [pinned.id, weeklyLate.id, daily.id])
        #expect(plan.extras == [relaxed.id])
    }

    @Test func weeklyStartIsNotAtRiskAndLowestAttributeBreaksTies() {
        let gym = F.recurring(.gym, .weekly, .check, from: jan4.adding(days: -7), to: dec31)
        let food = F.recurring(.food, .weekly, .check, from: jan4.adding(days: -7), to: dec31)
        let logs = [F.did(food.id, on: jan4.adding(days: -3), category: .food), F.did(food.id, on: jan4.adding(days: -2), category: .food)]
        let state = GameState(goals: [food, gym], logs: logs)
        #expect(engine.missionStatuses(in: state, today: jan4).allSatisfy { !$0.isAtRisk })
        #expect(engine.proposePlan(for: state, today: jan4).main == [gym.id, food.id]) // gym attribute is lower
    }

    @Test func metWeeklyLeavesTheListUntilNextWeek() {
        let g = F.recurring(.gym, .weekly, .count(1), from: jan4, to: dec31)
        let state = GameState(goals: [g], logs: [F.did(g.id, on: jan4, category: .gym)])
        let sameDay = engine.missionStatuses(in: state, today: jan4)
        #expect(sameDay.count == 1 && sameDay[0].isMet && sameDay[0].isDoneToday) // still visible to undo
        #expect(engine.missionStatuses(in: state, today: jan4.adding(days: 1)).isEmpty)
        #expect(engine.missionStatuses(in: state, today: jan4.adding(days: 7)).count == 1)
    }

    @Test func quantityRiskUsesPace() {
        let g = F.recurring(.gym, .weekly, .quantity(140, unit: "min"), from: jan4, to: dec31)
        let state = GameState(goals: [g], logs: [F.did(g.id, on: jan4, category: .gym, amount: 20)])
        let wednesday = engine.missionStatuses(in: state, today: jan4.adding(days: 2))[0]
        #expect(!wednesday.isAtRisk) // needs 6/7 with 5/7 of the week left: 1.2
        let friday = engine.missionStatuses(in: state, today: jan4.adding(days: 4))[0]
        #expect(friday.isAtRisk)     // needs 6/7 with 3/7 left: 2.0
    }

    @Test func dailyStaysVisibleWhenDoneAndShowsPartialQuantity() {
        let g = F.recurring(.daily, .quantity(15, unit: "páginas"), from: jan4, to: dec31)
        let state = GameState(goals: [g], logs: [F.did(g.id, on: jan4, amount: 10)])
        let status = engine.missionStatuses(in: state, today: jan4)[0]
        #expect(status.done == 10 && status.target == 15 && status.unit == "páginas" && !status.isDoneToday)
    }

    @Test func unscheduledWeekdaysAndPausedAreasAreHidden() {
        let g = F.recurring(.gym, .weekdays([.monday]), .check, from: jan4, to: dec31)
        #expect(engine.missionStatuses(in: GameState(goals: [g]), today: jan4.adding(days: 1)).isEmpty)
        let paused = GameState(goals: [g], areaPauses: [.gym: [DayRange(start: jan4)]])
        #expect(engine.missionStatuses(in: paused, today: jan4).isEmpty)
    }

    @Test func oneOffIsAtRiskOnlyOnItsDueDay() {
        let m = Mission(category: .work, title: "Relatório", schedule: .once(due: jan4.adding(days: 3)), createdOn: jan4)
        let state = GameState(missions: [m])
        #expect(!engine.missionStatuses(in: state, today: jan4)[0].isAtRisk)
        #expect(engine.missionStatuses(in: state, today: jan4.adding(days: 3))[0].isAtRisk)
        let done = GameState(missions: [m], logs: [F.did(m.id, on: jan4, category: .work)])
        #expect(engine.missionStatuses(in: done, today: jan4.adding(days: 1)).isEmpty)
    }

    @Test func swapReplacesOrReorders() {
        let a = UUID(), b = UUID(), c = UUID(), d = UUID()
        let plan = DayPlan(day: jan4, missionIDs: [a, b, c])
        #expect(DayPlanner.swap(plan, replacing: b, with: d).missionIDs == [a, d, c])
        #expect(DayPlanner.swap(plan, replacing: a, with: c).missionIDs == [c, b, a])
        #expect(DayPlanner.swap(plan, replacing: d, with: a) == plan)
    }
}

@Suite("Game engine")
struct GameEngineTests {
    let jan4 = F.day(2027, 1, 4)
    let engine = GameEngine()

    @Test func undoIsRemovingTheLog() {
        let g = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31))
        let log = F.did(g.id, on: jan4)
        let done = engine.snapshot(of: GameState(goals: [g], logs: [log]), today: jan4)
        #expect(done.respect == 20 && done.attributes[.reading]?.value == 2)
        let undone = engine.snapshot(of: GameState(goals: [g], logs: []), today: jan4)
        #expect(undone.respect == 0 && undone.attributes[.reading] == .zero && undone.level == 1)
    }

    @Test func futureEntriesAreIgnored() {
        let g = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31))
        let state = GameState(goals: [g], logs: [F.did(g.id, on: jan4.adding(days: 1))])
        #expect(engine.snapshot(of: state, today: jan4).respect == 0)
    }

    @Test func emptyStateIsCalm() {
        let snapshot = engine.snapshot(of: GameState(), today: jan4)
        #expect(snapshot.respect == 0 && snapshot.level == 1)
        #expect(snapshot.attributes.isEmpty)
        #expect(engine.yearSummary(of: GameState(), year: 2027, today: jan4) == .noGoals)
        #expect(engine.proposePlan(for: GameState(), today: jan4) == ProposedPlan(main: [], extras: []))
    }

    @Test func shortWeekKeepsTheFullTargetForExplaining() throws {
        // Goal starts on Wednesday: 5 of 7 days → round(4 × 5/7) = 3.
        let wednesday = F.day(2027, 3, 10)
        let g = F.recurring(.gym, .weekly, .count(4), from: wednesday, to: F.day(2027, 12, 31))
        let status = try #require(DayPlanner.statuses(in: GameState(goals: [g]), today: wednesday).first)
        #expect(status.target == 3)
        #expect(status.fullTarget == 4)
        let next = try #require(DayPlanner.statuses(in: GameState(goals: [g]), today: F.day(2027, 3, 15)).first)
        #expect(next.target == 4 && next.fullTarget == 4)
    }
}
