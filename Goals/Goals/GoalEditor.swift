import Engine
import SwiftUI

/// Editing a goal: its fields, progress for goals without missions, and closing.
struct GoalEditor: View {
    let session: GameSession
    let goal: Goal
    @Environment(\.dismiss) private var dismiss
    @State private var draft: GoalDraft
    @State private var amountText = ""
    @State private var confirmRemove = false
    @State private var confirmDelete = false
    @State private var newMission = false

    init(session: GameSession, goal: Goal) {
        self.session = session
        self.goal = goal
        _draft = State(initialValue: GoalDraft(goal: goal))
    }

    private var current: Goal { session.goal(goal.id) ?? goal }
    private var periodNote: String? {
        session.statuses.first { $0.id == goal.id }.flatMap(MissionDetail.shortPeriodNote)
    }

    var body: some View {
        NavigationStack {
            GoalFormView(draft: $draft, category: HomeBuilder.label(of: current.category, in: session.state),
                         suggestion: CategoryTemplate.of(session.category(current.category)?.template)?.goal ?? .neutral,
                         today: session.today, existing: current, saveTitle: "Salvar", onSave: { edited in
                session.save(goal: edited)
                if session.failure == nil { dismiss() }
            }, targetNote: periodNote) {
                VStack(alignment: .leading, spacing: Metrics.l) {
                    progressSection
                    closeSection
                }
            }
            .interactiveDismissDisabled(draft != GoalDraft(goal: current))
            .navigationTitle("Editar meta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseToolbarItem { dismiss() } }
            .sheet(isPresented: $newMission) { MissionEditor(session: session, goal: current) }
        }
        .tint(Theme.foreground)
    }

    // MARK: Progress

    private var progressText: String {
        guard let progress = session.engine.progress(of: current, in: session.state, today: session.today) else { return "—" }
        return Formatting.percent(progress.value * 100)
    }

    @ViewBuilder private var progressSection: some View {
        switch current.kind {
        case .recurring:
            FormSection(title: "Progresso", note: "Cumprimento até hoje, contando 80% como meta completa.") {
                Text(progressText).font(Typography.numberStrong)
            }
        case .cumulative(let total, let unit):
            let sum = session.state.logs.reduce(0.0) { sum, log in
                if case .increment(let id) = log.kind, id == current.id { return sum + log.amount }
                return log.linkedGoalID == current.id ? sum + log.contribution : sum
            }
            FormSection(title: "Progresso", note: "Some aqui ou crie uma missão ligada a esta meta.") {
                Text("\(Formatting.isCurrency(unit) ? Formatting.progress(sum, of: total, unit: unit) : "\(Formatting.amount(sum)) de \(Formatting.quantity(total, unit: unit))") · \(progressText)").font(Typography.number)
                amountEntry(placeholder: "1", button: "Somar") { amount in
                    session.add(QuickLog.increment(goal: current, amount: amount, today: session.today, now: session.now))
                }
                Button("Criar missão ligada") { newMission = true }
                    .buttonStyle(SecondaryButtonStyle())
            }
        case .targetValue(let spec):
            let latest = GoalProgressCalculator.currentValue(of: current.id, spec: spec, logs: session.state.logs, asOf: session.today)
            FormSection(title: "Progresso", note: spec.smoothsRecentValues ? "Atual: média das medições dos últimos 7 dias." : nil) {
                Text("Atual \(Formatting.quantity(latest ?? spec.initial, unit: spec.unit)) · \(progressText)").font(Typography.number)
                amountEntry(placeholder: "Valor", button: "Registrar") { value in
                    session.add(QuickLog.measurement(goal: current, value: value, today: session.today, now: session.now))
                }
            }
        case .milestones(let list):
            FormSection(title: "Etapas feitas", note: "Mudanças nas etapas acima valem depois de salvar.") {
                ForEach(list) { milestone in
                    CheckRow(title: milestone.title, isOn: Binding(
                        get: { milestoneLog(milestone.id) != nil },
                        set: { isOn in
                            if isOn {
                                session.add(QuickLog.milestone(goal: current, milestoneID: milestone.id, today: session.today, now: session.now))
                            } else if let log = milestoneLog(milestone.id) {
                                session.removeLog(id: log.id)
                            }
                        }))
                }
            }
        }
    }

    private func milestoneLog(_ id: UUID) -> LogEntry? {
        session.state.logs.first { if case .milestone(let g, let m) = $0.kind { return g == current.id && m == id } else { return false } }
    }

    private func amountEntry(placeholder: String, button: String, action: @escaping (Double) -> Void) -> some View {
        HStack(spacing: Metrics.m) {
            BrandTextField(label: button, text: $amountText, placeholder: placeholder, keyboard: .decimalPad, mono: true)
                .frame(maxWidth: 140)
            Button(button) {
                guard let amount = Formatting.parseAmount(amountText), amount > 0 else { return }
                action(amount)
                amountText = ""
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled((Formatting.parseAmount(amountText) ?? 0) <= 0)
        }
    }

    // MARK: Closing

    @ViewBuilder private var closeSection: some View {
        let closure = current.closure
        FormSection(title: "Encerrar", note: closureNote(closure)) {
            if closure == nil {
                Button("Arquivar") { close(.archived(on: session.today)) }
                    .buttonStyle(SecondaryButtonStyle())
                Button("Tirar do ano") { confirmRemove = true }
                    .buttonStyle(SecondaryButtonStyle())
                    .confirmationDialog("Tirar esta meta do 100% do ano?", isPresented: $confirmRemove, titleVisibility: .visible) {
                        Button("Tirar do ano") { close(.removedFromYear(on: session.today)) }
                    } message: {
                        Text("Ela sai do progresso e do peso na média. Histórico, atributos e nível ficam. Dá para desfazer.")
                    }
            } else {
                Button("Desfazer encerramento") { close(nil) }
                    .buttonStyle(SecondaryButtonStyle())
            }
            if !session.hasLogs(current.id) {
                Button("Apagar meta") { confirmDelete = true }
                    .buttonStyle(SecondaryButtonStyle())
                    .confirmationDialog("Apagar esta meta?", isPresented: $confirmDelete, titleVisibility: .visible) {
                        Button("Apagar", role: .destructive) {
                            session.deleteGoal(id: current.id)
                            if session.failure == nil { dismiss() }
                        }
                    } message: {
                        Text("Ela ainda não tem registros.")
                    }
            }
        }
    }

    private func closureNote(_ closure: GoalClosure?) -> String {
        switch closure {
        case nil: "Arquivar mantém a meta no 100% com o progresso congelado. Tirar do ano a remove do 100%. Nenhum dos dois dá o bônus de conclusão."
        case .archived(let day): "Arquivada em \(Formatting.fullDate(day)), com o progresso congelado."
        case .removedFromYear(let day): "Fora do 100% do ano desde \(Formatting.fullDate(day))."
        }
    }

    private func close(_ closure: GoalClosure?) {
        var copy = current
        copy.closure = closure
        session.save(goal: copy)
    }
}
