import Engine
import SwiftUI

/// What the Home shows. Built from the engine in stage 4; from demo data in the gallery.
struct HomeModel {
    struct MissionItem: Identifiable {
        let id: UUID
        let title: String
        let area: Area
        let detail: String
        let isDone: Bool
        /// Quantities and measurements: a long press asks for a value.
        var acceptsAmount = false
        var unit: String?
    }

    let day: DayKey
    /// nil when there is no goal yet.
    let yearPercent: Double?
    let level: Int
    let levelTitle: String
    let respect: Int
    let attributes: [Area: Int]
    /// Up to 3 main missions.
    let missions: [MissionItem]
    /// The rest, collapsed under "Extras".
    var extras: [MissionItem] = []
    /// Shown instead of the percentage when goals exist but none counts this year.
    var yearMessage: String?
    /// No goal and no mission yet.
    var isEmpty = false
}

/// Order: brand, date and "+"; year percentage with level and respect; six
/// attribute bars; missions of the day; extras, collapsed. The big "Nova meta"
/// button appears only while there is nothing yet.
struct HomeView: View {
    let model: HomeModel
    var onToggleMission: (UUID) -> Void = { _ in }
    var onNewGoal: () -> Void = {}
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
                        YearProgressBlock(percent: percent, level: model.level, levelTitle: model.levelTitle, respect: model.respect)
                    } else {
                        NoGoalsBlock(message: model.yearMessage)
                    }
                    attributes
                    missions
                    if model.isEmpty {
                        Button("Nova meta", action: onNewGoal)
                            .buttonStyle(PrimaryButtonStyle())
                    }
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

    private var attributes: some View {
        VStack(alignment: .leading, spacing: typeSize.prefersStackedRows ? Metrics.m : 0) {
            SectionLabel("Atributos").id(Anchor.attributes)
            ForEach(Area.allCases, id: \.self) { area in
                AttributeRow(area: area, value: model.attributes[area] ?? 0)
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
            ForEach(model.missions) { row($0) }
            if !model.extras.isEmpty {
                ExtrasHeader(count: model.extras.count, isExpanded: showsExtras) {
                    extrasExpanded = !showsExtras
                }
                if showsExtras {
                    ForEach(model.extras) { row($0) }
                }
            }
        }
    }

    private func row(_ mission: HomeModel.MissionItem) -> some View {
        MissionRow(title: mission.title, area: mission.area, detail: mission.detail, isDone: mission.isDone) {
            onToggleMission(mission.id)
        }
    }
}
