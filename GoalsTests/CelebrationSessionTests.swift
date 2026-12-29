import AVFoundation
import Backup
import Engine
import Foundation
import Testing
@testable import Goals

@MainActor
@Suite("Session: celebrations")
struct CelebrationSessionTests {
    let tests = SessionTests()

    func session(state: GameState = GameState(), settings: AppSettings? = nil) throws -> (GameSession, AppSettings) {
        let settings = settings ?? tests.settings()
        let store = try GameStore.withTestCategories()
        var state = state
        if state.categories.isEmpty { state.categories = LegacyAreas.categories(pauses: [:]) }
        try store.replaceAll(with: state)
        return (GameSession(store: store, state: try store.loadState(), clock: tests.clock(), settings: settings), settings)
    }

    func threeDaily(_ session: GameSession) {
        session.save(goal: tests.recurring("Marmita", .food, .daily, .check))
        session.save(goal: tests.recurring("Treinar", .gym, .daily, .check))
        session.save(goal: tests.recurring("Ler", .reading, .daily, .check))
    }

    @Test func missionsAloneDoNotCelebrateTheLastOneCompletesTheDay() throws {
        let (session, _) = try session()
        threeDaily(session)
        let ids = session.home.missions.map(\.id)
        session.tap(missionID: ids[0])
        session.tap(missionID: ids[1])
        #expect(session.celebration == nil)
        session.tap(missionID: ids[2])
        #expect(session.celebration?.main == .dayComplete(session.today))
        #expect(session.celebrationContent?.label == "DIA COMPLETO")
        let spoken = session.celebrationContent?.spoken ?? ""
        #expect(spoken == "Dia completo. Missões de hoje feitas")
        #expect(spoken.range(of: "respeito", options: .caseInsensitive) == nil)
    }

    @Test func undoAndRedoDoNotCelebrateAgainEvenAfterRelaunch() throws {
        let (session, settings) = try session()
        threeDaily(session)
        let ids = session.home.missions.map(\.id)
        for id in ids { session.tap(missionID: id) }
        session.dismissCelebration()
        session.tap(missionID: ids[2]) // undo
        session.tap(missionID: ids[2]) // redo
        #expect(session.celebration == nil)

        // Same settings, new session (the app was closed): still remembered.
        let again = GameSession(store: session.store, state: try session.store.loadState(), clock: tests.clock(), settings: settings)
        again.tap(missionID: ids[2])
        again.tap(missionID: ids[2])
        #expect(again.celebration == nil)
    }

    @Test func existingHistoryIsNotCelebratedOnTheFirstLaunch() throws {
        let day = DayKey(year: 2027, month: 3, day: 10)
        let step = Milestone(title: "Matrícula")
        let goal = Goal(category: .college, title: "TCC", start: day, end: day.endOfYear, kind: .milestones([step]))
        let state = GameState(goals: [goal], logs: [QuickLog.milestone(goal: goal, milestoneID: step.id, today: day, now: Date())])
        let (session, settings) = try session(state: state)
        #expect(session.celebration == nil)
        #expect(settings.celebrationMemory?.highestLevel == 4) // milestone + goal: 600
    }

    @Test func milestoneAndLevelTogetherAreOneCelebration() throws {
        let (session, _) = try session()
        let a = Milestone(title: "Matrícula"), b = Milestone(title: "Entrega")
        let goal = Goal(category: .college, title: "TCC", start: session.today, end: session.today.endOfYear, kind: .milestones([a, b]))
        session.save(goal: goal)
        session.add(QuickLog.milestone(goal: goal, milestoneID: a.id, today: session.today, now: session.now))
        // +100: level 2 and the milestone, one screen.
        #expect(session.celebration?.main == .levelUp(level: 2))
        #expect(session.celebrationContent?.others == ["Etapa concluída: Matrícula"])
        // Another moment before closing joins the same celebration.
        session.add(QuickLog.milestone(goal: goal, milestoneID: b.id, today: session.today, now: session.now))
        let content = try #require(session.celebrationContent)
        #expect(content.headline == "Nível 4" && content.detail == "Acertou a árvore")
        #expect(content.others.contains("Meta concluída: TCC") && content.others.contains("Etapa concluída: Entrega"))
    }

    @Test func importedHistoryIsNotCelebrated() throws {
        let (session, _) = try session()
        let day = session.today
        let step = Milestone(title: "Matrícula")
        let goal = Goal(category: .college, title: "TCC", start: day, end: day.endOfYear, kind: .milestones([step]))
        var imported = GameState(goals: [goal], logs: [QuickLog.milestone(goal: goal, milestoneID: step.id, today: day, now: session.now)])
        imported.categories = LegacyAreas.categories(pauses: [:])
        try session.store.replaceAll(with: imported)
        session.reload()
        #expect(session.celebration == nil)
    }

    @Test func soundAndVibrationAreOnByDefaultAndRemembered() {
        let settings = tests.settings()
        #expect(settings.playsSounds && settings.vibrates)
        settings.playsSounds = false
        #expect(!settings.playsSounds && settings.vibrates)
    }

    @Test func chimeIsShortAndNotSilent() throws {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let buffer = try #require(CelebrationSound.chime(format: format))
        let seconds = Double(buffer.frameLength) / format.sampleRate
        #expect(seconds > 0.3 && seconds < 0.8)
        let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
        let peak = samples.map(abs).max() ?? 0
        #expect(peak > 0.1 && peak <= 1)
    }
}
