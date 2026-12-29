import Engine
import SwiftUI

/// Managing categories: the open ones in the user's order (drag to reorder in
/// "Reordenar"), the archived ones, suggestions and "Nova categoria".
struct CategoriesView: View {
    let session: GameSession
    @State private var editing: GoalCategory?
    @State private var creating = false
    @State private var editMode: EditMode = .inactive

    var body: some View {
        List {
            Section {
                ForEach(session.openCategories) { category in
                    row(category)
                }
                .onMove { from, to in
                    var ids = session.openCategories.map(\.id)
                    ids.move(fromOffsets: from, toOffset: to)
                    session.reorder(ids)
                }
            } header: {
                header("Ativas", count: "\(session.openCategories.count) de \(session.balance.maxActiveCategories)")
            } footer: {
                Text("A Home mostra até 6 categorias. Com mais, mostra as 5 primeiras desta ordem e \"Ver todas\".")
                    .font(Typography.caption)
                    .foregroundStyle(Theme.secondary)
            }
            if editMode == .inactive {
                Section {
                    plainRow { OptionRow(title: "Nova categoria", symbol: "plus") { creating = true } }
                        .accessibilityIdentifier("categories.new")
                    ForEach(CategoryTemplate.available(among: session.state.categories)) { template in
                        plainRow {
                            OptionRow(title: template.name, symbol: IconCatalog.symbol(template.icon), badge: "Sugestão") {
                                session.add(template)
                            }
                        }
                        .accessibilityIdentifier("suggestion.\(template.key)")
                    }
                }
                if !session.archivedCategories.isEmpty {
                    Section {
                        ForEach(session.archivedCategories) { category in row(category) }
                    } header: {
                        header("Arquivadas", count: nil)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.editMode, $editMode)
        .foregroundStyle(Theme.foreground)
        .screenStyle()
        .navigationTitle("Categorias")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(editMode == .active ? "OK" : "Reordenar") {
                    withAnimation { editMode = editMode == .active ? .inactive : .active }
                }
                .disabled(session.openCategories.count < 2)
                .accessibilityIdentifier("categories.reorder")
            }
        }
        .sheet(item: $editing) { category in
            NavigationStack {
                CategoryEditor(session: session, category: category) { _ in editing = nil }
                    .navigationTitle("Editar categoria")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { CloseToolbarItem { editing = nil } }
            }
            .tint(Theme.foreground)
            .interactiveDismissDisabled()
        }
        .sheet(isPresented: $creating) {
            NavigationStack {
                CategoryEditor(session: session, category: nil, saveTitle: "Criar categoria") { _ in creating = false }
                    .navigationTitle("Nova categoria")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { CloseToolbarItem { creating = false } }
            }
            .tint(Theme.foreground)
            .interactiveDismissDisabled()
        }
    }

    private func header(_ title: String, count: String?) -> some View {
        HStack {
            SectionLabel(title)
            Spacer()
            if let count {
                Text(count).font(Typography.label).monospacedDigit().foregroundStyle(Theme.secondary)
            }
        }
    }

    private func row(_ category: GoalCategory) -> some View {
        plainRow {
            Button { editing = category } label: {
                HStack(spacing: Metrics.s) {
                    CategoryIcon(icon: category.icon, size: 26)
                    Text(category.name).font(Typography.body)
                    Spacer(minLength: Metrics.xs)
                    switch category.status(on: session.today) {
                    case .paused: badge("Pausada")
                    case .archived: badge("Arquivada")
                    case .active: EmptyView()
                    }
                    if editMode == .inactive {
                        Image(systemName: "chevron.right").font(Typography.caption.weight(.semibold)).accessibilityHidden(true)
                    }
                }
                .foregroundStyle(Theme.foreground)
                .padding(.horizontal, Metrics.m)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .disabled(editMode == .active)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Toque para editar")
            .accessibilityIdentifier("category.\(category.name)")
        }
    }

    private func badge(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Typography.label)
            .tracking(Typography.labelTracking)
            .padding(.horizontal, 4)
            .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
    }

    private func plainRow<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .listRowInsets(EdgeInsets(top: Metrics.xs / 2, leading: Metrics.l, bottom: Metrics.xs / 2, trailing: Metrics.l))
            .listRowSeparator(.hidden)
            .listRowBackground(Theme.background)
    }
}

/// Every open category with its bar, when the Home shows only five.
struct AllCategoriesView: View {
    let session: GameSession
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: typeSize.prefersStackedRows ? Metrics.m : 0) {
                SectionLabel("Atributos")
                ForEach(session.home.attributes) { item in
                    AttributeRow(category: item.category, level: item.level)
                }
            }
            .padding(Metrics.l)
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
        .navigationTitle("Todas as categorias")
        .navigationBarTitleDisplayMode(.inline)
    }
}
