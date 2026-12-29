#if DEBUG
import Engine
import SwiftUI

/// DEBUG-only catalog of tokens, components and screens with fictitious data.
/// Open with the launch argument `-gallery`, or straight to a page with
/// `-gallery <page>` (tokens, components, launch, home-low, home-medium, home-high, home-empty,
/// celebration-day, celebration-milestone, celebration-goal, celebration-level, celebration-many).
/// Home pages accept `-scroll attributes|missions|bottom` and `-extras open`.
struct GalleryView: View {
    enum Page: Hashable {
        case tokens, components, launch, home(HomeDemo), celebration(CelebrationDemo)

        init?(argument: String) {
            switch argument {
            case "tokens": self = .tokens
            case "components": self = .components
            case "launch": self = .launch
            default:
                if argument.hasPrefix("celebration-"), let demo = CelebrationDemo(rawValue: String(argument.dropFirst(12))) {
                    self = .celebration(demo); return
                }
                guard argument.hasPrefix("home-"), let demo = HomeDemo(rawValue: String(argument.dropFirst(5))) else { return nil }
                self = .home(demo)
            }
        }
    }

    @State private var path: [Page]

    init(initialPage: Page? = nil) {
        _path = State(initialValue: initialPage.map { [$0] } ?? [])
    }

    static func fromLaunchArguments() -> GalleryView? {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-gallery") else { return nil }
        let page = args.indices.contains(index + 1) ? Page(argument: args[index + 1]) : nil
        return GalleryView(initialPage: page)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Metrics.s) {
                    BrandHeader(day: DayKey(year: 2026, month: 12, day: 29))
                    SectionLabel("Galeria · só em DEBUG").padding(.top, Metrics.m)
                    link("Tokens", .tokens)
                    link("Componentes", .components)
                    link("Abertura", .launch)
                    ForEach(HomeDemo.allCases) { demo in link("Home · \(demo.title)", .home(demo)) }
                    ForEach(CelebrationDemo.allCases) { demo in link("Celebração · \(demo.rawValue)", .celebration(demo)) }
                }
                .padding(Metrics.l)
            }
            .screenStyle()
            .navigationDestination(for: Page.self) { page in
                switch page {
                case .tokens: TokensPage()
                case .components: ComponentsPage()
                case .launch: LaunchPreview().toolbar(.hidden, for: .navigationBar)
                case .home(let demo):
                    HomeView(model: demo.model, initialAnchor: Self.scrollArgument, extrasInitiallyExpanded: Self.extrasOpen).toolbar(.hidden, for: .navigationBar)
                case .celebration(let demo):
                    CelebrationView(content: demo.content, autoClose: nil) {}.toolbar(.hidden, for: .navigationBar)
                }
            }
        }
        .tint(Theme.foreground)
    }

    private static var scrollArgument: HomeView.Anchor? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-scroll"), args.indices.contains(i + 1) else { return nil }
        return HomeView.Anchor(rawValue: args[i + 1])
    }

    private static var extrasOpen: Bool {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-extras"), args.indices.contains(i + 1) else { return false }
        return args[i + 1] == "open"
    }

    private func link(_ title: String, _ page: Page) -> some View {
        NavigationLink(value: page) { Text(title) }
            .buttonStyle(SecondaryButtonStyle())
    }
}

/// Fictitious celebrations, one per kind, and several moments at once.
enum CelebrationDemo: String, CaseIterable, Identifiable {
    case day, milestone, goal, level, many
    var id: String { rawValue }

