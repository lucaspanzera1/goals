import SwiftUI

/// Types a value for a mission: another amount than the one-tap default, or a measurement.
struct AmountSheet: View {
    let item: HomeModel.MissionItem
    let onSave: (Double) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    private var amount: Double? { Formatting.parseAmount(text).flatMap { $0 > 0 ? $0 : nil } }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Metrics.l) {
                HStack(spacing: Metrics.xs) {
                    Image(systemName: item.category.symbol)
                    Text(item.category.name.uppercased()).tracking(Typography.labelTracking)
                }
                .font(Typography.label)
                .foregroundStyle(Theme.secondary)
                Text(item.title).font(Typography.title)
                HStack(alignment: .lastTextBaseline, spacing: Metrics.s) {
                    // Money: R$ before the number, as it is read.
                    if Formatting.isCurrency(item.unit) { Text(Formatting.currencyUnit).font(Typography.body) }
                    BrandTextField(label: "Valor", text: $text, placeholder: Formatting.isCurrency(item.unit) ? "0,00" : "0",
                                   keyboard: .decimalPad, mono: true)
                        .focused($focused)
                        .accessibilityIdentifier("amount.field")
                    if let unit = item.unit, !Formatting.isCurrency(unit) { Text(unit).font(Typography.body) }
                }
                Button("Registrar") {
                    guard let amount else { return }
                    onSave(amount)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(amount == nil)
                .opacity(amount == nil ? 0.4 : 1)
                .accessibilityIdentifier("amount.save")
                Spacer()
            }
            .padding(Metrics.l)
            .foregroundStyle(Theme.foreground)
            .screenStyle()
            .toolbar { CloseToolbarItem { dismiss() } }
            .onAppear { focused = true }
        }
        .tint(Theme.foreground)
        .presentationDetents([.medium, .large])
    }
}
