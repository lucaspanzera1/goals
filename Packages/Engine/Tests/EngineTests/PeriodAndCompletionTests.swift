import Foundation
import Testing
@testable import Engine

@Suite("Periods")
struct PeriodTests {
    func recurrence(_ period: PeriodKind, _ target: RecurringTarget, from: DayKey) -> Recurrence {
        Recurrence(RecurrenceRule(period: period, target: target), from: from)
    }

    @Test func dailyHasOneSlotPerDay() {
        let r = recurrence(.daily, .check, from: F.day(2027, 1, 1))
        let slots = Periods.slots(for: r, in: F.day(2027, 1, 1)...F.day(2027, 1, 31))
        #expect(slots.count == 31)
        #expect(slots.allSatisfy { $0.target == 1 && $0.weight == 1 })
    }

    @Test func specificWeekdaysOnlyScheduleThoseDays() {
        let r = recurrence(.weekdays([.monday, .thursday]), .check, from: F.day(2027, 1, 1))
        let slots = Periods.slots(for: r, in: F.day(2027, 1, 1)...F.day(2027, 1, 31))
        #expect(slots.count == 8) // Jan 2027: 4 Mondays + 4 Thursdays
        #expect(slots.allSatisfy { [.monday, .thursday].contains($0.window.lowerBound.weekday) })
        #expect(Periods.fullPeriod(containing: F.day(2027, 1, 5), for: .weekdays([.monday])) == nil)
    }

    @Test func partialFirstWeekHasProportionalTargetWithMinimumOne() {
        // Goal starts Friday 2027-01-01: first week has 3 of 7 days.
        let count = recurrence(.weekly, .count(4), from: F.day(2027, 1, 1))
        let first = Periods.slots(for: count, in: F.day(2027, 1, 1)...F.day(2027, 1, 31))[0]
        #expect(first.window == F.day(2027, 1, 1)...F.day(2027, 1, 3))
        #expect(first.target == 2) // round(4 * 3/7 = 1.71)
        let once = recurrence(.weekly, .check, from: F.day(2027, 1, 1))
        #expect(Periods.slots(for: once, in: F.day(2027, 1, 3)...F.day(2027, 1, 31))[0].target == 1) // 1/7 → min 1
        let qty = recurrence(.weekly, .quantity(70, unit: "min"), from: F.day(2027, 1, 1))
        #expect(Periods.slots(for: qty, in: F.day(2027, 1, 1)...F.day(2027, 1, 31))[0].target == 30)
    }

    @Test func cutMonthKeepsTheFullTargetAndIsOptional() {
        let r = recurrence(.monthly, .count(2), from: F.day(2027, 1, 1))
        let slots = Periods.slots(for: r, in: F.day(2027, 1, 1)...F.day(2027, 2, 14))
        #expect(slots.count == 2)
        #expect(!slots[0].isOptional && slots[0].target == 2)
        #expect(slots[1].isOptional && slots[1].target == 2) // ends mid-month: no proportion
        let money = recurrence(.monthly, .quantity(300, unit: "R$"), from: F.day(2027, 1, 15))
        let start = Periods.slots(for: money, in: F.day(2027, 1, 15)...F.day(2027, 2, 28))
        #expect(start[0].isOptional && start[0].target == 300) // starts mid-month: full target too
        #expect(!start[1].isOptional)
        // Weeks stay proportional.
        let week = recurrence(.weekly, .count(4), from: F.day(2027, 1, 1))
        let w = Periods.slots(for: week, in: F.day(2027, 1, 1)...F.day(2027, 1, 31))
        #expect(!w[0].isOptional && w[0].target == 2)
    }

