import Engine
import SwiftUI

/// What the Home shows. Built from the engine in stage 4; from demo data in the gallery.
struct HomeModel {
    struct MissionItem: Identifiable {
        let id: UUID
        let title: String
        let category: CategoryLabel
        let detail: String
        let isDone: Bool
        /// Quantities and measurements: a long press asks for a value.
        var acceptsAmount = false
        var unit: String?
        /// `Semana curta: 3 em vez de 4`, when the period target is reduced.
        var periodNote: String?
    }

    struct AttributeItem: Identifiable {
        let id: CategoryID
        let category: CategoryLabel
        let level: AttributeLevel
    }

    let day: DayKey
    /// nil when there is no goal yet.
    let yearPercent: Double?
    let level: Int
    let levelTitle: String
    /// 0...1 to the next level.
    let levelProgress: Double
    /// Categories not archived, in the user's order.
    let attributes: [AttributeItem]
    /// Up to 3 main missions.
    let missions: [MissionItem]
    /// The rest, collapsed under "Extras".
    var extras: [MissionItem] = []
    /// Shown instead of the percentage when goals exist but none counts this year.
    var yearMessage: String?
    /// Every active goal is warming up for next year.
    var warmUp: (year: Int, daysLeft: Int)?
    /// No goal and no mission yet.
    var isEmpty = false
    /// While there is no goal: suggestions not added yet, one tap each.
    var suggestions: [CategoryTemplate] = []
}

/// Order: brand, date and "+"; year percentage with the level; the attribute
/// bars of the categories (all up to six, otherwise five and "Ver todas");
/// missions of the day; extras, collapsed. With no category yet, suggestions
/// take the place of the bars. The big "Nova meta" button appears only while there is no goal.
struct HomeView: View {
    let model: HomeModel
    var onToggleMission: (UUID) -> Void = { _ in }
    var onNewGoal: () -> Void = {}
    /// Long press on a quantity or measurement: type a value.
    var onEnterAmount: ((HomeModel.MissionItem) -> Void)?
    /// Puts an extra in the place of a main mission.
    var onSwap: ((_ main: UUID, _ extra: UUID) -> Void)?
    var onEdit: ((UUID) -> Void)?
    var onOpenGoals: (() -> Void)?
    var onOpenSettings: (() -> Void)?
    var onOpenCategories: (() -> Void)?
    /// More than six categories: the Home shows five and "Ver todas".
    var onShowAllCategories: (() -> Void)?
    /// Empty state: suggestions added with one tap, or a new category.
    var onAddSuggestion: ((CategoryTemplate) -> Void)?
    var onNewCategory: (() -> Void)?
    /// Scrolls to a section when shown (used by the DEBUG gallery for screenshots).
    var initialAnchor: Anchor?
    var extrasInitiallyExpanded = false

    enum Anchor: String { case attributes, missions, bottom }
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var extrasExpanded: Bool?

