import Engine
import SwiftUI

/// Creating or editing a category: name and icon; for an existing one also
/// pause, archive and delete, with the reason when an action is not possible.
struct CategoryEditor: View {
    let session: GameSession
    /// nil: a new category.
    let category: GoalCategory?
    var saveTitle = "Salvar"
    let onSave: (GoalCategory) -> Void
    @State private var name: String
    @State private var icon: String
    @State private var pickingIcon = false
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss

    init(session: GameSession, category: GoalCategory?, saveTitle: String = "Salvar", onSave: @escaping (GoalCategory) -> Void) {
        self.session = session
        self.category = category
        self.saveTitle = saveTitle
        self.onSave = onSave
        _name = State(initialValue: category?.name ?? "")
        _icon = State(initialValue: category?.icon ?? "")
    }

    private var draft: GoalCategory {
        var c = category ?? GoalCategory(name: "", icon: "", order: (session.state.categories.map(\.order).max() ?? -1) + 1)
        c.name = name
        c.icon = icon
        return c
    }

    private var problems: [String] {
        var list = session.problems(saving: draft)
        if icon.isEmpty { list.append("Escolha um ícone.") }
        return list
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.l) {
                FormSection(title: "Nome", note: "\(CategoryRules.normalizedName(name).count) de \(session.balance.categoryNameMaxLength) caracteres") {
                    BrandTextField(label: "Nome da categoria", text: $name, placeholder: "Ex.: Investimento")
                        .accessibilityIdentifier("category.name")
                }
                FormSection(title: "Ícone") {
                    Button { pickingIcon = true } label: {
                        HStack(spacing: Metrics.s) {
                            if icon.isEmpty {
                                Image(systemName: "questionmark.square.dashed").font(.system(.title2)).frame(width: 32, height: 32)
                                Text("Escolher ícone").font(Typography.body)
                            } else {
                                CategoryIcon(icon: icon, size: 32)
                                Text(IconCatalog.name(icon)).font(Typography.body)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(Typography.caption.weight(.semibold))
                        }
                        .foregroundStyle(Theme.foreground)
                        .padding(.horizontal, Metrics.m)
                        .frame(minHeight: 56)
                        .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(icon.isEmpty ? "Escolher ícone" : "Ícone: \(IconCatalog.name(icon))")
                    .accessibilityHint("Abre a lista de ícones")
                    .accessibilityIdentifier("category.icon")
                }
                if let category { stateSection(category) }
            }
            .padding(Metrics.l)
        }
        .scrollDismissesKeyboard(.immediately)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FormFooter(title: saveTitle, problems: problems, identifier: "category.save") { save() }
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
        .sheet(isPresented: $pickingIcon) {
            IconPicker(selection: $icon)
        }
        .confirmationDialog("Apagar \(category?.name ?? "")?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Apagar", role: .destructive) {
                if let category { session.deleteCategory(category.id) }
                dismiss()
            }
        } message: {
            Text("A categoria não tem metas, missões nem registros. Isso não pode ser desfeito.")
        }
    }

    private func save() {
        guard problems.isEmpty else { return }
        if category == nil {
            guard let created = session.addCategory(name: name, icon: icon) else { return }
            onSave(created)
        } else {
            session.save(category: draft)
            if session.failure == nil, let saved = session.category(draft.id) { onSave(saved) }
        }
    }

    @ViewBuilder private func stateSection(_ category: GoalCategory) -> some View {
        let current = session.category(category.id) ?? category
        let status = current.status(on: session.today)
        FormSection(title: "Estado", note: stateNote(status)) {
            if status == .archived {
                OptionRow(title: "Desarquivar", symbol: "tray.and.arrow.up") { session.unarchive(category.id) }
            } else {
                if status == .paused {
                    OptionRow(title: "Retomar", symbol: "play") { session.resume(category.id) }
                } else {
                    OptionRow(title: "Pausar", symbol: "pause") { session.pause(category.id) }
                        .accessibilityIdentifier("category.pause")
                }
                OptionRow(title: "Arquivar", symbol: "archivebox") { session.archive(category.id); dismiss() }
                    .disabled(!session.canArchive(category.id))
                    .opacity(session.canArchive(category.id) ? 1 : 0.4)
                    .accessibilityIdentifier("category.archive")
                if !session.canArchive(category.id) {
                    Text("Para arquivar, encerre antes as metas e missões ativas desta categoria (arquive, conclua ou tire do ano).")
                        .font(Typography.caption)
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if session.canDelete(category.id) {
                Button("Apagar categoria", role: .destructive) { confirmDelete = true }
                    .font(Typography.body)
                    .frame(minHeight: Metrics.minTouch)
            } else {
                Text("Só dá para apagar uma categoria sem metas, missões nem registros. Esta pode ser arquivada.")
                    .font(Typography.caption)
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func stateNote(_ status: CategoryStatus) -> String {
        switch status {
        case .active: "Pausada, a categoria não perde pontos e suas metas e missões param. Arquivada, ela sai da Home."
        case .paused: "Pausada: não perde pontos, e suas metas e missões estão paradas."
        case .archived: "Arquivada: fora da Home. O histórico continua guardado."
        }
    }
}
