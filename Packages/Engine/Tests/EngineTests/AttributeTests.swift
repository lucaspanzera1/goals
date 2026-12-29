import Foundation
import Testing
@testable import Engine

@Suite("Attributes")
struct AttributeTests {
    let jan4 = F.day(2027, 1, 4)
    let dec31 = F.day(2027, 12, 31)

    func attribute(_ category: CategoryID, _ state: GameState, today: DayKey) -> AttributeState {
        AttributeCalculator.attributes(in: state, completions: Completions.events(in: state), today: today)[category] ?? .zero
    }

    @Test func gainDependsOnDifficultyAndShrinksNearTheTop() {
        let g = F.recurring(.daily, .count(5), from: jan4, to: dec31)
        for (difficulty, expected) in [(Difficulty.easy, 1.0), (.medium, 2.0), (.hard, 3.0)] {
            let state = GameState(goals: [g], logs: [F.did(g.id, on: jan4, difficulty: difficulty)])
            #expect(attribute(.reading, state, today: jan4).value == expected)
        }
        let two = GameState(goals: [g], logs: [F.did(g.id, on: jan4), F.did(g.id, on: jan4, minute: 1)])
        #expect(abs(attribute(.reading, two, today: jan4).value - (2 + 2 * 0.98)) < 1e-9)
        #expect(attribute(.work, two, today: jan4) == .zero)
    }

    @Test func decayStartsAfterThreeQuietDaysAndStopsAtTheFloor() {
        let g = F.recurring(.daily, .check, from: jan4, to: dec31)
        let state = GameState(goals: [g], logs: [F.did(g.id, on: jan4)]) // value 2, peak 2
        #expect(attribute(.reading, state, today: F.day(2027, 1, 8)).value == 2)   // 5, 6, 7 quiet: tolerated
        #expect(attribute(.reading, state, today: F.day(2027, 1, 9)).value == 1.5) // 8th: −0.5
        #expect(attribute(.reading, state, today: F.day(2027, 1, 10)).value == 1)  // floor = 50% of 2
        #expect(attribute(.reading, state, today: F.day(2027, 3, 1)).value == 1)
    }

    @Test func floorIsHalfOfThePeak() {
        let g = F.recurring(.daily, .count(50), from: jan4, to: dec31)
        let logs = (0..<50).map { F.did(g.id, on: jan4, difficulty: .hard, minute: $0) }
        let state = GameState(goals: [g], logs: logs)
        let peak = attribute(.reading, state, today: jan4)
        #expect(abs(peak.value - (100 - 100 * pow(0.97, 50))) < 1e-9)
        let later = attribute(.reading, state, today: F.day(2027, 12, 1))
        #expect(later.value == peak.value * 0.5 && later.peak == peak.value)
    }

    @Test func pausedCategoryDoesNotDecay() {
        let g = F.recurring(.college, .daily, .check, from: jan4, to: dec31)
        let pause = DayRange(start: F.day(2027, 1, 5), end: F.day(2027, 1, 20))
        let state = GameState(goals: [g], logs: [F.did(g.id, on: jan4, category: .college)], areaPauses: [.college: [pause]])
        #expect(attribute(.college, state, today: F.day(2027, 1, 24)).value == 2)   // 21, 22, 23 tolerated
        #expect(attribute(.college, state, today: F.day(2027, 1, 25)).value == 1.5)
    }

    @Test func partialRecordAvoidsDecayWithoutGain() {
        let g = F.recurring(.daily, .quantity(15, unit: "páginas"), from: jan4, to: dec31)
        let logs = [F.did(g.id, on: jan4, amount: 15), F.did(g.id, on: F.day(2027, 1, 7), amount: 5)]
        let a = attribute(.reading, GameState(goals: [g], logs: logs), today: F.day(2027, 1, 11))
        #expect(a.value == 2)
    }

    @Test func weeklyGoalToleratesSevenDays() {
        let g = F.recurring(.gym, .weekly, .check, from: jan4, to: dec31)
        let state = GameState(goals: [g], logs: [F.did(g.id, on: jan4, category: .gym)])
        #expect(attribute(.gym, state, today: F.day(2027, 1, 12)).value == 2)
        #expect(attribute(.gym, state, today: F.day(2027, 1, 13)).value == 1.5)
    }

    @Test func expectedIntervals() {
        func rule(_ p: PeriodKind, _ t: RecurringTarget) -> Int { AttributeCalculator.maxInterval(of: RecurrenceRule(period: p, target: t)) }
        #expect(rule(.daily, .check) == 1)
        #expect(rule(.weekdays([.monday, .thursday]), .check) == 4)
        #expect(rule(.weekdays([.saturday]), .check) == 7)
        #expect(rule(.weekly, .check) == 7)
        #expect(rule(.weekly, .count(2)) == 4)
        #expect(rule(.weekly, .count(3)) == 3)
        #expect(rule(.weekly, .quantity(150, unit: "min")) == 7)
        #expect(rule(.monthly, .count(1)) == 31)
        #expect(rule(.monthly, .count(2)) == 16)
    }

    @Test func toleranceFollowsTheMostFrequentRecurringGoalWithMinimumThree() {
        let weekly = F.recurring(.gym, .weekly, .check, from: jan4, to: dec31)
        let monthly = F.recurring(.gym, .monthly, .check, from: jan4, to: dec31)
        let daily = F.recurring(.gym, .daily, .check, from: jan4, to: dec31)
        func tolerance(_ goals: [Goal]) -> Int {
            let state = GameState(goals: goals)
            return AttributeCalculator.tolerance(on: F.day(2027, 2, 1), sources: MissionSource.all(in: state), state: state)
        }
        #expect(tolerance([]) == 3)
        #expect(tolerance([daily]) == 3)
        #expect(tolerance([monthly]) == 31)
        #expect(tolerance([weekly, monthly]) == 7)
        let weighIn = Goal(category: .weight, title: "Peso", start: jan4, end: dec31, kind: .targetValue(TargetValueSpec(
            initial: 68, target: 74, unit: "kg", checkIn: Recurrence(GoalDefaults.weighInRule(), from: jan4), smoothsRecentValues: true
        )))
        #expect(tolerance([weighIn]) == 7)
    }

    @Test func weighInGainsOncePerDayAndValueDoesNotMatter() {
        let id = UUID()
        let up = GameState(logs: [F.measured(id, 70, on: jan4), F.measured(id, 71, on: jan4, minute: 3)])
        let down = GameState(logs: [F.measured(id, 70, on: jan4), F.measured(id, 65, on: jan4, minute: 3)])
        #expect(attribute(.weight, up, today: jan4).value == 1)
        #expect(attribute(.weight, down, today: jan4).value == 1)
    }

    @Test func displayRoundsToNearest() {
        #expect(AttributeState(value: 95, peak: 95).display() == 10)
        #expect(AttributeState(value: 94.9, peak: 95).display() == 9)
        #expect(AttributeState(value: 5, peak: 5).display() == 1)
        #expect(AttributeState(value: 4.9, peak: 5).display() == 0)
    }
}
