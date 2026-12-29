import Engine
import SwiftUI

/// Creating a goal, a few fields at a time: area, then frequency, then details.
struct NewGoalFlow: View {
    let session: GameSession
    @Environment(\.dismiss) private var dismiss
    @State private var path: [Step] = []

    enum Step: Hashable {
        case frequency(Area)
        case details(Area, Frequency)
    }

    var body: some View {
        NavigationStack(path: $path) {
            StepScreen(title: "Qual área?") {
                ForEach(Area.allCases, id: \.self) { area in
                    OptionRow(title: area.displayName, symbol: area.symbolName) { path.append(.frequency(area)) }
                }
            }
            .navigationTitle("Nova meta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { cancel }
            .navigationDestination(for: Step.self) { step in
                switch step {
                case .frequency(let area):
                    StepScreen(title: "Com que frequência?") {
                        let suggested = AreaSuggestion.of(area).frequency
                        ForEach(Frequency.allCases) { frequency in
                            OptionRow(title: frequency.title, subtitle: frequency.example,
                                      badge: frequency == suggested ? "Sugerido" : nil) {
                                path.append(.details(area, frequency))
                            }
                        }
                    }
                    .navigationTitle(area.displayName)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { cancel }
                case .details(let area, let frequency):
                    NewGoalDetails(session: session, area: area, frequency: frequency) { dismiss() }
                        .navigationTitle("Detalhes")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { cancel }
                }
            }
        }
        .tint(Theme.foreground)
    }

    private var cancel: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancelar") { dismiss() }
        }
    }
}

private struct NewGoalDetails: View {
    let session: GameSession
    let onDone: () -> Void
    @State private var draft: GoalDraft

    init(session: GameSession, area: Area, frequency: Frequency, onDone: @escaping () -> Void) {
        self.session = session
        self.onDone = onDone
        _draft = State(initialValue: GoalDraft(area: area, frequency: frequency, today: session.today))
    }

    var body: some View {
        GoalFormView(draft: $draft, today: session.today, existing: nil, saveTitle: "Criar meta") { goal in
            session.save(goal: goal)
            if session.failure == nil { onDone() }
        }
        .interactiveDismissDisabled() // a half-filled form is not lost by a swipe; "Cancelar" closes it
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