    @Test func cutMonthEntersTheHundredPercentOnlyIfMet() {
        // Every month, 2 times, from 15 January to 31 March: January is cut.
        let goal = F.recurring(.monthly, .count(2), from: F.day(2027, 1, 15), to: F.day(2027, 3, 31))
        let feb = [F.did(goal.id, on: F.day(2027, 2, 3)), F.did(goal.id, on: F.day(2027, 2, 10))]
        let today = F.day(2027, 3, 31)
        // January missed: it does not count against. February full, March empty.
        let missed = GoalProgressCalculator.recurringFulfillment(of: goal, in: GameState(goals: [goal], logs: feb), range: goal.start...goal.end, today: today)
        #expect(missed?.fulfillment == 0.5)
        // January met (twice in the 17 days): it enters as a whole month.
        let jan = [F.did(goal.id, on: F.day(2027, 1, 20)), F.did(goal.id, on: F.day(2027, 1, 25))]
        let met = GoalProgressCalculator.recurringFulfillment(of: goal, in: GameState(goals: [goal], logs: jan + feb), range: goal.start...goal.end, today: today)
        #expect(abs((met?.fulfillment ?? 0) - 2.0 / 3.0) < 1e-9)
        // Once in January is not enough: still left out.
        let once = GoalProgressCalculator.recurringFulfillment(of: goal, in: GameState(goals: [goal], logs: [jan[0]] + feb), range: goal.start...goal.end, today: today)
        #expect(once?.fulfillment == 0.5)
    }

    @Test func cutMonthMissionShowsTheFullTargetAndIsNotAtRisk() {
        let goal = F.recurring(.monthly, .count(4), from: F.day(2027, 1, 28), to: F.day(2027, 12, 31))
        let status = GameEngine().missionStatuses(in: GameState(goals: [goal]), today: F.day(2027, 1, 30))
        #expect(status.first?.target == 4 && status.first?.fullTarget == 4)
        #expect(status.first?.isOptionalPeriod == true && status.first?.isAtRisk == false)
    }

    @Test func pausedDaysLeaveTheCount() {
        let r = recurrence(.weekly, .count(7), from: F.day(2027, 1, 4))
        let paused = DayRange(start: F.day(2027, 1, 11), end: F.day(2027, 1, 17)) // whole 2nd week
        let half = DayRange(start: F.day(2027, 1, 18), end: F.day(2027, 1, 21))   // Mon–Thu of 3rd week
        let slots = Periods.slots(for: r, in: F.day(2027, 1, 4)...F.day(2027, 1, 24)) { [paused, half].covers($0) }
        #expect(slots.count == 2)
        #expect(slots[1].activeDays == 3 && slots[1].target == 3)
    }
}

@Suite("Mission completions")
struct CompletionTests {
    let jan4 = F.day(2027, 1, 4) // Monday

    func completions(_ goals: [Goal], _ logs: [LogEntry], missions: [Mission] = []) -> [CompletionEvent] {
        Completions.events(in: GameState(goals: goals, missions: missions, logs: logs))
    }

