import Foundation
import Testing
@testable import Engine

@Suite("Goal progress")
struct GoalProgressTests {
    let jan1 = F.day(2027, 1, 1)
    let dec31 = F.day(2027, 12, 31)

    func progress(_ goal: Goal, _ logs: [LogEntry], today: DayKey, scope: ProgressScope = .whole, pauses: [CategoryID: [DayRange]] = [:]) -> GoalProgress? {
        GoalProgressCalculator.progress(of: goal, in: GameState(goals: [goal], logs: logs, areaPauses: pauses), today: today, scope: scope)
    }

    @Test func cumulativeAddsIncrementsAndLinkedMissions() throws {
        let g = Goal(category: .reading, title: "12 livros", start: jan1, end: dec31, kind: .cumulative(total: 12, unit: "livros"))
        let logs = [F.increment(g.id, 3, on: jan1), F.did(UUID(), on: jan1, linkedGoal: g.id, contribution: 1)]
        #expect(try #require(progress(g, logs, today: jan1)).value == 4.0 / 12.0)
    }

    @Test func targetValueUpAndDown() throws {
        func goal(_ initial: Double, _ target: Double) -> Goal {
            Goal(category: .weight, title: "Peso", start: jan1, end: dec31, kind: .targetValue(TargetValueSpec(initial: initial, target: target, unit: "kg")))
        }
        let up = goal(60, 70)
        #expect(try #require(progress(up, [F.measured(up.id, 65, on: jan1)], today: jan1)).value == 0.5)
        #expect(try #require(progress(up, [], today: jan1)).value == 0)
        let down = goal(90, 80)
        #expect(try #require(progress(down, [F.measured(down.id, 85, on: jan1)], today: jan1)).value == 0.5)
        #expect(try #require(progress(down, [F.measured(down.id, 78, on: jan1)], today: jan1)).value == 1)
        #expect(try #require(progress(down, [F.measured(down.id, 92, on: jan1)], today: jan1)).value == 0)
    }

    @Test func targetEqualToInitialIsLeftOut() {
        let g = Goal(category: .weight, title: "Peso", start: jan1, end: dec31, kind: .targetValue(TargetValueSpec(initial: 70, target: 70, unit: "kg")))
        #expect(progress(g, [F.measured(g.id, 71, on: jan1)], today: jan1) == nil)
    }

    @Test func weightUsesSevenDayAverageOrLatest() {
        let spec = TargetValueSpec(initial: 68, target: 76, unit: "kg", smoothsRecentValues: true)
        let id = UUID()
        let logs = [F.measured(id, 70, on: F.day(2027, 1, 1)), F.measured(id, 71, on: F.day(2027, 1, 5)), F.measured(id, 72, on: F.day(2027, 1, 9))]
        #expect(GoalProgressCalculator.currentValue(of: id, spec: spec, logs: logs, asOf: F.day(2027, 1, 10)) == 71.5)
        #expect(GoalProgressCalculator.currentValue(of: id, spec: spec, logs: logs, asOf: F.day(2027, 1, 20)) == 72)
        #expect(GoalProgressCalculator.currentValue(of: id, spec: spec, logs: [], asOf: F.day(2027, 1, 20)) == nil)
    }

    @Test func milestonesUseWeights() throws {
        let a = Milestone(title: "Inscrição", weight: 1), b = Milestone(title: "Defesa", weight: 3)
        let g = Goal(category: .college, title: "TCC", start: jan1, end: dec31, kind: .milestones([a, b]))
        #expect(try #require(progress(g, [F.milestone(g.id, b.id, on: jan1)], today: jan1)).value == 0.75)
    }

    @Test func recurringReachesFullProgressAtEightyPercent() throws {
        let g = F.recurring(.daily, .check, from: jan1, to: F.day(2027, 1, 10))
        let eight = (0..<8).map { F.did(g.id, on: jan1.adding(days: $0)) }
        let p = try #require(progress(g, eight, today: F.day(2027, 1, 11)))
        #expect(abs(p.fulfillment! - 0.8) < 1e-9 && p.value == 1)
        let four = try #require(progress(g, Array(eight.prefix(4)), today: F.day(2027, 1, 11)))
        #expect(abs(four.value - 0.5) < 1e-9)
    }

    @Test func futurePeriodsCountZeroAndPaceComparesWithEightyPercentOfPassedPeriods() throws {
        let g = F.recurring(.daily, .check, from: jan1, to: F.day(2027, 1, 10))
        let today = F.day(2027, 1, 6) // 5 periods passed
        func p(_ days: Int) throws -> GoalProgress {
            try #require(progress(g, (0..<days).map { F.did(g.id, on: jan1.adding(days: $0)) }, today: today))
        }
        #expect(try p(5).fulfillment == 0.5)
        #expect(try p(5).expected == 0.5)
        #expect(try p(5).pace == .ahead)   // 5 of 5 passed
        #expect(try p(4).pace == .onTrack) // 4 of 5 = 80%
        #expect(try p(2).pace == .behind)
    }