    var content: CelebrationContent {
        let day = DayKey(year: 2027, month: 3, day: 10)
        let entrega = Milestone(title: "Entregar o capítulo 2")
        let tcc = Goal(category: CategoryID(), title: "Terminar o TCC", start: day, end: day.endOfYear, kind: .milestones([entrega]))
        let books = Goal(category: CategoryID(), title: "Ler 12 livros", start: day, end: day.endOfYear, kind: .cumulative(total: 12, unit: "livros"))
        let state = GameState(goals: [tcc, books])
        let celebration: Celebration = switch self {
        case .day: Celebration(main: .dayComplete(day), others: [])
        case .milestone: Celebration(main: .milestone(goalID: tcc.id, milestoneID: entrega.id), others: [])
        case .goal: Celebration(main: .goalCompleted(goalID: books.id), others: [])
        case .level: Celebration(main: .levelUp(level: 4), others: [])
        case .many: Celebration(main: .levelUp(level: 5), others: [.goalCompleted(goalID: books.id), .dayComplete(day)])
        }
        return CelebrationContent.make(celebration, in: state)
    }
}

/// The launch screen, drawn with the same assets as the real one.
struct LaunchPreview: View {
    var body: some View {
        Color("LaunchBackground")
            .ignoresSafeArea()
            .overlay { Image("LaunchMark") }
    }
}

private struct TokensPage: View {
    private let swatches: [(String, Color, String)] = [
        ("ink", Palette.ink, "#0A0A0A"), ("graphite", Palette.graphite, "#5C5C5C"),
        ("mist", Palette.mist, "#D9D9D9"), ("paper", Palette.paper, "#FFFFFF"),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.l) {
                SectionLabel("Paleta")
                ForEach(swatches, id: \.0) { name, color, hex in
                    HStack(spacing: Metrics.m) {
                        Rectangle().fill(color).frame(width: 44, height: 44)
                            .overlay(Rectangle().strokeBorder(Theme.line, lineWidth: Metrics.hairline))
                        Text(name).font(Typography.body)
                        Spacer()
                        Text(hex).font(Typography.number)
                    }
                    .foregroundStyle(Theme.foreground)
                }
                SectionLabel("Tipografia")
                Text("SF Pro · texto comum").font(Typography.body)
                Text("SF Pro · título").font(Typography.title)
                Text("RÓTULO SF MONO").font(Typography.label).tracking(Typography.labelTracking)
                Text("46,2% · 1.620 · 4/10").font(Typography.number)
                SectionLabel("Marca")
                HStack(alignment: .bottom, spacing: Metrics.l) {
                    GoalsMarkView(size: 16)
                    GoalsMarkView(size: 32)
                    GoalsMarkView(size: 64)
                    GoalsMarkView(size: 96)
                }
            }
            .foregroundStyle(Theme.foreground)
            .padding(Metrics.l)
        }
        .screenStyle()
        .navigationTitle("Tokens")
    }
}

private struct ComponentsPage: View {
    @State private var done = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.l) {
                SectionLabel("Barra de 10 segmentos")
                ForEach([0.1, 0.2, 3.5, 7.0, 9.6], id: \.self) { SegmentBar(fill: AttributeLevel(exact: $0).fill) }
                SectionLabel("Atributo")
                AttributeRow(category: HomeDemo.label("reading"), level: 4.3)
                SectionLabel("Ano")
                YearProgressBlock(headline: .percent(46.2), level: 6, levelTitle: Levels.title(forLevel: 6), levelProgress: 0.7)
                NoGoalsBlock()
                SectionLabel("Missão (toque para alternar)")
                MissionRow(title: "Ler 15 páginas", category: HomeDemo.label("reading"), detail: done ? "15/15 páginas" : "10/15 páginas", isDone: done) {
                    done.toggle()
                }
                MissionRow(title: "Treinar", category: HomeDemo.label("gym"), detail: "4/4 na semana", isDone: true)
                SectionLabel("Botões")
                Button("Nova meta") {}.buttonStyle(PrimaryButtonStyle())
                Button("Exportar backup") {}.buttonStyle(SecondaryButtonStyle())
            }
            .padding(Metrics.l)
        }
        .screenStyle()
        .navigationTitle("Componentes")
    }
}
#endif
