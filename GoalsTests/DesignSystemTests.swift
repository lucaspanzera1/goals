import Engine
import SwiftUI
import Testing
@testable import Goals

@Suite("Design system")
struct DesignSystemTests {
    @Test func numbersUseBrazilianFormat() {
        #expect(Formatting.percent(46.2) == "46,2%")
        #expect(Formatting.percent(100) == "100,0%")
        #expect(Formatting.integer(1_620) == "1.620")
        #expect(Formatting.amount(10) == "10")
        #expect(Formatting.amount(2.5) == "2,5")
    }

    @Test func datesAreShortForScreenAndFullForVoiceOver() {
        let day = DayKey(year: 2026, month: 12, day: 29)
        #expect(Formatting.shortDate(day) == "TER 29 DEZ")
        #expect(Formatting.spokenDate(day) == "terça-feira, 29 de dezembro")
        #expect(Formatting.shortDate(DayKey(year: 2027, month: 3, day: 7)) == "DOM 7 MAR")
    }

    @Test func iconCatalogHasAboutSixtyRealOutlinedSymbols() {
        let symbols = IconCatalog.all.map(\.symbol)
        #expect((55...65).contains(symbols.count))
        #expect(Set(symbols).count == symbols.count)
        #expect(IconCatalog.groups.map(\.title) == ["Estudo", "Trabalho", "Corpo", "Comida", "Dinheiro", "Casa", "Lazer", "Pessoas"])
        #expect(symbols.allSatisfy { UIImage(systemName: $0) != nil })
        #expect(!symbols.contains { $0.hasSuffix(".fill") })
        #expect(IconCatalog.all.allSatisfy { !$0.name.isEmpty })
        #expect(UIImage(systemName: IconCatalog.fallback) != nil)
        // Every suggestion uses an icon of the catalog.
        #expect(CategoryTemplate.all.allSatisfy { symbols.contains($0.icon) })
        #expect(CategoryTemplate.all.map(\.name) == ["Faculdade", "Trabalho", "Academia", "Leitura", "Comida", "Peso", "Investimento", "Sono", "Projetos"])
    }

    @Test func iconSearchInPortugueseIgnoresAccents() {
        #expect(IconCatalog.search("dinheiro").flatMap(\.icons).contains { $0.symbol == "banknote" })
        #expect(IconCatalog.search("musica").flatMap(\.icons).contains { $0.symbol == "music.note" })
        #expect(IconCatalog.search("SONO").flatMap(\.icons).contains { $0.symbol == "bed.double" })
        #expect(IconCatalog.search("zzzz").isEmpty)
        #expect(IconCatalog.search("").count == IconCatalog.groups.count)
    }

    @Test func unknownIconsFallBack() {
        #expect(IconCatalog.symbol("not.a.symbol") == IconCatalog.fallback)
        #expect(IconCatalog.symbol("book") == "book")
        #expect(CategoryLabel(name: "X", icon: "nope").symbol == IconCatalog.fallback)
    }

    @Test func moneyIsBrazilian() {
        #expect(Formatting.money(1500) == "R$\u{00A0}1.500")
        #expect(Formatting.money(1500.5) == "R$\u{00A0}1.500,50")
        #expect(Formatting.money(29.03) == "R$\u{00A0}29,03")
        #expect(Formatting.money(0) == "R$\u{00A0}0")
        #expect(Formatting.quantity(300, unit: "R$") == "R$\u{00A0}300")
        #expect(Formatting.quantity(15, unit: "páginas") == "15 páginas")
        #expect(Formatting.progress(0, of: 300, unit: "R$") == "R$\u{00A0}0 de R$\u{00A0}300")
        #expect(Formatting.progress(10, of: 15, unit: "páginas") == "10/15 páginas")
        #expect(Formatting.parseAmount("1.500,50") == 1500.5)
    }

    @Test func brandAssetsAreInTheCatalog() {
        for name in ["GoalsMark", "GoalsMarkSmall", "LaunchMark"] {
            #expect(UIImage(named: name) != nil, "missing \(name)")
        }
        #expect(UIColor(named: "LaunchBackground") != nil)
    }

    @Test func themeColorsFollowTheBrandPalette() {
        func hex(_ color: Color, _ style: UIUserInterfaceStyle) -> String {
            let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
            return String(format: "%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
        }
        #expect(hex(Theme.background, .light) == "FFFFFF" && hex(Theme.background, .dark) == "0A0A0A")
        #expect(hex(Theme.foreground, .light) == "0A0A0A" && hex(Theme.foreground, .dark) == "FFFFFF")
        #expect(hex(Theme.secondary, .light) == "5C5C5C" && hex(Theme.secondary, .dark) == "D9D9D9")
        #expect(hex(Theme.line, .light) == "D9D9D9" && hex(Theme.line, .dark) == "5C5C5C")
    }

    @Test func largeTextStacksRows() {
        #expect(!DynamicTypeSize.large.prefersStackedRows)
        #expect(!DynamicTypeSize.xLarge.prefersStackedRows)
        #expect(DynamicTypeSize.xxLarge.prefersStackedRows)
        #expect(DynamicTypeSize.accessibility3.prefersStackedRows)
    }

    @Test func barsFillInProportionAndAreFullWithTenOfTen() {
        let small = AttributeLevel(exact: 0.2)
        #expect(small.display == 0 && small.fill == 0.2)
        #expect(small.spoken == "0,2 de 10")
        let middle = AttributeLevel(exact: 4.5)
        #expect(middle.fill == 4.5)
        let almost = AttributeLevel(exact: 9.49)
        #expect(almost.display == 9 && almost.fill == 9.49)
        let top = AttributeLevel(exact: 9.5)
        #expect(top.display == 10 && top.fill == 10)
        #expect(top.spoken == "9,5 de 10")
    }

    @Test func homeUsesTheEngineValueForBars() throws {
        let day = DayKey(year: 2027, month: 3, day: 10)
        let goal = Goal(category: .reading, title: "Ler", start: day, end: day.endOfYear,
                        kind: .recurring(Recurrence(RecurrenceRule(period: .daily, target: .check), from: day), difficulty: .medium))
        let state = GameState(goals: [goal], logs: [LogEntry(timestamp: Date(), day: day, category: .reading, kind: .mission(goal.id))],
                              categories: [GoalCategory(id: .reading, name: "Leitura", icon: "book", order: 0)])
        let model = HomeBuilder.model(state: state, today: day, plan: nil, engine: GameEngine())
        let reading = try #require(model.attributes.first { $0.id == .reading }?.level)
        #expect(reading.display == 0)
        #expect(abs(reading.exact - 0.2) < 1e-9) // medium mission: +2 of 100
    }

    @Test func smallFillStaysVisibleInsideTheOutline() {
        // 1 point of 100 = 0.1 of a segment: 1.8 pt of an 18 pt segment, drawn as 2 pt.
        #expect(SegmentBar.fillWidth(amount: 0.1, innerWidth: 18) == 2)
        #expect(SegmentBar.fillWidth(amount: 0, innerWidth: 18) == 0)
        #expect(SegmentBar.fillWidth(amount: 0.5, innerWidth: 18) == 9)
        #expect(SegmentBar.fillWidth(amount: 1, innerWidth: 18) == 18)
        #expect(SegmentBar.fillWidth(amount: 0.05, innerWidth: 1) == 1)
    }
}
