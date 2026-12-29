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
    }

    let day: DayKey
    /// nil when there is no goal yet.
    let yearPercent: Double?
    let level: Int
    let levelTitle: String
    let respect: Int
    let attributes: [Area: Int]
    let missions: [MissionItem]
}

/// Order: brand and date; year percentage with level and respect; six
/// attribute bars; missions of the day; "Nova meta".
struct HomeView: View {
    let model: HomeModel
    var onToggleMission: (UUID) -> Void = { _ in }
    var onNewGoal: () -> Void = {}
    /// Scrolls to a section when shown (used by the DEBUG gallery for screenshots).
    var initialAnchor: Anchor?

    enum Anchor: String { case attributes, missions, bottom }
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.l) {
                BrandHeader(day: model.day)
                Hairline()
                if let percent = model.yearPercent {
                    YearProgressBlock(percent: percent, level: model.level, levelTitle: model.levelTitle, respect: model.respect)
                } else {
                    NoGoalsBlock()
                }
                VStack(alignment: .leading, spacing: typeSize.prefersStackedRows ? Metrics.m : Metrics.xxs) {
                    SectionLabel("Atributos").id(Anchor.attributes)
                    ForEach(Area.allCases, id: \.self) { area in
                        AttributeRow(area: area, value: model.attributes[area] ?? 0)
                    }
                }
                VStack(alignment: .leading, spacing: Metrics.xs) {
                    SectionLabel("Missões de hoje").id(Anchor.missions)
                    if model.missions.isEmpty {
                        Text("Nenhuma missão para hoje.")
                            .font(Typography.body)
                            .foregroundStyle(Theme.secondary)
                    }
                    ForEach(model.missions) { mission in
                        MissionRow(title: mission.title, area: mission.area, detail: mission.detail, isDone: mission.isDone) {
                            onToggleMission(mission.id)
                        }
                    }
                }
                Button("Nova meta", action: onNewGoal)
                    .buttonStyle(PrimaryButtonStyle())
                    .id(Anchor.bottom)
            }
            .padding(.horizontal, Metrics.l)
            .padding(.vertical, Metrics.m)
        }
        .onAppear {
            if let initialAnchor { proxy.scrollTo(initialAnchor, anchor: initialAnchor == .bottom ? .bottom : .top) }
        }
        }
        .screenStyle()
    }
}
