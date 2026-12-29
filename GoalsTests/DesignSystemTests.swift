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

    @Test func everyAreaHasANameAndAnIcon() {
        #expect(Set(Area.allCases.map(\.displayName)).count == 6)
        #expect(Area.allCases.allSatisfy { UIImage(systemName: $0.symbolName) != nil })
        #expect(Area.allCases.map(\.displayName) == ["Faculdade", "Trabalho", "Academia", "Leitura", "Comida", "Peso"])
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
        let goal = Goal(area: .reading, title: "Ler", start: day, end: day.endOfYear,
                        kind: .recurring(Recurrence(RecurrenceRule(period: .daily, target: .check), from: day), difficulty: .medium))
        let state = GameState(goals: [goal], logs: [LogEntry(timestamp: Date(), day: day, area: .reading, kind: .mission(goal.id))])
        let model = HomeBuilder.model(state: state, today: day, plan: nil, engine: GameEngine())
        let reading = try #require(model.attributes[.reading])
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
