import Foundation
import Testing
@testable import Engine

@Suite("Quick log: one tap completes, another undoes")
struct QuickLogTests {
    let today = F.day(2027, 3, 10) // Wednesday
    var now: Date { F.time(today, minute: 30) }

    func apply(_ action: QuickAction?, to state: inout GameState) {
        switch action {
        case .log(let entry): state.logs.append(entry)
        case .undo(let id): state.logs.removeAll { $0.id == id }
        default: Issue.record("unexpected \(String(describing: action))")
        }
    }

    func status(_ id: UUID, _ state: GameState) -> MissionStatus? {
        DayPlanner.statuses(in: state, today: today).first { $0.id == id }
    }

    @Test func checkTapLogsAndSecondTapUndoes() throws {
        let goal = F.recurring(.daily, .check, from: F.day(2027, 1, 1), to: F.day(2027, 12, 31), difficulty: .hard)
        var state = GameState(goals: [goal])
        apply(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now), to: &state)
        #expect(state.logs.count == 1)
        #expect(state.logs[0].difficulty == .hard)
        #expect(state.logs[0].day == today)
        #expect(QuickLog.showsDone(try #require(status(goal.id, state))))
        apply(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now), to: &state)
        #expect(state.logs.isEmpty)
    }

    @Test func threeMissionsTakeThreeTaps() {
        let range = (F.day(2027, 1, 1), F.day(2027, 12, 31))
        let goals = [
            F.recurring(.daily, .check, from: range.0, to: range.1),
            F.recurring(.gym, .weekly, .count(4), from: range.0, to: range.1),
            F.recurring(.daily, .quantity(15, unit: "páginas"), from: range.0, to: range.1),
        ]
        var state = GameState(goals: goals)
        for goal in goals { apply(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now), to: &state) }
        #expect(state.logs.count == 3)
        #expect(goals.allSatisfy { g in QuickLog.showsDone(status(g.id, state)!) })
    }

    @Test func quantityTapCompletesWhatIsMissingAndUndoKeepsThePartial() throws {
        let goal = F.recurring(.daily, .quantity(15, unit: "páginas"), from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        var state = GameState(goals: [goal], logs: [F.did(goal.id, on: today, amount: 10)])
        #expect(!QuickLog.showsDone(try #require(status(goal.id, state))))
        apply(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now), to: &state)
        #expect(state.logs.last?.amount == 5)
        #expect(QuickLog.showsDone(try #require(status(goal.id, state))))
        apply(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now), to: &state)
        #expect(state.logs.map(\.amount) == [10])
    }

    @Test func weeklyCountAddsOneTimePerTap() throws {
        let goal = F.recurring(.gym, .weekly, .count(4), from: F.day(2027, 1, 1), to: F.day(2027, 12, 31))
        var state = GameState(goals: [goal], logs: [F.did(goal.id, on: F.day(2027, 3, 8), category: .gym)])
        apply(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now), to: &state)
        let s = try #require(status(goal.id, state))
        #expect(s.done == 2 && s.target == 4)
        #expect(QuickLog.showsDone(s))
        apply(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now), to: &state)
        #expect(state.logs.count == 1) // Monday's entry stays
    }

    @Test func measurementAsksForAValue() throws {
        let goal = Goal(category: .weight, title: "Peso", start: F.day(2027, 1, 1), end: F.day(2027, 12, 31),
                        kind: .targetValue(TargetValueSpec(initial: 60, target: 66, unit: "kg",
                                                           checkIn: Recurrence(GoalDefaults.weighInRule(), from: F.day(2027, 1, 1)),
                                                           smoothsRecentValues: true)))
        var state = GameState(goals: [goal])
        #expect(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now) == .askValue)
        let entry = try #require(QuickLog.entry(missionID: goal.id, amount: 61.2, in: state, today: today, now: now))
        #expect(entry.kind == .measurement(goalID: goal.id))
        #expect(entry.difficulty == .easy)
        state.logs.append(entry)
        // Logged today: the next tap undoes it.
        #expect(QuickLog.tap(missionID: goal.id, in: state, today: today, now: now) == .undo(logID: entry.id))
    }

    @Test func linkedMissionAddsItsContributionToTheCumulativeGoal() throws {
        let goal = Goal(category: .reading, title: "12 livros", start: F.day(2027, 1, 1), end: F.day(2027, 12, 31),
                        kind: .cumulative(total: 12, unit: "livros"))
        let mission = Mission(category: .reading, title: "Terminar um livro", schedule: .once(due: nil),
                              createdOn: F.day(2027, 1, 1), goalID: goal.id, contribution: 1)
        var state = GameState(goals: [goal], missions: [mission])
        apply(QuickLog.tap(missionID: mission.id, in: state, today: today, now: now), to: &state)
        #expect(state.logs.first?.linkedGoalID == goal.id)
        #expect(state.logs.first?.contribution == 1)
        let progress = try #require(GameEngine().progress(of: goal, in: state, today: today))
        #expect(abs(progress.value - 1.0 / 12) < 1e-9)
    }

    @Test func unknownMissionDoesNothing() {
        #expect(QuickLog.tap(missionID: UUID(), in: GameState(), today: today, now: now) == nil)
    }
}
