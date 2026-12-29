import Engine
import SwiftUI

// Form building blocks in the brand style: square, 1 pt lines, 44 pt targets.

/// A labeled block of a form.
struct FormSection<Content: View>: View {
    let title: String
    var note: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.xs) {
            SectionLabel(title)
            content
            if let note {
                Text(note)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Text field with a 1 pt underline.
struct BrandTextField: View {
    let label: String
    @Binding var text: String
    var placeholder: String?
    var keyboard: UIKeyboardType = .default
    var mono = false

    var body: some View {
        VStack(spacing: 0) {
            TextField(label, text: $text, prompt: Text(placeholder ?? label).foregroundStyle(Theme.secondary))
                .font(mono ? Typography.number : Typography.body)
                .keyboardType(keyboard)
                .foregroundStyle(Theme.foreground)
                .frame(minHeight: Metrics.minTouch)
                .accessibilityLabel(label)
            Rectangle().fill(Theme.foreground).frame(height: Metrics.hairline)
        }
    }
}

/// A fixed caption above a field, so side-by-side fields say which is which even when filled.
struct LabeledField<Field: View>: View {
    let label: String
    @ViewBuilder let field: Field

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.xs) {
            Text(label.uppercased())
                .font(Typography.label)
                .tracking(Typography.labelTracking)
                .foregroundStyle(Theme.secondary)
                .accessibilityHidden(true)
            field
        }
    }
}

/// Equal-width square options; the chosen one is inverted. Stacks with large text.
struct ChoiceBar<Value: Hashable>: View {
    let options: [Value]
    @Binding var selection: Value
    let title: (Value) -> String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.prefersStackedRows ? AnyLayout(VStackLayout(spacing: -Metrics.hairline)) : AnyLayout(HStackLayout(spacing: -Metrics.hairline))
        layout {
            ForEach(options, id: \.self) { option in
                let isOn = option == selection
                Button { selection = option } label: {
                    Text(title(option))
                        .font(Typography.body)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Metrics.xs)
                        .frame(maxWidth: .infinity, minHeight: Metrics.minTouch)
                        .foregroundStyle(isOn ? Theme.background : Theme.foreground)
                        .background(isOn ? Theme.foreground : Theme.background)
                        .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityAddTraits(isOn ? [.isSelected] : [])
            }
        }
    }
}

/// Outline row that leads somewhere: icon, title, optional subtitle, chevron.
struct OptionRow: View {
    let title: String
    var subtitle: String?
    var symbol: String?
    var badge: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Metrics.s) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(Typography.body)
                        .frame(width: 28)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Metrics.xs) {
                        Text(title).font(Typography.body)
                        if let badge {
                            Text(badge.uppercased())
                                .font(Typography.label)
                                .tracking(Typography.labelTracking)
                                .padding(.horizontal, 4)
                                .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                        }
                    }
                    if let subtitle {
                        Text(subtitle)
                            .font(Typography.caption)
                            .foregroundStyle(Theme.secondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Metrics.xs)
                Image(systemName: "chevron.right")
                    .font(Typography.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Theme.foreground)
            .padding(.horizontal, Metrics.m)
            .padding(.vertical, Metrics.s)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTouch + 8, alignment: .leading)
            .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }
}

/// `−  4  +` with square 44 pt buttons.
struct StepperRow: View {
    let label: String
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        HStack(spacing: 0) {
            square("minus", enabled: value > range.lowerBound) { value -= 1 }
                .accessibilityLabel("Menos")
            Text("\(value)")
                .font(Typography.numberStrong)
                .frame(minWidth: 64, minHeight: Metrics.minTouch)
                .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                .padding(.horizontal, -Metrics.hairline)
            square("plus", enabled: value < range.upperBound) { value += 1 }
                .accessibilityLabel("Mais")
        }
        .foregroundStyle(Theme.foreground)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if value < range.upperBound { value += 1 }
            case .decrement: if value > range.lowerBound { value -= 1 }
            @unknown default: break
            }
        }
    }

    private func square(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(Typography.body.weight(.semibold))
                .frame(width: Metrics.minTouch, height: Metrics.minTouch)
                .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }
}

/// Square checkbox and a title; the whole row toggles.
struct CheckRow: View {
    let title: String
    var subtitle: String?
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(alignment: .top, spacing: Metrics.s) {
                CheckSquare(isOn: isOn, color: Theme.foreground)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Typography.body)
                    if let subtitle {
                        Text(subtitle).font(Typography.caption).foregroundStyle(Theme.secondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .foregroundStyle(Theme.foreground)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTouch, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityHint(subtitle ?? "")
        .accessibilityValue(isOn ? "ativado" : "desativado")
        .accessibilityAddTraits(.isButton)
    }
}

/// Seven square day toggles, Monday first.
struct WeekdayPicker: View {
    @Binding var selection: Set<Weekday>
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Metrics.xxs), count: typeSize.prefersStackedRows ? 4 : 7)
        LazyVGrid(columns: columns, spacing: Metrics.xxs) {
            ForEach(Weekday.allCases, id: \.self) { day in
                let isOn = selection.contains(day)
                Button {
                    if isOn { selection.remove(day) } else { selection.insert(day) }
                } label: {
                    Text(Formatting.weekday(day))
                        .font(Typography.label)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: Metrics.minTouch)
                        .foregroundStyle(isOn ? Theme.background : Theme.foreground)
                        .background(isOn ? Theme.foreground : Theme.background)
                        .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(Formatting.weekdayName(day))
                .accessibilityAddTraits(isOn ? [.isSelected] : [])
            }
        }
    }
}

