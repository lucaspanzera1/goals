import SwiftUI

/// "Ver todas · 9" under the bars when there are more categories than the Home shows.
struct SeeAllRow: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Metrics.xs) {
                Text("VER TODAS")
                    .font(Typography.label)
                    .tracking(Typography.labelTracking)
                Text("\(count)")
                    .font(Typography.label)
                    .monospacedDigit()
                Spacer(minLength: Metrics.xs)
                Image(systemName: "chevron.right")
                    .font(Typography.caption.weight(.semibold))
            }
            .foregroundStyle(Theme.foreground)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTouch)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ver todas as \(count) categorias")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("home.seeAll")
    }
}

/// Suggested categories as square buttons, three per row; one tap adds.
struct SuggestionGrid: View {
    let templates: [CategoryTemplate]
    let onAdd: (CategoryTemplate) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: -Metrics.hairline), count: typeSize.prefersStackedRows ? 1 : 3)
        LazyVGrid(columns: columns, spacing: -Metrics.hairline) {
            ForEach(templates) { template in
                Button { onAdd(template) } label: {
                    VStack(spacing: Metrics.xs) {
                        Image(systemName: IconCatalog.symbol(template.icon))
                            .font(.system(.title3))
                            .frame(height: 28)
                        Text(template.name)
                            .font(Typography.caption)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(Theme.foreground)
                    .padding(.vertical, Metrics.s)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Adicionar \(template.name)")
                .accessibilityIdentifier("suggestion.\(template.key)")
            }
        }
    }
}

/// A category's icon in a square, as used in lists and the picker.
struct CategoryIcon: View {
    let icon: String
    var size: CGFloat = 22

    var body: some View {
        Image(systemName: IconCatalog.symbol(icon))
            .font(.system(size: size * 0.8))
            .frame(width: size, height: size)
            .foregroundStyle(Theme.foreground)
            .accessibilityLabel(IconCatalog.name(icon))
    }
}