    private var showsExtras: Bool { extrasExpanded ?? extrasInitiallyExpanded }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.m) {
                    BrandHeader(day: model.day, onAdd: onNewGoal)
                    if let percent = model.yearPercent {
                        YearProgressBlock(headline: .percent(percent), level: model.level, levelTitle: model.levelTitle,
                                          levelProgress: model.levelProgress)
                    } else if let warmUp = model.warmUp {
                        YearProgressBlock(headline: .warmUp(year: warmUp.year, daysLeft: warmUp.daysLeft),
                                          level: model.level, levelTitle: model.levelTitle, levelProgress: model.levelProgress)
                    } else {
                        NoGoalsBlock(message: model.yearMessage)
                    }
                    if !model.attributes.isEmpty {
                        attributes
                    }
                    if model.isEmpty {
                        suggestions
                    }
                    missions
                    if model.isEmpty && !model.attributes.isEmpty {
                        Button("Nova meta", action: onNewGoal)
                            .buttonStyle(PrimaryButtonStyle())
                    }
                    footer
                    Color.clear.frame(height: 0).id(Anchor.bottom)
                }
                .padding(.horizontal, Metrics.l)
                .padding(.bottom, Metrics.m)
            }
            .onAppear {
                if let initialAnchor { proxy.scrollTo(initialAnchor, anchor: initialAnchor == .bottom ? .bottom : .top) }
            }
        }
        .screenStyle()
    }

    /// Up to `homeLimit` categories all show; with more, the first ones and "Ver todas".
    static let homeLimit = 6

    /// What fits on the Home: all of them up to the limit, otherwise one less, to leave room for "Ver todas".
    static func shown<Item>(_ items: [Item]) -> (items: [Item], seeAll: Bool) {
        items.count <= homeLimit ? (items, false) : (Array(items.prefix(homeLimit - 1)), true)
    }

    private var shownAttributes: [HomeModel.AttributeItem] { Self.shown(model.attributes).items }

    private var attributes: some View {
        VStack(alignment: .leading, spacing: typeSize.prefersStackedRows ? Metrics.m : 0) {
            SectionLabel("Atributos").id(Anchor.attributes)
            ForEach(shownAttributes) { item in
                AttributeRow(category: item.category, level: item.level)
            }
            if Self.shown(model.attributes).seeAll {
                SeeAllRow(count: model.attributes.count) { onShowAllCategories?() }
            }
        }
    }

    /// First use: the app starts with no category, only suggestions.
    private var suggestions: some View {
        VStack(alignment: .leading, spacing: Metrics.xs) {
            SectionLabel(model.attributes.isEmpty ? "Categorias" : "Mais categorias")
            Text(model.attributes.isEmpty ? "Escolha as categorias da sua vida. Dá para mudar depois." : "Toque para adicionar.")
                .font(Typography.body)
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if !model.suggestions.isEmpty {
                SuggestionGrid(templates: model.suggestions) { onAddSuggestion?($0) }
            }
            if let onNewCategory {
                OptionRow(title: "Nova categoria", symbol: "plus", action: onNewCategory)
                    .accessibilityIdentifier("home.newCategory")
            }
        }
    }

    private var missions: some View {
        VStack(alignment: .leading, spacing: Metrics.xs) {
            SectionLabel("Missões de hoje").id(Anchor.missions)
            if model.missions.isEmpty {
                Text(model.isEmpty ? "As missões aparecem aqui quando você cria uma meta." : "Nenhuma missão principal para hoje.")
                    .font(Typography.body)
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(model.missions) { row($0, isMain: true) }
            if !model.extras.isEmpty {
                ExtrasHeader(count: model.extras.count, isExpanded: showsExtras) {
                    extrasExpanded = !showsExtras
                }
                .accessibilityIdentifier("home.extras")
                if showsExtras {
                    ForEach(model.extras) { row($0, isMain: false) }
                }
            }
        }
    }

    @ViewBuilder private var footer: some View {
        if onOpenGoals != nil || onOpenSettings != nil || onOpenCategories != nil {
            VStack(spacing: Metrics.xs) {
                if let onOpenGoals {
                    OptionRow(title: "Metas e missões", symbol: "list.bullet", action: onOpenGoals)
                }
                if let onOpenCategories, !model.attributes.isEmpty {
                    OptionRow(title: "Categorias", symbol: "square.grid.2x2", action: onOpenCategories)
                }
                if let onOpenSettings {
                    OptionRow(title: "Ajustes", symbol: "gearshape", action: onOpenSettings)
                }
            }
            .padding(.top, Metrics.m)
        }
    }

    private func row(_ mission: HomeModel.MissionItem, isMain: Bool) -> some View {
        MissionRow(title: mission.title, category: mission.category, detail: mission.detail, isDone: mission.isDone) {
            onToggleMission(mission.id)
        }
        .contextMenu {
            if let note = mission.periodNote {
                // An empty titled Section is dropped by the menu; a Text shows as a plain line.
                Section { Text(note) }
            }
            if mission.acceptsAmount, let onEnterAmount {
                Button("Informar valor", systemImage: "number") { onEnterAmount(mission) }
            }
            if let onSwap {
                let others = isMain ? model.extras : model.missions
                if !others.isEmpty {
                    Menu(isMain ? "Trocar por" : "Pôr no lugar de", systemImage: "arrow.left.arrow.right") {
                        ForEach(others) { other in
                            Button(other.title) { isMain ? onSwap(mission.id, other.id) : onSwap(other.id, mission.id) }
                        }
                    }
                }
            }
            if let onEdit {
                Button("Editar", systemImage: "pencil") { onEdit(mission.id) }
            }
        }
        .accessibilityAction(named: "Informar valor") {
            if mission.acceptsAmount { onEnterAmount?(mission) }
        }
        .accessibilityAction(named: "Editar") { onEdit?(mission.id) }
    }
}
