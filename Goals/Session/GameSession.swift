import Engine
import Foundation
import Observation

/// The live game: stored state, today's date and every action of daily use.
/// Each action writes to the store first; memory changes only if saving worked.
@MainActor
@Observable
final class GameSession {
    let store: GameStore
    let engine: GameEngine
    private(set) var state: GameState
    private(set) var today: DayKey
    /// Message for an alert when something could not be saved.
    var failure: String?
    @ObservationIgnored private let clock: any GameClock
    @ObservationIgnored private let settings: AppSettings

    init(store: GameStore, state: GameState, clock: any GameClock = SystemClock(), settings: AppSettings = AppSettings(), engine: GameEngine = GameEngine()) {
        self.store = store
        self.state = state
        self.clock = clock
        self.settings = settings
        self.engine = engine
        self.today = DayCalendar(timeZone: .current, dayStartHour: settings.dayStartHour).dayKey(for: clock.now)
        ensurePlan()
    }

    var balance: GameBalance { engine.balance }
    var now: Date { clock.now }
    var calendar: DayCalendar { DayCalendar(timeZone: .current, dayStartHour: dayStartHour) }

    var dayStartHour: Int {
        get { settings.dayStartHour }
        set {
            settings.dayStartHour = newValue
            refresh()
        }
    }

    /// Recomputes today (the app may have been left open past the day change).
    func refresh() {
        today = calendar.dayKey(for: now)
        ensurePlan()
    }

    /// Reads everything again (after importing a backup).
    func reload() {
        do {
            state = try store.loadState()
            refresh()
        } catch {
            failure = "Não foi possível ler os dados salvos."
        }
    }

    // MARK: Derived

    var statuses: [MissionStatus] { engine.missionStatuses(in: state, today: today) }
    var plan: DayPlan? { state.dayPlans.last { $0.day == today } }
    var home: HomeModel { HomeBuilder.model(state: state, today: today, plan: plan, engine: engine) }
    var hasContent: Bool { !state.goals.isEmpty || !state.missions.isEmpty }

    func goal(_ id: UUID) -> Goal? { state.goals.first { $0.id == id } }
    func mission(_ id: UUID) -> Mission? { state.missions.first { $0.id == id } }
    func hasLogs(_ id: UUID) -> Bool {
        state.logs.contains { log in
            if log.linkedGoalID == id { return true }
            switch log.kind {
            case .mission(let ref), .measurement(let ref), .increment(let ref): return ref == id
            case .milestone(let goalID, _): return goalID == id
            }
        }
    }

    // MARK: Missions of the day

    enum TapResult: Equatable { case done, needsValue, nothing }

    /// One tap: completes or undoes. Measurements ask for a value instead.
    @discardableResult
    func tap(missionID: UUID) -> TapResult {
        refresh()
        switch QuickLog.tap(missionID: missionID, in: state, today: today, now: now, balance: balance) {
        case .log(let entry): add(entry); return .done
        case .undo(let id): removeLog(id: id); return .done
        case .askValue: return .needsValue
        case nil: return .nothing
        }
    }

    /// Logs an amount typed by hand (a quantity or a measured value).
    func log(missionID: UUID, amount: Double) {
        refresh()
        guard let entry = QuickLog.entry(missionID: missionID, amount: amount, in: state, today: today, now: now, balance: balance) else { return }
        add(entry)
    }

    /// Puts `extra` in the place of `main` in today's plan.
    func swap(main: UUID, with extra: UUID) {
        guard let plan else { return }
        save(DayPlanner.swap(plan, replacing: main, with: extra))
    }

    // MARK: Goals and missions

    func save(goal: Goal) {
        perform { try store.save(goal: goal) } then: {
            state.goals.removeAll { $0.id == goal.id }
            state.goals.append(goal)
        }
        ensurePlan()
    }

    func save(mission: Mission) {
        perform { try store.save(mission: mission) } then: {
            state.missions.removeAll { $0.id == mission.id }
            state.missions.append(mission)
        }
        ensurePlan()
    }

    func deleteGoal(id: UUID) {
        perform { try store.deleteGoal(id: id) } then: { state.goals.removeAll { $0.id == id } }
        ensurePlan()
    }

    func deleteMission(id: UUID) {
        perform { try store.deleteMission(id: id) } then: { state.missions.removeAll { $0.id == id } }
        ensurePlan()
    }

    func add(_ entry: LogEntry) {
        perform { try store.insert(log: entry) } then: { state.logs.append(entry) }
    }

    func removeLog(id: UUID) {
        perform { try store.deleteLog(id: id) } then: { state.logs.removeAll { $0.id == id } }
    }

    // MARK: Plan

    /// Keeps a plan for today: proposed once, then left alone. Free slots (fewer
    /// than 3 available) are filled with the next proposed missions, so a goal
    /// created during the day shows up; the missions already there never move.
    private func ensurePlan() {
        let statuses = statuses
        guard !statuses.isEmpty else { return }
        let available = Set(statuses.map(\.id))
        let existing = plan
        var ids = existing?.missionIDs.filter(available.contains) ?? []
        if ids.count < balance.maxMainMissions {
            let proposal = engine.proposePlan(for: state, today: today)
            for id in proposal.main + proposal.extras where !ids.contains(id) && ids.count < balance.maxMainMissions {
                ids.append(id)
            }
        }
        guard ids != existing?.missionIDs else { return }
        save(DayPlan(day: today, missionIDs: ids))
    }

    private func save(_ plan: DayPlan) {
        perform { try store.save(plan: plan) } then: {
            state.dayPlans.removeAll { $0.day == plan.day }
            state.dayPlans.append(plan)
        }
    }

    private func perform(_ write: () throws -> Void, then apply: () -> Void) {
        do {
            try write()
            apply()
        } catch StoreError.hasHistory {
            failure = "Esta meta já tem registros. Arquive ou tire do ano em vez de apagar."
        } catch {
            failure = "Não foi possível salvar. Nada foi alterado."
        }
    }
}

/// Preferences that are not game data (not in the backup).
final class AppSettings {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Hour the game day begins (0...23). Default 03:00.
    var dayStartHour: Int {
        get { defaults.object(forKey: "dayStartHour") as? Int ?? GameBalance.standard.dayStartHour }
        set { defaults.set(min(23, max(0, newValue)), forKey: "dayStartHour") }
    }

    /// The first-launch screen was shown and answered.
    var hasSeenWelcome: Bool {
        get { defaults.bool(forKey: "hasSeenWelcome") }
        set { defaults.set(newValue, forKey: "hasSeenWelcome") }
    }
}
