import Engine
import SwiftUI

/// Creating or editing a hand-made mission: on its own, or linked to a goal that
/// does not generate missions (a total, a value or steps).
struct MissionEditor: View {
    let session: GameSession
    let existing: Mission?
    @Environment(\.dismiss) private var dismiss
    @State private var draft: MissionDraft
    @State private var confirmDelete = false

    init(session: GameSession, existing: Mission? = nil, goal: Goal? = nil) {
        self.session = session
        self.existing = existing
        _draft = State(initialValue: existing.map { MissionDraft(mission: $0, today: session.today) }
                       ?? MissionDraft(category: goal?.category ?? session.openCategories.first?.id ?? CategoryID(),
                                       today: session.today, goal: goal))
    }

    /// Goals a mission can add to: those that do not generate their own missions.
    private var linkableGoals: [Goal] {
        session.state.goals.filter { goal in
            guard goal.closure == nil else { return goal.id == draft.goalID }
            if case .recurring = goal.kind { return false }
            return true
        }.sorted { ($0.category, $0.title) < ($1.category, $1.title) }
    }

    private var linkedGoal: Goal? { draft.goalID.flatMap(session.goal) }
    /// Open categories, plus the mission's own if it is archived.
    private var categoryChoices: [CategoryID] {
        let open = session.openCategories.map(\.id)
        return open.contains(draft.category) ? open : open + [draft.category]
    }
    private var periodNote: String? {
        existing.flatMap { m in session.statuses.first { $0.id == m.id } }.flatMap(MissionDetail.shortPeriodNote)
    }
    private var problems: [String] { draft.problems(linkedGoal: linkedGoal) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.l) {
                    FormSection(title: "Nome") {
                        BrandTextField(label: "Nome da missão", text: $draft.title, placeholder: "Ex.: entregar o relatório")
                            .accessibilityIdentifier("mission.title")
                    }
                    FormSection(title: "Categoria") {
                        MenuField(label: "Categoria", options: categoryChoices, selection: $draft.category,
                                  title: { session.category($0)?.name ?? "Sem categoria" })
                    }
                    FormSection(title: "Quando") {
                        MenuField(label: "Quando", options: MissionWhen.allCases, selection: $draft.when, title: \.title)
                        if draft.when == .weekdays { WeekdayPicker(selection: $draft.weekdays).padding(.top, Metrics.xs) }
                        if draft.when == .once {
                            CheckRow(title: "Com data", isOn: $draft.hasDue)
                            if draft.hasDue { DayField(label: "Até", day: $draft.due) }
                        }
                    }
                    if let frequency = draft.when.frequency {
                        FormSection(title: "Meta \(frequency.periodName)", note: periodNote) {
                            ChoiceBar(options: TargetKind.allCases, selection: $draft.target, title: \.title)
                            if draft.target == .count {
                                StepperRow(label: "Vezes", value: $draft.count, range: 1...50).padding(.top, Metrics.xs)
                            } else if draft.target == .quantity {
                                HStack(spacing: Metrics.m) {
                                    BrandTextField(label: "Quantidade", text: $draft.quantityText, placeholder: "30", keyboard: .decimalPad, mono: true)
                                        .frame(maxWidth: 120)
                                    BrandTextField(label: "Unidade", text: $draft.unit, placeholder: "minutos")
                                }
                            }
                        }
                    }
                    FormSection(title: "Dificuldade") {
                        ChoiceBar(options: Difficulty.allCases, selection: $draft.difficulty, title: \.displayName)
                    }
                    FormSection(title: "Meta ligada", note: "Opcional. Uma missão ligada a uma meta de total soma a ela a cada vez.") {
                        MenuField(label: "Meta ligada", options: [nil] + linkableGoals.map(\.id), selection: $draft.goalID) { id in
                            id.flatMap(session.goal)?.title ?? "Nenhuma"
                        }
                        if let linkedGoal, case .cumulative(_, let unit) = linkedGoal.kind {
                            HStack(spacing: Metrics.m) {
                                BrandTextField(label: "Soma por vez", text: $draft.contributionText, placeholder: "1", keyboard: .decimalPad, mono: true)
                                    .frame(maxWidth: 120)
                                Text(unit).font(Typography.body)
                            }
                        }
                    }
                    CheckRow(title: "Fixar nas missões principais", isOn: $draft.isPinned)
                    if let existing { closeActions(existing) }
                }
                .padding(Metrics.l)
            }
            .scrollDismissesKeyboard(.immediately)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                FormFooter(title: existing == nil ? "Criar missão" : "Salvar", problems: problems, identifier: "mission.save") { save() }
            }
            .foregroundStyle(Theme.foreground)
            .screenStyle()
            .interactiveDismissDisabled()
            .navigationTitle(existing == nil ? "Nova missão" : "Editar missão")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseToolbarItem { dismiss() } }
        }
        .tint(Theme.foreground)
    }

    private func save() {
        guard let mission = draft.makeMission(existing: existing, linkedGoal: linkedGoal, today: session.today) else { return }
        session.save(mission: mission)
        if session.failure == nil { dismiss() }
    }

    @ViewBuilder private func closeActions(_ mission: Mission) -> some View {
        FormSection(title: "Encerrar", note: mission.archivedOn == nil
                    ? "Arquivar tira a missão do dia a dia a partir de hoje. O histórico fica."
                    : "Arquivada em \(Formatting.fullDate(mission.archivedOn!)).") {
            if mission.archivedOn == nil {
                Button("Arquivar missão") {
                    var copy = mission
                    copy.archivedOn = session.today
                    session.save(mission: copy)
                    if session.failure == nil { dismiss() }
                }
                .buttonStyle(SecondaryButtonStyle())
            } else {
                Button("Desfazer arquivamento") {
                    var copy = mission
                    copy.archivedOn = nil
                    session.save(mission: copy)
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            if !session.hasLogs(mission.id) {
                Button("Apagar missão") { confirmDelete = true }
                    .buttonStyle(SecondaryButtonStyle())
                    .confirmationDialog("Apagar esta missão?", isPresented: $confirmDelete, titleVisibility: .visible) {
                        Button("Apagar", role: .destructive) {
                            session.deleteMission(id: mission.id)
                            if session.failure == nil { dismiss() }
                        }
                    } message: {
                        Text("Ela ainda não tem registros.")
                    }
            }
        }
    }
}
