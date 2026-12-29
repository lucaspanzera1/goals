import SwiftUI
import UIKit

/// Brand palette. The only colors in the app (plus the system red for destructive actions).
enum Palette {
    static let ink = Color(hex: 0x0A0A0A)
    static let graphite = Color(hex: 0x5C5C5C)
    static let mist = Color(hex: 0xD9D9D9)
    static let paper = Color(hex: 0xFFFFFF)
}

/// Semantic colors: what views use. Each one follows the system theme.
enum Theme {
    /// Screen background: paper / ink.
    static let background = Color(light: 0xFFFFFF, dark: 0x0A0A0A)
    /// Main text, filled segments, inverted surfaces: ink / paper.
    static let foreground = Color(light: 0x0A0A0A, dark: 0xFFFFFF)
    /// Secondary text and labels: graphite / mist.
    static let secondary = Color(light: 0x5C5C5C, dark: 0xD9D9D9)
    /// Hairlines and empty segments: mist / graphite.
    static let line = Color(light: 0xD9D9D9, dark: 0x5C5C5C)
}

/// Spacing, lines and shapes.
enum Metrics {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 24
    static let xl: CGFloat = 32
    /// Every line is 1 pt.
    static let hairline: CGFloat = 1
    /// Square corners everywhere.
    static let corner: CGFloat = 0
    static let minTouch: CGFloat = 44
    /// The small mark is used up to this size; larger uses `GoalsMark`.
    static let smallMarkMaxSize: CGFloat = 32
    static let segmentCount = 10
}

/// SF Pro for text, SF Mono for numbers and short labels. All scale with Dynamic Type.
enum Typography {
    static let body = Font.system(.body)
    static let bodyStrong = Font.system(.body).weight(.semibold)
    static let title = Font.system(.title2).weight(.semibold)
    static let caption = Font.system(.footnote)
    /// Short uppercase labels: `ATRIBUTOS`, `NÍVEL 4`.
    static let label = Font.system(.caption, design: .monospaced).weight(.semibold)
    static let number = Font.system(.body, design: .monospaced)
    static let numberStrong = Font.system(.body, design: .monospaced).weight(.semibold)
    /// The year percentage.
    static let heroSize: CGFloat = 56
    static let heroRelativeTo = Font.TextStyle.largeTitle
    static let labelTracking: CGFloat = 0.8
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: 1)
    }

    /// A color that switches with the light / dark theme.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }
}

extension DynamicTypeSize {
    /// From this size on, rows stack vertically so no word is split.
    var prefersStackedRows: Bool { self >= .xxLarge }
}
