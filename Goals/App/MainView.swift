import Engine
import SwiftUI

/// The app in daily use: the Home, and from it creation, editing, goals and settings.
struct MainView: View {
    @Bindable var session: GameSession
    let settings: AppSettings
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @State private var feedback: Feedback
    @State private var path: [Route] = []
    @State private var showsWelcome: Bool
    @State private var creatingGoal = false
    @State private var creatingCategory = false
    @State private var amountItem: HomeModel.MissionItem?
    @State private var editingGoal: Goal?
    @State private var editingMission: Mission?

    enum Route: Hashable { case goals, settings, categories, allCategories }

    init(session: GameSession, settings: AppSettings) {
        self.session = session
        self.settings = settings
        _showsWelcome = State(initialValue: !settings.hasSeenWelcome && !session.hasContent)
        _feedback = State(initialValue: Feedback(settings: settings))
    }

    private var reduceMotion: Bool { systemReduceMotion || MotionOverride.reduce }

    /// A celebration waits until sheets are closed (e.g. the value just typed).
    private var isPresentingSomething: Bool {
        creatingGoal || creatingCategory || amountItem != nil || editingGoal != nil || editingMission != nil || showsWelcome
    }

    var body: some View {
        NavigationStack(path: $path) {
            HomeView(
                model: session.home,
                onToggleMission: toggle,
                onNewGoal: { creatingGoal = true },
                onEnterAmount: { amountItem = $0 },
                onSwap: { session.swap(main: $0, with: $1) },
                onEdit: edit,
                onOpenGoals: { path.append(.goals) },
                onOpenSettings: { path.append(.settings) },
                onOpenCategories: { path.append(.categories) },
                onShowAllCategories: { path.append(.allCategories) },
                onAddSuggestion: { session.add($0) },
                onNewCategory: { creatingCategory = true }
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .goals: GoalsListView(session: session)
                case .settings: SettingsView(session: session, settings: settings)
                case .categories: CategoriesView(session: session)
                case .allCategories: AllCategoriesView(session: session)
                }
            }
        }
        .tint(Theme.foreground)
        .overlay {
            if let content = session.celebrationContent, !isPresentingSomething {
                CelebrationView(content: content, autoClose: CelebrationView.standardAutoClose) {
                    withAnimation(.easeOut(duration: 0.2)) { session.dismissCelebration() }
                }
                .transition(.opacity)
                .onAppear { feedback.celebrate() }
            }
        }
        .sheet(isPresented: $creatingGoal) { NewGoalFlow(session: session) }
        .sheet(isPresented: $creatingCategory) {
            NavigationStack {
                CategoryEditor(session: session, category: nil, saveTitle: "Criar categoria") { _ in creatingCategory = false }
                    .navigationTitle("Nova categoria")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { CloseToolbarItem { creatingCategory = false } }
            }
            .tint(Theme.foreground)
            .interactiveDismissDisabled()
        }
        .sheet(item: $amountItem) { item in
            AmountSheet(item: item) {
                session.log(missionID: item.id, amount: $0)
                if self.item(item.id)?.isDone == true { feedback.missionDone() }
            }
        }
        .sheet(item: $editingGoal) { GoalEditor(session: session, goal: $0) }
        .sheet(item: $editingMission) { MissionEditor(session: session, existing: $0) }
        .fullScreenCover(isPresented: $showsWelcome) {
            WelcomeView(session: session, onCreateGoal: {
                finishWelcome()
                creatingGoal = true
            }, onFinish: finishWelcome)
        }
        .alert("Algo deu errado", isPresented: Binding(get: { session.failure != nil }, set: { if !$0 { session.failure = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(session.failure ?? "")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { session.refresh() }
        }
        .task(id: session.today) { await waitForNextDay() }
    }

    /// The small moment: the row inverts, a short vibration, and the category bar
    /// moves (without motion when Reduce Motion is on). Nothing blocks the next tap.
    private func toggle(_ id: UUID) {
        let result = withAnimation(reduceMotion ? nil : .easeOut(duration: 0.35)) { session.tap(missionID: id) }
        switch result {
        case .needsValue:
            amountItem = item(id)
        case .done where item(id)?.isDone == true:
            feedback.missionDone()
        default:
            break
        }
    }

    private func item(_ id: UUID) -> HomeModel.MissionItem? {
        (session.home.missions + session.home.extras).first { $0.id == id }
    }

    private func edit(_ id: UUID) {
        if let goal = session.goal(id) {
            editingGoal = goal
        } else if let mission = session.mission(id) {
            editingMission = mission
        }
    }

    private func finishWelcome() {
        settings.hasSeenWelcome = true
        showsWelcome = false
    }

    /// Refreshes when the game day changes while the app stays open.
    private func waitForNextDay() async {
        let next = session.calendar.start(of: session.today.adding(days: 1))
        let seconds = max(1, next.timeIntervalSince(session.now))
        try? await Task.sleep(for: .seconds(seconds))
        if !Task.isCancelled { session.refresh() }
    }
}