    @Test func goalCreatedMidYearCountsFromItsStart() throws {
        let start = F.day(2027, 7, 1)
        let g = F.recurring(.daily, .check, from: start, to: dec31) // 184 days
        let june = [F.did(g.id, on: F.day(2027, 6, 30))]
        let half = (0..<92).map { F.did(g.id, on: start.adding(days: $0)) }
        let p = try #require(progress(g, june + half, today: F.day(2028, 1, 1), scope: .year(2027)))
        #expect(p.fulfillment == 0.5)
    }

    @Test func pausedDaysLeaveTheAverage() throws {
        let g = F.recurring(.daily, .check, from: jan1, to: F.day(2027, 1, 10))
        let pause = [CategoryID.reading: [DayRange(start: F.day(2027, 1, 3), end: F.day(2027, 1, 4))]]
        let logs = [1, 2, 5, 6, 7, 8, 9, 10].map { F.did(g.id, on: F.day(2027, 1, $0)) }
        #expect(try #require(progress(g, logs, today: F.day(2027, 1, 11), pauses: pause)).fulfillment == 1)
    }
}

@Suite("Year progress")
struct YearProgressTests {
    let jan1 = F.day(2027, 1, 1)

    @Test func noGoalsInvitesInsteadOfZero() {
        #expect(YearProgressCalculator.summary(of: GameState(), year: 2027, today: jan1) == .noGoals)
        var paused = F.recurring(.daily, .check, from: jan1, to: F.day(2027, 12, 31))
        paused.pauses = [DayRange(start: jan1)]
        #expect(YearProgressCalculator.summary(of: GameState(goals: [paused]), year: 2027, today: jan1) == .noGoals)
        let pausedCategory = F.recurring(.college, .daily, .check, from: jan1, to: F.day(2027, 12, 31))
        let state = GameState(goals: [pausedCategory], areaPauses: [.college: [DayRange(start: jan1)]])
        #expect(YearProgressCalculator.summary(of: state, year: 2027, today: jan1) == .noGoals)
    }

    @Test func weightedByImportanceWithOneDecimal() {
        let a = Goal(category: .reading, title: "A", start: jan1, end: F.day(2027, 12, 31), importance: 2, kind: .cumulative(total: 3, unit: "x"))
        let b = Goal(category: .work, title: "B", start: jan1, end: F.day(2027, 12, 31), importance: 1, kind: .cumulative(total: 3, unit: "x"))
        let state = GameState(goals: [a, b], logs: [F.increment(a.id, 1, on: jan1)])
        guard case .progress(let year) = YearProgressCalculator.summary(of: state, year: 2027, today: jan1) else {
            Issue.record("expected progress"); return
        }
        #expect(year.percent == 22.2) // (2 × 1/3) / 3
    }

    @Test func recurringGoalsSplitAcrossTheNewYear() {
        // Week of Mon 2026-12-28 to Sun 2027-01-03 belongs 4 days to 2026 and 3 to 2027.
        // Started on Dec 28, the goal warms up in 2026 and counts only in 2027.
        let g = F.recurring(.gym, .weekly, .count(4), from: F.day(2026, 12, 28), to: F.day(2027, 1, 10))
        let logs = [F.did(g.id, on: F.day(2026, 12, 29)), F.did(g.id, on: F.day(2026, 12, 30)), F.did(g.id, on: F.day(2027, 1, 2))]
        let state = GameState(goals: [g], logs: logs)
        let today = F.day(2027, 1, 11)
        #expect(YearProgressCalculator.summary(of: state, year: 2026, today: F.day(2026, 12, 30)) == .warmUp(year: 2027, daysLeft: 2))
        guard case .progress(let y2027) = YearProgressCalculator.summary(of: state, year: 2027, today: today)
        else { Issue.record("expected progress"); return }
        // 2027: 1 of 2 in the 3-day slot (weight 3/7) and 0 of 4 next week → 0.15 → 0.1875
        #expect(y2027.percent == 18.8)
    }

    @Test func otherKindsCountOnlyInTheYearOfTheirDeadline() {
        let g = Goal(category: .reading, title: "Livros", start: F.day(2026, 6, 1), end: F.day(2027, 6, 30), kind: .cumulative(total: 10, unit: "livros"))
        let state = GameState(goals: [g], logs: [F.increment(g.id, 5, on: F.day(2026, 8, 1))])
        #expect(YearProgressCalculator.summary(of: state, year: 2026, today: F.day(2026, 12, 29)) == .noGoals)
        guard case .progress(let y) = YearProgressCalculator.summary(of: state, year: 2027, today: F.day(2027, 1, 1)) else {
            Issue.record("expected progress"); return
        }
        #expect(y.percent == 50)
    }
}
