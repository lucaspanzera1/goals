import Engine
import SwiftUI

/// Creating a goal, a few fields at a time: category, then frequency, then details.
/// The first step ends in "Nova categoria"; after creating one, the flow goes straight on to the goal.
struct NewGoalFlow: View {
    let session: GameSession
    /// Starts in this category (skips the first step).
    var startCategory: CategoryID?
    @Environment(\.dismiss) private var dismiss
    @State private var path: [Step] = []

    enum Step: Hashable {
        case newCategory
        case frequency(CategoryID)
        case details(CategoryID, Frequency)
    }

    var body: some View {
        NavigationStack(path: $path) {
            StepScreen(title: "Qual categoria?") {
                ForEach(session.openCategories) { category in
                    OptionRow(title: category.name, symbol: IconCatalog.symbol(category.icon),
                              badge: category.isPaused(on: session.today) ? "Pausada" : nil) {
                        path.append(.frequency(category.id))
                    }
                }
                let suggestions = CategoryTemplate.available(among: session.state.categories)
                if !suggestions.isEmpty {
                    SectionLabel(session.openCategories.isEmpty ? "Sugestões" : "Adicionar")
                        .padding(.top, Metrics.s)
                    ForEach(suggestions) { template in
                        OptionRow(title: template.name, symbol: IconCatalog.symbol(template.icon), badge: "Nova") {
                            if let category = session.add(template) { path.append(.frequency(category.id)) }
                        }
                    }
                }
                OptionRow(title: "Nova categoria", symbol: "plus") { path.append(.newCategory) }
                    .padding(.top, Metrics.s)
                    .accessibilityIdentifier("flow.newCategory")
            }
            .navigationTitle("Nova meta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { cancel }
            .navigationDestination(for: Step.self) { step in
                switch step {
                case .newCategory:
                    CategoryEditor(session: session, category: nil, saveTitle: "Criar e continuar") { created in
                        path.append(.frequency(created.id))
                    }
                    .navigationTitle("Nova categoria")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { cancel }
                case .frequency(let id):
                    let suggested = suggestion(for: id).frequency
                    StepScreen(title: "Com que frequência?") {
                        ForEach(Frequency.allCases) { frequency in
                            OptionRow(title: frequency.title, subtitle: frequency.example,
                                      badge: frequency == suggested ? "Sugerido" : nil) {
                                path.append(.details(id, frequency))
                            }
                        }
                    }
                    .navigationTitle(session.category(id)?.name ?? "")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { cancel }
                case .details(let id, let frequency):
                    NewGoalDetails(session: session, category: id, suggestion: suggestion(for: id), frequency: frequency) { dismiss() }
                        .navigationTitle("Detalhes")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { cancel }
                }
            }
        }
        .tint(Theme.foreground)
        .onAppear {
            if let startCategory, path.isEmpty { path = [.frequency(startCategory)] }
        }
    }

    private func suggestion(for id: CategoryID) -> GoalSuggestion {
        CategoryTemplate.of(session.category(id)?.template)?.goal ?? .neutral
    }

    private var cancel: some ToolbarContent {
        CloseToolbarItem { dismiss() }
    }
}

private struct NewGoalDetails: View {
    let session: GameSession
    let category: CategoryID
    let suggestion: GoalSuggestion
    let onDone: () -> Void
    @State private var draft: GoalDraft

    init(session: GameSession, category: CategoryID, suggestion: GoalSuggestion, frequency: Frequency, onDone: @escaping () -> Void) {
        self.session = session
        self.category = category
        self.suggestion = suggestion
        self.onDone = onDone
        _draft = State(initialValue: GoalDraft(category: category, suggestion: suggestion, frequency: frequency, today: session.today))
    }

    var body: some View {
        GoalFormView(draft: $draft, category: HomeBuilder.label(of: category, in: session.state), suggestion: suggestion,
                     today: session.today, existing: nil, saveTitle: "Criar meta") { goal in
            session.save(goal: goal)
            if session.failure == nil { onDone() }
        }
        .interactiveDismissDisabled() // a half-filled form is not lost by a swipe; X closes it
    }
}

/// A step of a flow: a big question and its options.
struct StepScreen<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.xs) {
                Text(title)
                    .font(Typography.title)
                    .padding(.bottom, Metrics.s)
                    .accessibilityAddTraits(.isHeader)
                content
            }
            .padding(Metrics.l)
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
    }
}
