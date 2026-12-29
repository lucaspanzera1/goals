import Foundation
import Testing
@testable import Engine

@Suite("Celebrations")
struct CelebrationTests {
    let jan4 = F.day(2027, 1, 4)
    let engine = GameEngine()

    func next(_ state: GameState, _ memory: CelebrationMemory, today: DayKey? = nil) -> (Celebration?, CelebrationMemory) {
        CelebrationPlanner.next(after: engine.snapshot(of: state, today: today ?? jan4), memory: memory)
    }

    @Test func plainMissionIsNotAFullCelebration() {
        let a = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31))
        let state = GameState(goals: [a], logs: [F.did(a.id, on: jan4)])
        let (celebration, memory) = next(state, CelebrationMemory())
        #expect(celebration == nil)
        #expect(memory.keys.count == 1) // the mission is remembered anyway
    }

    @Test func completeDayCelebratesOnceEvenAfterUndoAndRedo() {
        let a = F.recurring(.daily, .check, from: jan4, to: F.day(2027, 12, 31))
        let plan = DayPlan(day: jan4, missionIDs: [a.id])
        let done = GameState(goals: [a], logs: [F.did(a.id, on: jan4)], dayPlans: [plan])
        let (first, memory) = next(done, CelebrationMemory())
        #expect(first == Celebration(main: .dayComplete(jan4), others: []))

        // Undo, then do it again with a new log: the day is the same moment.
        let undone = GameState(goals: [a], dayPlans: [plan])
        let (none, afterUndo) = next(undone, memory)
        #expect(none == nil)
        let redone = GameState(goals: [a], logs: [F.did(a.id, on: jan4, minute: 5)], dayPlans: [plan])
        #expect(next(redone, afterUndo).0 == nil)
    }

    @Test func simultaneousMomentsGiveOneCelebrationWithTheMostImportantFirst() {
        let a = Milestone(title: "Matrícula"), b = Milestone(title: "Entrega")
        let g = Goal(category: .college, title: "TCC", start: jan4, end: F.day(2027, 12, 31), kind: .milestones([a, b]))
        var state = GameState(goals: [g], logs: [F.milestone(g.id, a.id, on: jan4)], dayPlans: [DayPlan(day: jan4, missionIDs: [])])
        let (first, memory) = next(state, CelebrationMemory())
        #expect(first == Celebration(main: .levelUp(level: 2), others: [.milestone(goalID: g.id, milestoneID: a.id)]))

        // Last milestone: milestone + goal (+500) + levels 2 → 4 at once.
        state.logs.append(F.milestone(g.id, b.id, on: jan4))
        let (second, _) = next(state, memory)
        #expect(second?.main == .levelUp(level: 4))
        #expect(second?.others == [.goalCompleted(goalID: g.id), .milestone(goalID: g.id, milestoneID: b.id)])
    }

    @Test func levelIsCelebratedOnlyAboveTheHighestReached() {
        let memory = CelebrationMemory(keys: [], highestLevel: 5)
        let a = Milestone(title: "Uma")
        let g = Goal(category: .college, title: "X", start: jan4, end: F.day(2027, 12, 31), kind: .milestones([a]))
        // 100 + 500 respect = level 4: below the highest ever reached, so no level-up.
        let (celebration, updated) = next(GameState(goals: [g], logs: [F.milestone(g.id, a.id, on: jan4)]), memory)
        #expect(celebration?.main == .goalCompleted(goalID: g.id))
        #expect(updated.highestLevel == 5)
    }

    @Test func baselineCelebratesNothingOld() {
        let a = Milestone(title: "Uma")
        let g = Goal(category: .college, title: "X", start: jan4, end: F.day(2027, 12, 31), kind: .milestones([a]))
        let state = GameState(goals: [g], logs: [F.milestone(g.id, a.id, on: jan4)])
        let memory = CelebrationMemory.baseline(engine.snapshot(of: state, today: jan4))
        #expect(memory.highestLevel == 4)
        #expect(next(state, memory).0 == nil)
    }

    @Test func memoryRoundTripsAsJSON() throws {
        let memory = CelebrationMemory(keys: ["day:2027-01-04", "goal:x"], highestLevel: 3)
        let data = try JSONEncoder().encode(memory)
        #expect(try JSONDecoder().decode(CelebrationMemory.self, from: data) == memory)
    }

    @Test func waitingCelebrationsMergeIntoOne() {
        let day = Celebration(main: .dayComplete(jan4), others: [])
        let level = Celebration(main: .levelUp(level: 3), others: [.dayComplete(jan4)])
        #expect(day.merged(with: level) == Celebration(main: .levelUp(level: 3), others: [.dayComplete(jan4)]))
        let two = Celebration(main: .levelUp(level: 2), others: []).merged(with: Celebration(main: .levelUp(level: 4), others: []))
        #expect(two == Celebration(main: .levelUp(level: 4), others: []))
    }

    @Test func importKeepsWhatWasCelebratedAndAddsTheImportedHistory() {
        let a = Milestone(title: "Uma")
        let g = Goal(category: .college, title: "X", start: jan4, end: F.day(2027, 12, 31), kind: .milestones([a]))
        let imported = engine.snapshot(of: GameState(goals: [g], logs: [F.milestone(g.id, a.id, on: jan4)]), today: jan4)
        let memory = CelebrationMemory(keys: ["day:old"], highestLevel: 6).including(imported)
        #expect(memory.highestLevel == 6 && memory.keys.contains("day:old") && memory.keys.count == 3)
    }
}