    @Test func dailyCheckCountsOncePerDay() {
        let g = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31))
        let logs = [F.did(g.id, on: jan4), F.did(g.id, on: jan4, minute: 5), F.did(g.id, on: jan4.adding(days: 1))]
        #expect(completions([g], logs).count == 2)
    }

    @Test func weeklyCountStopsAtTargetAndOverflowStaysInHistory() {
        let g = F.recurring(.gym, .weekly, .count(4), from: jan4, to: F.day(2027, 12, 31))
        let logs = (0..<6).map { F.did(g.id, on: jan4.adding(days: $0), category: .gym) }
        let events = completions([g], logs)
        #expect(events.count == 4)
        #expect(events.map(\.day) == (0..<4).map { jan4.adding(days: $0) })
        // Next week starts from zero, without debt.
        let nextWeek = logs + [F.did(g.id, on: jan4.adding(days: 7), category: .gym)]
        #expect(completions([g], nextWeek).count == 5)
    }

    @Test func partialQuantityCountsOnlyWhenTargetIsReached() {
        let g = F.recurring(.daily, .quantity(15, unit: "páginas"), from: jan4, to: F.day(2027, 12, 31))
        let partial = [F.did(g.id, on: jan4, amount: 10)]
        #expect(completions([g], partial).isEmpty)
        let completed = partial + [F.did(g.id, on: jan4, amount: 5, minute: 30)]
        #expect(completions([g], completed).count == 1)
        let above = completed + [F.did(g.id, on: jan4, amount: 20, minute: 60)]
        #expect(completions([g], above).count == 1)
        let oneShotAbove = [F.did(g.id, on: jan4.adding(days: 1), amount: 40)]
        #expect(completions([g], oneShotAbove).count == 1)
    }

    @Test func monthlyTarget() {
        let g = F.recurring(.monthly, .count(1), from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        let logs = [F.did(g.id, on: F.day(2027, 1, 20)), F.did(g.id, on: F.day(2027, 1, 28)), F.did(g.id, on: F.day(2027, 2, 2))]
        #expect(completions([g], logs).count == 2)
    }

    @Test func specificWeekdaysIgnoreUnscheduledDays() {
        let g = F.recurring(.gym, .weekdays([.monday, .thursday]), .check, from: jan4, to: F.day(2027, 12, 31))
        let logs = [F.did(g.id, on: jan4), F.did(g.id, on: jan4.adding(days: 1)), F.did(g.id, on: jan4.adding(days: 3))]
        #expect(completions([g], logs).map(\.day) == [jan4, jan4.adding(days: 3)])
    }

    @Test func targetChangeMidPeriodAppliesNextPeriod() {
        var g = F.recurring(.gym, .weekly, .count(4), from: jan4, to: F.day(2027, 12, 31))
        guard case .recurring(var r, let d) = g.kind else { return }
        r.change(to: RecurrenceRule(period: .weekly, target: .count(2)), on: jan4.adding(days: 2))
        g.kind = .recurring(r, difficulty: d)
        let thisWeek = (0..<4).map { F.did(g.id, on: jan4.adding(days: $0)) }
        let nextWeek = (7..<11).map { F.did(g.id, on: jan4.adding(days: $0)) }
        let events = completions([g], thisWeek + nextWeek)
        #expect(events.filter { $0.day < jan4.adding(days: 7) }.count == 4)
        #expect(events.filter { $0.day >= jan4.adding(days: 7) }.count == 2)
    }

    @Test func logsOutsideTheGoalRangeDoNotCount() {
        let g = F.recurring(.daily, .check, from: F.day(2027, 7, 1), to: F.day(2027, 12, 31))
        #expect(completions([g], [F.did(g.id, on: F.day(2027, 6, 30))]).isEmpty)
    }

    @Test func oneOffMissionCountsOnce() {
        let m = Mission(category: .work, title: "Entregar relatório", difficulty: .hard, schedule: .once(due: F.day(2027, 2, 1)), createdOn: jan4)
        let logs = [F.did(m.id, on: jan4, category: .work, difficulty: .hard), F.did(m.id, on: jan4.adding(days: 1), category: .work)]
        let events = completions([], logs, missions: [m])
        #expect(events.count == 1 && events[0].difficulty == .hard)
    }

    @Test func measurementGainsAtMostOncePerDayWhateverTheValue() {
        let goalID = UUID()
        let logs = [
            F.measured(goalID, 70.0, on: jan4),
            F.measured(goalID, 69.2, on: jan4, minute: 10),
            F.measured(goalID, 75.0, on: jan4.adding(days: 1)),
        ]
        let events = completions([], logs)
        #expect(events.count == 2)
        #expect(events.allSatisfy { $0.difficulty == .easy })
    }

    @Test func difficultyIsTheSnapshotOfTheLog() {
        let g = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31), difficulty: .hard)
        let events = completions([g], [F.did(g.id, on: jan4, difficulty: .easy)])
        #expect(events.first?.difficulty == .easy)
    }
}
