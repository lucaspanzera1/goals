import Engine
import SwiftUI

/// The fields of a goal, for creating and editing. Few fields at a time: only
/// those of the chosen frequency and kind are shown.
struct GoalFormView<Extra: View>: View {
    @Binding var draft: GoalDraft
    /// Name and icon of the goal's category, for the header.
    let category: CategoryLabel
    /// Values the category suggests (neutral for one made up by the user).
    var suggestion: GoalSuggestion = .neutral
    let today: DayKey
    let existing: Goal?
    let saveTitle: String
    let onSave: (Goal) -> Void
    /// Explains a reduced target this period (editing only).
    var targetNote: String?
    @ViewBuilder var extra: Extra

    private var defaultRange: ClosedRange<DayKey> { GoalDefaults.dateRange(today: today) }
    private var problems: [String] { draft.problems(existing: existing, today: today) }
    private var hasStarted: Bool { existing.map { today >= $0.start } ?? false }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.l) {
                header
                FormSection(title: "Nome") {
                    BrandTextField(label: "Nome da meta", text: $draft.title, placeholder: placeholder)
                        .accessibilityIdentifier("goal.title")
                }
                if draft.isRecurring { recurringFields } else { deadlineFields }
                FormSection(title: "Importância", note: "Quanto esta meta conta no 100% do ano.") {
                    ChoiceBar(options: Importance.options, selection: $draft.importance, title: Importance.title)
                }
                dates
                if draft.isRecurring || (draft.deadlineKind == .targetValue && draft.value.checkInWeekly) {
                    CheckRow(title: "Fixar nas missões principais", subtitle: "A missão desta meta entra sempre entre as 3 do dia.", isOn: $draft.isPinned)
                }
                extra
            }
            .padding(Metrics.l)
        }
        .scrollDismissesKeyboard(.immediately)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FormFooter(title: saveTitle, problems: problems, identifier: "goal.save") {
                if let goal = draft.makeGoal(existing: existing, today: today) { onSave(goal) }
            }
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
    }

    private var header: some View {
        HStack(spacing: Metrics.xs) {
            Image(systemName: category.symbol)
            Text("\(category.name.uppercased()) · \(draft.frequency.title.uppercased())")
                .tracking(Typography.labelTracking)
        }
        .font(Typography.label)
        .foregroundStyle(Theme.secondary)
        .accessibilityElement(children: .combine)
    }

    private var placeholder: String {
        return suggestion.frequency == draft.frequency ? suggestion.title : "Ex.: \(draft.frequency.example.replacingOccurrences(of: "Ex.: ", with: ""))"
    }

    // MARK: Recurring

    @ViewBuilder private var recurringFields: some View {
        if draft.frequency == .weekdays {
            FormSection(title: "Dias") { WeekdayPicker(selection: $draft.weekdays) }
        }
        FormSection(title: "Meta \(draft.frequency.periodName)",
                    note: [targetNote, hasStarted ? "Mudanças de alvo ou de dias valem a partir do próximo período." : nil]
                        .compactMap { $0 }.joined(separator: "\n").nilIfEmpty) {
            ChoiceBar(options: TargetKind.allCases, selection: $draft.target, title: \.title)
            switch draft.target {
            case .check:
                EmptyView()
            case .count:
                StepperRow(label: "Vezes \(draft.frequency.periodName)", value: $draft.count, range: 1...50)
                    .padding(.top, Metrics.xs)
            case .quantity:
                HStack(spacing: Metrics.m) {
                    BrandTextField(label: "Quantidade", text: $draft.quantityText, placeholder: "15", keyboard: .decimalPad, mono: true)
                        .frame(maxWidth: 120)
                        .accessibilityIdentifier("goal.quantity")
                    BrandTextField(label: "Unidade", text: $draft.unit, placeholder: "páginas")
                        .accessibilityIdentifier("goal.unit")
                }
            }
        }
        FormSection(title: "Dificuldade", note: "Quanto cada vez faz o atributo subir e o nível avançar.") {
            ChoiceBar(options: Difficulty.allCases, selection: $draft.difficulty, title: \.displayName)
        }
    }

    // MARK: Deadline

    @ViewBuilder private var deadlineFields: some View {
        FormSection(title: "Como medir", note: draft.deadlineKind.explanation) {
            if existing == nil {
                ChoiceBar(options: DeadlineKind.allCases, selection: $draft.deadlineKind, title: \.title)
            }
        }
        switch draft.deadlineKind {
        case .cumulative:
            FormSection(title: "Total") {
                HStack(spacing: Metrics.m) {
                    BrandTextField(label: "Total", text: $draft.totalText, placeholder: "12", keyboard: .decimalPad, mono: true)
                        .frame(maxWidth: 120)
                        .accessibilityIdentifier("goal.total")
                    BrandTextField(label: "Unidade", text: $draft.unit, placeholder: "livros")
                        .accessibilityIdentifier("goal.unit")
                }
            }
        case .targetValue:
            FormSection(title: "Valores") {
                HStack(alignment: .bottom, spacing: Metrics.m) {
                    LabeledField(label: "Atual") {
                        BrandTextField(label: "Atual", text: $draft.initialText, placeholder: "70", keyboard: .decimalPad, mono: true)
                            .accessibilityIdentifier("goal.initial")
                    }
                    LabeledField(label: "Alvo") {
                        BrandTextField(label: "Alvo", text: $draft.targetValueText, placeholder: "75", keyboard: .decimalPad, mono: true)
                            .accessibilityIdentifier("goal.target")
                    }
                    LabeledField(label: "Unidade") {
                        BrandTextField(label: "Unidade", text: $draft.unit, placeholder: "kg")
                    }
                    .frame(maxWidth: 80)
                }
            }
            FormSection(title: "Opções") {
                CheckRow(title: "Usar a média dos últimos 7 dias",
                         subtitle: "O valor atual é a média das medições da semana, para um dia fora da curva não pesar.",
                         isOn: $draft.value.smoothsRecentValues)
                    .accessibilityIdentifier("goal.smooths")
                CheckRow(title: "Lembrete toda semana",
                         subtitle: "Cria uma missão semanal para registrar o valor.", isOn: $draft.value.checkInWeekly)
                    .accessibilityIdentifier("goal.checkIn")
                if draft.value.checkInWeekly {
                    LabeledField(label: "Nome da missão") {
                        BrandTextField(label: "Nome da missão de registro", text: $draft.value.checkInTitle,
                                       placeholder: ValueOptions.neutralCheckInTitle)
                            .accessibilityIdentifier("goal.checkInTitle")
                    }
                }
            }
        case .milestones:
            FormSection(title: "Etapas") {
                ForEach(draft.milestones.indices, id: \.self) { index in
                    HStack(spacing: Metrics.xs) {
                        BrandTextField(label: "Etapa \(index + 1)", text: $draft.milestones[index])
                        if draft.milestones.count > 1 {
                            Button { draft.milestones.remove(at: index) } label: {
                                Image(systemName: "xmark")
                                    .frame(width: Metrics.minTouch, height: Metrics.minTouch)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(PressableStyle())
                            .accessibilityLabel("Remover etapa \(index + 1)")
                        }
                    }
                }
                Button("Adicionar etapa") { draft.milestones.append("") }
                    .buttonStyle(SecondaryButtonStyle())
            }
        }
    }

    // MARK: Dates

    private var dates: some View {
        FormSection(title: "Datas", note: draft.isRecurring ? nil : "A meta conta no 100% do ano do prazo.") {
            if existing == nil && defaultRange.lowerBound > today {
                CheckRow(title: "Começar hoje", subtitle: "Sem isso, a meta começa em \(Formatting.spokenFullDate(defaultRange.lowerBound)).",
                         isOn: Binding(get: { draft.start == today }, set: { draft.start = $0 ? today : defaultRange.lowerBound }))
                    .accessibilityIdentifier("goal.startToday")
            }
            if !hasStarted {
                DayField(label: "Início", day: $draft.start)
            }
            DayField(label: "Prazo", day: $draft.end)
        }
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

extension GoalFormView where Extra == EmptyView {
    init(draft: Binding<GoalDraft>, category: CategoryLabel, suggestion: GoalSuggestion = .neutral, today: DayKey,
         existing: Goal?, saveTitle: String, onSave: @escaping (Goal) -> Void) {
        self.init(draft: draft, category: category, suggestion: suggestion, today: today, existing: existing,
                  saveTitle: saveTitle, onSave: onSave) { EmptyView() }
    }
}
