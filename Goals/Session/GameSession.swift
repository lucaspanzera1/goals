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
    /// The full-screen celebration waiting to be shown. Several moments at once are one celebration.
    var celebration: Celebration?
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
        // First launch with celebrations: what already happened is not celebrated.
        if settings.celebrationMemory == nil {
            settings.celebrationMemory = .baseline(engine.snapshot(of: state, today: today))
        }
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
        celebrateNewMoments()
    }

    /// Reads everything again (after importing a backup).
    func reload() {
        do {
            state = try store.loadState()
            // An imported history is not celebrated again.
            let snapshot = engine.snapshot(of: state, today: calendar.dayKey(for: now))
            settings.celebrationMemory = (settings.celebrationMemory ?? .baseline(snapshot)).including(snapshot)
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
        celebrateNewMoments()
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

    // MARK: Categories

    /// Not archived, in the user's order.
    var openCategories: [GoalCategory] {
        state.categories.filter { $0.status(on: today) != .archived }.sorted { ($0.order, $0.name) < ($1.order, $1.name) }
    }

    var archivedCategories: [GoalCategory] {
        state.categories.filter { $0.status(on: today) == .archived }.sorted { ($0.order, $0.name) < ($1.order, $1.name) }
    }

    func category(_ id: CategoryID) -> GoalCategory? { state.category(id) }

    /// Plain-Portuguese problems with saving `category`; empty when it can be saved.
    func problems(saving category: GoalCategory) -> [String] {
        CategoryRules.problems(saving: category, among: state.categories, today: today, balance: balance).map {
            switch $0 {
            case .emptyName: "Dê um nome à categoria."
            case .nameTooLong: "Use até \(balance.categoryNameMaxLength) caracteres."
            case .duplicateName: "Já existe uma categoria com esse nome."
            case .tooManyActive: "São no máximo \(balance.maxActiveCategories) categorias ativas. Arquive uma antes."
            }
        }
    }

    /// A new category at the end of the order. Nil if it cannot be saved.
    @discardableResult
    func addCategory(name: String, icon: String, template: String? = nil) -> GoalCategory? {
        let order = (state.categories.map(\.order).max() ?? -1) + 1
        let category = GoalCategory(name: CategoryRules.normalizedName(name), icon: icon, order: order, template: template)
        guard problems(saving: category).isEmpty else { return nil }
        save(categories: [category])
        return state.category(category.id)
    }

    @discardableResult
    func add(_ template: CategoryTemplate) -> GoalCategory? {
        addCategory(name: template.name, icon: template.icon, template: template.key)
    }

    func save(category: GoalCategory) {
        var clean = category
        clean.name = CategoryRules.normalizedName(category.name)
        guard problems(saving: clean).isEmpty else { return }
        save(categories: [clean])
    }

    /// New order for the open categories, as shown in the list.
    func reorder(_ ids: [CategoryID]) {
        let updated = ids.enumerated().compactMap { index, id -> GoalCategory? in
            guard var category = state.category(id) else { return nil }
            category.order = index
            return category
        }
        save(categories: updated)
    }

    func pause(_ id: CategoryID) {
        guard var category = state.category(id), !category.isPaused(on: today) else { return }
        category.pauses.append(DayRange(start: today))
        save(categories: [category])
    }

    func resume(_ id: CategoryID) {
        guard var category = state.category(id), let index = category.pauses.lastIndex(where: { $0.contains(today) }) else { return }
        if category.pauses[index].start >= today {
            category.pauses.remove(at: index)
        } else {
            category.pauses[index].end = today.adding(days: -1)
        }
        save(categories: [category])
    }

    func canArchive(_ id: CategoryID) -> Bool { CategoryRules.canArchive(id, in: state, today: today) }
    func canDelete(_ id: CategoryID) -> Bool { CategoryRules.canDelete(id, in: state) }

    func archive(_ id: CategoryID) {
        guard canArchive(id), var category = state.category(id) else { return }
        category.archivedOn = today
        save(categories: [category])
    }

    /// Back among the open ones, at the end, if there is room.
    func unarchive(_ id: CategoryID) {
        guard var category = state.category(id) else { return }
        category.archivedOn = nil
        category.order = (openCategories.map(\.order).max() ?? -1) + 1
        guard problems(saving: category).isEmpty else {
            failure = "São no máximo \(balance.maxActiveCategories) categorias ativas. Arquive uma antes."
            return
        }
        save(categories: [category])
    }

    func deleteCategory(_ id: CategoryID) {
        guard canDelete(id) else { return }
        perform { try store.deleteCategory(id: id.rawValue) } then: { state.categories.removeAll { $0.id == id } }
    }

    private func save(categories: [GoalCategory]) {
        perform { try store.save(categories: categories) } then: {
            for category in categories {
                state.categories.removeAll { $0.id == category.id }
                state.categories.append(category)
            }
        }
    }

    func add(_ entry: LogEntry) {
        perform { try store.insert(log: entry) } then: { state.logs.append(entry) }
        celebrateNewMoments()
    }

    /// Text of the waiting celebration, with the names of goals and milestones.
    var celebrationContent: CelebrationContent? {
        celebration.map { CelebrationContent.make($0, in: state) }
    }

    func dismissCelebration() { celebration = nil }

    /// Compares the game with what was already celebrated. Undoing removes nothing
    /// from that memory, so redoing never celebrates twice.
    private func celebrateNewMoments() {
        let snapshot = engine.snapshot(of: state, today: today)
        let (new, memory) = CelebrationPlanner.next(after: snapshot, memory: settings.celebrationMemory ?? .baseline(snapshot))
        settings.celebrationMemory = memory
        guard let new else { return }
        celebration = celebration.map { $0.merged(with: new) } ?? new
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

    /// Sound in the full-screen celebrations (it also follows the silent switch).
    var playsSounds: Bool {
        get { defaults.object(forKey: "playsSounds") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "playsSounds") }
    }

    /// Vibration when a mission is done and in the celebrations.
    var vibrates: Bool {
        get { defaults.object(forKey: "vibrates") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "vibrates") }
    }

    /// What was already celebrated. Nil until the first launch sets a baseline.
    var celebrationMemory: CelebrationMemory? {
        get { defaults.data(forKey: "celebrationMemory").flatMap { try? JSONDecoder().decode(CelebrationMemory.self, from: $0) } }
        set { defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "celebrationMemory") }
    }

    /// The first-launch screen was shown and answered.
    var hasSeenWelcome: Bool {
        get { defaults.bool(forKey: "hasSeenWelcome") }
        set { defaults.set(newValue, forKey: "hasSeenWelcome") }
    }
}
