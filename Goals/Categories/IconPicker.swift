import SwiftUI

/// About sixty outlined SF Symbols in groups, with search in Portuguese.
struct IconPicker: View {
    @Binding var selection: String
    @State private var query = ""
    @Environment(\.dismiss) private var dismiss
    @ScaledMetric(relativeTo: .body) private var cell: CGFloat = 52

    var body: some View {
        NavigationStack {
            ScrollView {
                let groups = IconCatalog.search(query)
                VStack(alignment: .leading, spacing: Metrics.l) {
                    if groups.isEmpty {
                        Text("Nenhum ícone para “\(query)”.")
                            .font(Typography.body)
                            .foregroundStyle(Theme.secondary)
                    }
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: Metrics.xs) {
                            SectionLabel(group.title)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: cell), spacing: -Metrics.hairline)], spacing: -Metrics.hairline) {
                                ForEach(group.icons) { icon in iconButton(icon) }
                            }
                        }
                    }
                }
                .padding(Metrics.l)
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Buscar: livro, dinheiro, sono…")
            .foregroundStyle(Theme.foreground)
            .screenStyle()
            .navigationTitle("Ícone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseToolbarItem { dismiss() } }
        }
        .tint(Theme.foreground)
    }

    private func iconButton(_ icon: IconCatalog.Icon) -> some View {
        let chosen = icon.symbol == selection
        return Button {
            selection = icon.symbol
            dismiss()
        } label: {
            Image(systemName: icon.symbol)
                .font(.system(.title3))
                .frame(maxWidth: .infinity, minHeight: cell)
                .foregroundStyle(chosen ? Theme.background : Theme.foreground)
                .background(chosen ? Theme.foreground : Theme.background)
                .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(icon.name)
        .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("icon.\(icon.symbol)")
    }
}
