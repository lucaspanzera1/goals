import Engine
import SwiftUI

/// Every goal and mission by category, to edit them. Closed ones at the end.
struct GoalsListView: View {
    let session: GameSession
    @State private var editingGoal: Goal?
    @State private var editingMission: Mission?
    @State private var creatingGoal = false
    @State private var creatingMission = false

    private func isOpen(_ goal: Goal) -> Bool { goal.closure == nil }
    private func isOpen(_ mission: Mission) -> Bool { mission.archivedOn == nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.l) {
                if !session.hasContent {
                    VStack(alignment: .leading, spacing: Metrics.m) {
                        Text("Nenhuma meta ainda.").font(Typography.title)
                        Button("Nova meta") { creatingGoal = true }.buttonStyle(PrimaryButtonStyle())
                    }
                }
                ForEach(session.openCategories + session.archivedCategories) { category in
                    let goals = session.state.goals.filter { $0.category == category.id && isOpen($0) }.sorted { $0.title < $1.title }
                    let missions = session.state.missions.filter { $0.category == category.id && isOpen($0) }.sorted { $0.title < $1.title }
                    if !goals.isEmpty || !missions.isEmpty {
                        VStack(alignment: .leading, spacing: Metrics.xs) {
                            HStack(spacing: Metrics.xs) {
                                Image(systemName: IconCatalog.symbol(category.icon))
                                SectionLabel(category.name)
                            }
                            .foregroundStyle(Theme.secondary)
                            ForEach(goals) { goal in goalRow(goal) }
                            ForEach(missions) { mission in missionRow(mission) }
                        }
                    }
                }
                closed
            }
            .padding(Metrics.l)
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
        .navigationTitle("Metas e missões")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Nova meta") { creatingGoal = true }
                    Button("Nova missão") { creatingMission = true }
                } label: {
                    Image(systemName: "plus").frame(minWidth: Metrics.minTouch, minHeight: Metrics.minTouch)
                }
                .accessibilityLabel("Criar")
            }
        }
        .sheet(item: $editingGoal) { GoalEditor(session: session, goal: $0) }
        .sheet(item: $editingMission) { MissionEditor(session: session, existing: $0) }
        .sheet(isPresented: $creatingGoal) { NewGoalFlow(session: session) }
        .sheet(isPresented: $creatingMission) { MissionEditor(session: session) }
    }

    private func goalRow(_ goal: Goal) -> some View {
        let progress = session.engine.progress(of: goal, in: session.state, today: session.today)
        return OptionRow(title: goal.title, subtitle: GoalSummary.text(goal),
                         badge: progress.map { Formatting.percent($0.value * 100) }) { editingGoal = goal }
    }

    private func missionRow(_ mission: Mission) -> some View {
        OptionRow(title: mission.title, subtitle: "Missão · " + GoalSummary.text(mission)) { editingMission = mission }
    }

    @ViewBuilder private var closed: some View {
        let goals = session.state.goals.filter { !isOpen($0) }
        let missions = session.state.missions.filter { !isOpen($0) }
        if !goals.isEmpty || !missions.isEmpty {
            VStack(alignment: .leading, spacing: Metrics.xs) {
                SectionLabel("Encerradas")
                ForEach(goals) { goal in
                    OptionRow(title: goal.title, subtitle: goal.closure.map(closureText)) { editingGoal = goal }
                }
                ForEach(missions) { mission in
                    OptionRow(title: mission.title, subtitle: "Missão arquivada") { editingMission = mission }
                }
            }
        }
    }

    private func closureText(_ closure: GoalClosure) -> String {
        switch closure {
        case .archived: "Arquivada"
        case .removedFromYear: "Fora do ano"
        }
    }
}
