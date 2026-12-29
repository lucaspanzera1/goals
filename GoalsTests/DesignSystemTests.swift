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
}
