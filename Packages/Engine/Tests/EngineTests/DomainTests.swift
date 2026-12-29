import Testing
@testable import Engine

@Suite("Recurrence versions")
struct RecurrenceTests {
    let weekly4 = RecurrenceRule(period: .weekly, target: .count(4))
    let weekly2 = RecurrenceRule(period: .weekly, target: .count(2))

    @Test func changeMidWeekAppliesNextMonday() {
        var r = Recurrence(weekly4, from: F.day(2027, 1, 4))
        r.change(to: weekly2, on: F.day(2027, 1, 13)) // Wednesday
        #expect(r.rule(on: F.day(2027, 1, 17)) == weekly4) // Sunday, same week
        #expect(r.rule(on: F.day(2027, 1, 18)) == weekly2) // next Monday
        #expect(r.versions.count == 2)
    }

    @Test func dailyChangeAppliesTomorrowAndMonthlyNextMonth() {
        let daily = RecurrenceRule(period: .daily, target: .quantity(15, unit: "páginas"))
        var r = Recurrence(daily, from: F.day(2027, 1, 1))
        r.change(to: RecurrenceRule(period: .daily, target: .quantity(20, unit: "páginas")), on: F.day(2027, 1, 10))
        #expect(r.rule(on: F.day(2027, 1, 10))?.target == .quantity(15, unit: "páginas"))
        #expect(r.rule(on: F.day(2027, 1, 11))?.target == .quantity(20, unit: "páginas"))

        var m = Recurrence(RecurrenceRule(period: .monthly, target: .count(1)), from: F.day(2027, 1, 1))
        m.change(to: RecurrenceRule(period: .monthly, target: .count(2)), on: F.day(2027, 2, 14))
        #expect(m.versions.last?.effectiveFrom == F.day(2027, 3, 1))
    }

    @Test func pendingChangeIsOverwrittenAndRevertCollapses() {
        var r = Recurrence(weekly4, from: F.day(2027, 1, 4))
        r.change(to: weekly2, on: F.day(2027, 1, 13))
        r.change(to: weekly4, on: F.day(2027, 1, 14))
        #expect(r.versions.count == 1)
    }

    @Test func changeBeforeStartReplacesRule() {
        var r = Recurrence(weekly4, from: F.day(2027, 1, 4))
        r.change(to: weekly2, on: F.day(2026, 12, 29))
        #expect(r.versions == [RecurrenceVersion(effectiveFrom: F.day(2027, 1, 4), rule: weekly2)])
    }
}

@Suite("Goal validation")
struct ValidationTests {
    @Test func targetEqualToInitialIsInvalid() {
        let goal = Goal(
            category: .weight, title: "Peso", start: F.day(2027, 1, 1), end: F.day(2027, 12, 31),
            kind: .targetValue(TargetValueSpec(initial: 70, target: 70, unit: "kg"))
        )
        #expect(goal.validationErrors == [.targetEqualsInitial])
    }

    @Test func reportsEachProblemOnce() {
        let goal = Goal(
            category: .college, title: "  ", start: F.day(2027, 2, 1), end: F.day(2027, 1, 1), importance: 4,
            kind: .milestones([Milestone(title: "a", weight: 0), Milestone(title: "b", weight: -1)])
        )
        #expect(goal.validationErrors == [.emptyTitle, .endBeforeStart, .importanceOutOfRange, .nonPositiveMilestoneWeight])
        let noDays = F.recurring(.gym, .weekdays([]), .check, from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        #expect(noDays.validationErrors == [.noWeekdays])
        let fine = F.recurring(.gym, .weekly, .count(4), from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        #expect(fine.isValid)
    }

    @Test func archivingEndsThePlanTheDayBefore() {
        var goal = F.recurring(.gym, .weekly, .count(4), from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        goal.closure = .archived(on: F.day(2027, 6, 10))
        #expect(goal.effectiveEnd == F.day(2027, 6, 9))
        #expect(goal.status(on: F.day(2027, 6, 10)) == .archived)
        #expect(goal.status(on: F.day(2027, 6, 9)) == .active)
    }
}

@Suite("Defaults")
struct DefaultsTests {
    @Test func lastThirtyDaysOfYearDefaultToNextYear() {
        #expect(GoalDefaults.dateRange(today: F.day(2026, 12, 29)) == DayKey.yearRange(2027))
        #expect(GoalDefaults.dateRange(today: F.day(2026, 12, 2)) == DayKey.yearRange(2027))
        #expect(GoalDefaults.dateRange(today: F.day(2026, 12, 1)) == F.day(2026, 12, 1)...F.day(2026, 12, 31))
        #expect(GoalDefaults.dateRange(today: F.day(2027, 6, 15)) == F.day(2027, 6, 15)...F.day(2027, 12, 31))
    }

    @Test func suggestedWeighInIsWeeklyAndMissionsAreMedium() {
        #expect(GoalDefaults.weighInRule() == RecurrenceRule(period: .weekly, target: .check))
        #expect(GoalDefaults.missionDifficulty() == .medium)
    }
}