/// A date chosen with the system compact picker, stored as a `DayKey`.
struct DayField: View {
    let label: String
    @Binding var day: DayKey
    var range: ClosedRange<DayKey>?

    var body: some View {
        HStack {
            Text(label).font(Typography.body)
            Spacer()
            if let range {
                DatePicker(label, selection: binding, in: DayDates.date(range.lowerBound)...DayDates.date(range.upperBound), displayedComponents: .date)
                    .labelsHidden()
            } else {
                DatePicker(label, selection: binding, displayedComponents: .date)
                    .labelsHidden()
            }
        }
        .foregroundStyle(Theme.foreground)
        .frame(minHeight: Metrics.minTouch)
        .environment(\.locale, Formatting.locale)
    }

    private var binding: Binding<Date> {
        Binding(get: { DayDates.date(day) }, set: { day = DayDates.day($0) })
    }
}

/// Noon of a game day in the local calendar, for system date pickers.
enum DayDates {
    static func date(_ day: DayKey) -> Date {
        Calendar.current.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12))!
    }

    static func day(_ date: Date) -> DayKey {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return DayKey(year: c.year!, month: c.month!, day: c.day!)
    }
}

/// Problems listed under a form, in the secondary color.
struct ProblemList: View {
    let problems: [String]

    var body: some View {
        if !problems.isEmpty {
            VStack(alignment: .leading, spacing: Metrics.xxs) {
                ForEach(problems, id: \.self) { problem in
                    Text("— \(problem)")
                        .font(Typography.caption)
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

extension Difficulty {
    var displayName: String {
        switch self {
        case .easy: "Fácil"
        case .medium: "Média"
        case .hard: "Difícil"
        }
    }
}

enum Importance {
    static let options = [1, 2, 3]
    static func title(_ value: Int) -> String {
        switch value {
        case 1: "Baixa"
        case 3: "Alta"
        default: "Média"
        }
    }
}

/// A choice among many, as an outline row that opens a system menu.
struct MenuField<Value: Hashable>: View {
    let label: String
    let options: [Value]
    @Binding var selection: Value
    let title: (Value) -> String

    var body: some View {
        Menu {
            Picker(label, selection: $selection) {
                ForEach(options, id: \.self) { Text(title($0)).tag($0) }
            }
        } label: {
            HStack {
                Text(title(selection)).font(Typography.body)
                Spacer(minLength: Metrics.xs)
                Image(systemName: "chevron.up.chevron.down")
                    .font(Typography.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Theme.foreground)
            .padding(.horizontal, Metrics.m)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTouch)
            .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
            .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
        .accessibilityValue(title(selection))
    }
}

/// The main button of a form, fixed at the bottom inside the safe area. While
/// the keyboard is up, an "OK" above it closes the keyboard (number pads have no return key).
struct FormFooter: View {
    let title: String
    let problems: [String]
    var identifier = "form.save"
    let action: () -> Void
    @State private var keyboardShown = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.s) {
            if keyboardShown {
                HStack {
                    Spacer()
                    Button("OK") { KeyboardDismiss.now() }
                        .font(Typography.bodyStrong)
                        .foregroundStyle(Theme.foreground)
                        .frame(minWidth: Metrics.minTouch, minHeight: Metrics.minTouch)
                        .contentShape(Rectangle())
                        .accessibilityIdentifier("keyboard.done")
                }
            }
            ProblemList(problems: problems)
            Button(title, action: action)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!problems.isEmpty)
                .opacity(problems.isEmpty ? 1 : 0.4)
                .accessibilityIdentifier(identifier)
        }
        .padding(.horizontal, Metrics.l)
        .padding(.top, Metrics.s)
        .padding(.bottom, Metrics.s)
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            // Reaches the screen's bottom edge so the scrolling form never shows below the button.
            Theme.background.ignoresSafeArea(edges: .bottom).overlay(alignment: .top) { Hairline() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardShown = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardShown = false }
    }
}

enum KeyboardDismiss {
    @MainActor static func now() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

/// Close (X) on the right of a sheet's navigation bar; back stays on the left.
struct CloseToolbarItem: ToolbarContent {
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: action) {
                Image(systemName: "xmark")
            }
            .accessibilityLabel("Fechar")
            .accessibilityIdentifier("form.close")
        }
    }
}
