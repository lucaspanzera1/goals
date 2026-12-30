import Engine
import SwiftUI

// MARK: - Brand

/// The Goals symbol as a template: ink in light, paper in dark.
/// Up to 32 pt it uses the small drawing, made for small sizes.
struct GoalsMarkView: View {
    var size: CGFloat

    var body: some View {
        Image(size <= Metrics.smallMarkMaxSize ? "GoalsMarkSmall" : "GoalsMark")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundStyle(Theme.foreground)
            .accessibilityHidden(true)
    }
}

/// Small mark, "Goals", the date and, when given, a "+" that creates a goal.
struct BrandHeader: View {
    let day: DayKey
    var onAdd: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var markSize: CGFloat = 20

    var body: some View {
        Group {
            if typeSize.prefersStackedRows {
                VStack(alignment: .leading, spacing: Metrics.xxs) {
                    HStack(spacing: Metrics.xs) { brand; Spacer(minLength: Metrics.xs); addButton }
                    date
                }
            } else {
                HStack(spacing: Metrics.xs) { brand; Spacer(minLength: Metrics.xs); date; addButton }
            }
        }
        .foregroundStyle(Theme.foreground)
        .frame(minHeight: Metrics.minTouch)
    }

    private var brand: some View {
        HStack(spacing: Metrics.xs) {
            GoalsMarkView(size: min(markSize, Metrics.smallMarkMaxSize))
            Text("Goals")
                .font(Typography.bodyStrong)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var date: some View {
        Text(Formatting.shortDate(day))
            .font(Typography.label)
            .tracking(Typography.labelTracking)
            .foregroundStyle(Theme.secondary)
            .accessibilityLabel(Formatting.spokenDate(day))
    }

    @ViewBuilder private var addButton: some View {
        if let onAdd {
            Button(action: onAdd) {
                Image(systemName: "plus")
                    .font(.system(.title3).weight(.medium))
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .frame(minWidth: Metrics.minTouch, minHeight: Metrics.minTouch)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .padding(.trailing, -Metrics.s) // the glyph lines up with the margin; the touch area goes past it
            .accessibilityLabel("Nova meta")
        }
    }
}

/// Collapsed by default: "EXTRAS 4" and a chevron. Count always visible so nothing disappears.
struct ExtrasHeader: View {
    let count: Int
    let isExpanded: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Metrics.xs) {
                Text("EXTRAS")
                    .font(Typography.label)
                    .tracking(Typography.labelTracking)
                Text("\(count)")
                    .font(Typography.label)
                    .monospacedDigit()
                Spacer(minLength: Metrics.xs)
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(Typography.caption.weight(.semibold))
            }
            .foregroundStyle(Theme.foreground)
            .padding(.horizontal, Metrics.m)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTouch)
            .overlay(Rectangle().strokeBorder(Theme.line, lineWidth: Metrics.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Extras, \(count) \(count == 1 ? "missão" : "missões")")
        .accessibilityValue(isExpanded ? "abertas" : "recolhidas")
        .accessibilityHint(isExpanded ? "Toque para recolher" : "Toque para mostrar")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Labels

/// Short uppercase mono label: `ATRIBUTOS`.
struct SectionLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(Typography.label)
            .tracking(Typography.labelTracking)
            .foregroundStyle(Theme.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A 1 pt line across.
struct Hairline: View {
    var body: some View {
        Rectangle().fill(Theme.line).frame(height: Metrics.hairline)
    }
}

// MARK: - Segment bar

/// An attribute as shown: the exact value on the 0...10 scale and the whole number.
struct AttributeLevel: Equatable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    /// 0...10 with decimals (internal value ÷ 10).
    let exact: Double
    /// The number on screen, rounded to nearest (10 from 9.5 up).
    let display: Int

    init(exact: Double, display: Int) {
        self.exact = min(Double(Metrics.segmentCount), max(0, exact))
        self.display = display
    }

    /// Rounds like the engine: to nearest.
    init(exact: Double) {
        self.init(exact: exact, display: min(Metrics.segmentCount, max(0, Int(exact.rounded()))))
    }

    init(integerLiteral value: Int) { self.init(exact: Double(value)) }
    init(floatLiteral value: Double) { self.init(exact: value) }

    /// How much of the bar is filled: the exact value, or full together with 10/10.
    var fill: Double { display >= Metrics.segmentCount ? Double(Metrics.segmentCount) : exact }

    /// `0,2 de 10`, for VoiceOver.
    var spoken: String {
        "\(exact.formatted(.number.precision(.fractionLength(1)).locale(Formatting.locale))) de \(Metrics.segmentCount)"
    }
}

/// Ten square segments filled up to `fill` (0...10): whole segments in the
/// foreground color and the current one in proportion. Empty parts have a
/// 1 pt outline in the secondary color.
struct SegmentBar: View {
    let fill: Double
    var total: Int = Metrics.segmentCount
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 12

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<total, id: \.self) { index in
                let amount = min(1, max(0, fill - Double(index)))
                Rectangle()
                    .strokeBorder(amount >= 1 ? Theme.foreground : Theme.secondary, lineWidth: Metrics.hairline)
                    .overlay {
                        // The fill sits inside the outline, so a small value is never hidden by it.
                        GeometryReader { geo in
                            let inset = Metrics.hairline
                            let inner = CGSize(width: max(0, geo.size.width - 2 * inset), height: max(0, geo.size.height - 2 * inset))
                            Rectangle()
                                .fill(Theme.foreground)
                                .frame(width: Self.fillWidth(amount: amount, innerWidth: inner.width), height: inner.height)
                                .offset(x: inset, y: inset)
                        }
                    }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }

    /// Smallest fill drawn for a value above zero, so 1 point of 100 still shows.
    static let minVisibleFill: CGFloat = 2

    static func fillWidth(amount: Double, innerWidth: CGFloat) -> CGFloat {
        guard amount > 0, innerWidth > 0 else { return 0 }
        return min(innerWidth, max(minVisibleFill, innerWidth * amount))
    }
}

/// Name and icon of a category, as shown next to bars and missions.
struct CategoryLabel: Hashable {
    let name: String
    let icon: String

    /// The icon to draw: unknown ones become the default.
    var symbol: String { IconCatalog.symbol(icon) }
}

/// Icon, category name, segment bar and `4/10`.
struct AttributeRow: View {
    let category: CategoryLabel
    let level: AttributeLevel
    @Environment(\.dynamicTypeSize) private var typeSize
    // The icon stops growing at XXXL, leaving room for the name.
    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = 22
    @ScaledMetric(relativeTo: .body) private var nameWidth: CGFloat = 92

    var body: some View {
        Group {
            if typeSize.prefersStackedRows {
                // Name close to its own bar; the list adds more space between categories.
                VStack(alignment: .leading, spacing: Metrics.xxs) {
                    HStack(spacing: Metrics.xs) { icon; name; Spacer(); score }
                    SegmentBar(fill: level.fill)
                }
            } else {
                HStack(spacing: Metrics.s) {
                    icon
                    name.frame(width: nameWidth, alignment: .leading)
                    SegmentBar(fill: level.fill)
                    score
                }
            }
        }
        .frame(minHeight: Metrics.minTouch)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category.name)
        .accessibilityValue(level.spoken)
    }

    private var icon: some View {
        Image(systemName: category.symbol)
            .font(Typography.body)
            .frame(width: min(iconWidth, 34))
            .foregroundStyle(Theme.foreground)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var name: some View {
        // Names are short: shrink a little rather than split them.
        Text(category.name)
            .font(Typography.body)
            .foregroundStyle(Theme.foreground)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    /// Always as wide as "10/10", so every bar has the same length.
    private var score: some View {
        Text("\(Metrics.segmentCount)/\(Metrics.segmentCount)")
            .font(Typography.number)
            .hidden()
            .overlay(alignment: .trailing) {
                Text("\(level.display)/\(Metrics.segmentCount)")
                    .font(Typography.number)
                    .foregroundStyle(Theme.foreground)
            }
            .fixedSize()
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

// MARK: - Year progress

/// The year percentage, big, with the level, its title and a thin bar to the next level beside it.
struct YearProgressBlock: View {
    enum Headline: Equatable {
        case percent(Double)
        /// Goals started in the last days of the year count from January 1 of `year`.
        case warmUp(year: Int, daysLeft: Int)
    }

    let headline: Headline
    let level: Int
    let levelTitle: String
    /// 0...1, share of the way to the next level.
    let levelProgress: Double
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize: CGFloat = Typography.heroSize

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.m) { hero; Spacer(minLength: 0); details }
            VStack(alignment: .leading, spacing: Metrics.s) { hero; details }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(headlineSpoken)
        .accessibilityValue("Nível \(level), \(levelTitle). \(LevelBar.spoken(levelProgress))")
    }

    private var headlineSpoken: String {
        switch headline {
        case .percent(let percent): "Ano \(Formatting.percent(percent)) completo"
        case .warmUp(let year, let days): "Aquecimento para \(year). \(WarmUpText.daysLeft(days))"
        }
    }

    @ViewBuilder private var hero: some View {
        switch headline {
        case .percent(let percent):
            VStack(alignment: .leading, spacing: Metrics.xxs) {
                SectionLabel("Ano")
                Text(Formatting.percent(percent))
                    .font(.system(size: heroSize, weight: .bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .foregroundStyle(Theme.foreground)
            }
            .fixedSize(horizontal: true, vertical: false)
        case .warmUp(let year, let days):
            VStack(alignment: .leading, spacing: Metrics.xxs) {
                SectionLabel("Ano")
                Text("Aquecimento\npara \(String(year))")
                    .font(.system(.title, weight: .bold))
                    .foregroundStyle(Theme.foreground)
                    .fixedSize(horizontal: false, vertical: true)
                Text(WarmUpText.daysLeft(days).uppercased())
                    .font(Typography.label)
                    .tracking(Typography.labelTracking)
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Metrics.xs) {
            Text("NÍVEL \(level)")
                .font(Typography.numberStrong)
                .foregroundStyle(Theme.foreground)
            Text(levelTitle)
                .font(Typography.caption)
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            LevelBar(progress: levelProgress)
                .padding(.top, Metrics.xxs)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A thin line to the next level: the outline in the secondary color, the progress in the foreground.
struct LevelBar: View {
    let progress: Double
    @ScaledMetric(relativeTo: .body) private var width: CGFloat = 112

    var body: some View {
        let share = min(1, max(0, progress))
        Rectangle()
            .fill(Theme.line)
            .frame(width: width, height: 2)
            .overlay(alignment: .leading) {
                Rectangle().fill(Theme.foreground).frame(width: share > 0 ? max(2, width * share) : 0, height: 2)
            }
            .accessibilityHidden(true)
    }

    /// `40% do caminho até o próximo nível`.
    static func spoken(_ progress: Double) -> String {
        "\(Int((min(1, max(0, progress)) * 100).rounded()))% do caminho até o próximo nível"
    }
}

enum WarmUpText {
    /// `Faltam 3 dias`, `Falta 1 dia`.
    static func daysLeft(_ days: Int) -> String {
        days == 1 ? "Falta 1 dia" : "Faltam \(days) dias"
    }
}

/// Invitation shown instead of a percentage when there is no goal.
struct NoGoalsBlock: View {
    /// Replaces the invitation when goals exist but none counts this year.
    var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.xs) {
            SectionLabel("Ano")
            Text(message ?? "Crie sua primeira meta para começar a contar o ano.")
                .font(message == nil ? Typography.title : Typography.body)
                .foregroundStyle(Theme.foreground)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Missions

/// A mission of the day. Done: colors inverted. One tap toggles.
struct MissionRow: View {
    let title: String
    let category: CategoryLabel
    let detail: String
    let isDone: Bool
    var action: () -> Void = {}
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var checkSize: CGFloat = CheckSquare.baseSize

    var body: some View {
        Button(action: action) {
            Group {
                if typeSize.prefersStackedRows {
                    // Large text: stack so no word is split.
                    // Box centered on the title's first line; category and progress start where the title starts.
                    HStack(alignment: .top, spacing: Metrics.s) {
                        Text(verbatim: "A")
                            .font(Typography.body)
                            .hidden()
                            .frame(width: checkSize)
                            .overlay { CheckSquare(isOn: isDone, color: rowForeground) }
                        VStack(alignment: .leading, spacing: Metrics.xs) {
                            titleText
                            categoryLine
                            detailText
                        }
                    }
                } else {
                    HStack(alignment: .center, spacing: Metrics.s) {
                        CheckSquare(isOn: isDone, color: rowForeground)
                        VStack(alignment: .leading, spacing: 2) {
                            titleText
                            categoryLine
                        }
                        Spacer(minLength: Metrics.xs)
                        // Progress on one line ("R$ 0 de R$ 300"); the title wraps instead.
                        detailText.lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    }
                }
            }
            .foregroundStyle(rowForeground)
            .padding(.horizontal, Metrics.m)
            .padding(.vertical, Metrics.s)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTouch, alignment: .leading)
            .background(isDone ? Theme.foreground : Theme.background)
            .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(category.name)")
        .accessibilityValue(isDone ? (detail == MissionRow.doneDetail ? "concluída" : "concluída, \(detail)") : (detail.isEmpty ? "a fazer" : detail))
        .accessibilityAddTraits(isDone ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(isDone ? "Toque para desfazer" : "Toque para concluir")
    }

    /// Shown on a done "fiz / não fiz" mission; before that, nothing.
    static let doneDetail = "Feita"

    private var rowForeground: Color { isDone ? Theme.background : Theme.foreground }

    private var titleText: some View {
        Text(title)
            .font(Typography.body)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var categoryLine: some View {
        HStack(spacing: Metrics.xs) {
            Image(systemName: category.symbol)
            Text(category.name.uppercased())
                .tracking(Typography.labelTracking)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .font(Typography.label)
        .opacity(0.8)
    }

    private var detailText: some View {
        Text(detail)
            .font(Typography.number)
            .monospacedDigit()
    }
}

/// Square checkbox drawn with 1 pt lines.
struct CheckSquare: View {
    let isOn: Bool
    let color: Color
    static let baseSize: CGFloat = 22
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = CheckSquare.baseSize

    var body: some View {
        Rectangle()
            .strokeBorder(color, lineWidth: Metrics.hairline)
            .frame(width: size, height: size)
            .overlay {
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.6, weight: .bold))
                        .foregroundStyle(color)
                }
            }
    }
}

// MARK: - Buttons

/// Filled, inverted: the main action of a screen.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.bodyStrong)
            .foregroundStyle(Theme.background)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTouch + 8)
            .padding(.horizontal, Metrics.m)
            .background(Theme.foreground)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// 1 pt outline: secondary actions.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.body)
            .foregroundStyle(Theme.foreground)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTouch, alignment: .leading)
            .padding(.horizontal, Metrics.m)
            .overlay(Rectangle().strokeBorder(Theme.foreground, lineWidth: Metrics.hairline))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

/// Dims slightly while pressed; no scale or shadow.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - Screen

extension View {
    /// Brand background and tint for a whole screen.
    func screenStyle() -> some View {
        background(Theme.background.ignoresSafeArea())
            .tint(Theme.foreground)
    }
}
