import Engine
import Foundation

/// Number and date formats in Brazilian Portuguese, independent of device settings.
enum Formatting {
    static let locale = Locale(identifier: "pt_BR")

    /// `46,2%`
    static func percent(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(locale)) + "%"
    }

    /// `1.620`
    static func integer(_ value: Int) -> String {
        value.formatted(.number.locale(locale))
    }

    /// `10/15` or `2,5/5`
    static func amount(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).locale(locale))
    }

    /// Unit that marks money: shown before the number, with cents only when not whole.
    static let currencyUnit = "R$"

    static func isCurrency(_ unit: String?) -> Bool {
        unit?.trimmingCharacters(in: .whitespaces) == currencyUnit
    }

    /// `R$ 1.500,00` (non-breaking space, so it never wraps).
    static func money(_ value: Double) -> String {
        let cents = (value * 100).rounded()
        let whole = cents.truncatingRemainder(dividingBy: 100) == 0
        return currencyUnit + "\u{00A0}" + value.formatted(.number.precision(.fractionLength(whole ? 0 : 2)).locale(locale))
    }

    /// `15 páginas`, `R$ 300,00` or `15`.
    static func quantity(_ value: Double, unit: String?) -> String {
        if isCurrency(unit) { return money(value) }
        let unit = unit?.trimmingCharacters(in: .whitespaces) ?? ""
        return unit.isEmpty ? amount(value) : "\(amount(value)) \(unit)"
    }

    /// `10/15 páginas` or `R$ 100,00 de R$ 300,00`.
    static func progress(_ done: Double, of target: Double, unit: String?) -> String {
        if isCurrency(unit) { return "\(money(done)) de \(money(target))" }
        let unit = unit?.trimmingCharacters(in: .whitespaces) ?? ""
        return "\(amount(done))/\(amount(target))" + (unit.isEmpty ? "" : " \(unit)")
    }

    private static let weekdays = ["SEG", "TER", "QUA", "QUI", "SEX", "SÁB", "DOM"]
    private static let months = ["JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"]
    private static let weekdayNames = ["segunda-feira", "terça-feira", "quarta-feira", "quinta-feira", "sexta-feira", "sábado", "domingo"]
    private static let monthNames = ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto",
                                     "setembro", "outubro", "novembro", "dezembro"]

    /// `TER 29 DEZ`
    static func shortDate(_ day: DayKey) -> String {
        "\(weekdays[day.weekday.rawValue - 1]) \(day.day) \(months[day.month - 1])"
    }

    /// `terça-feira, 29 de dezembro`, for VoiceOver.
    static func spokenDate(_ day: DayKey) -> String {
        "\(weekdayNames[day.weekday.rawValue - 1]), \(day.day) de \(monthNames[day.month - 1])"
    }

    /// `SEG`
    static func weekday(_ weekday: Weekday) -> String { weekdays[weekday.rawValue - 1] }

    static func weekdayName(_ weekday: Weekday) -> String { weekdayNames[weekday.rawValue - 1] }

    /// `31 DEZ 2027`
    static func fullDate(_ day: DayKey) -> String {
        "\(day.day) \(months[day.month - 1]) \(day.year)"
    }

    /// `31 de dezembro de 2027`, for VoiceOver.
    static func spokenFullDate(_ day: DayKey) -> String {
        "\(day.day) de \(monthNames[day.month - 1]) de \(day.year)"
    }

    /// Reads `2,5`, `2.5` or `1.620,5`. Nil if it is not a number.
    static func parseAmount(_ text: String) -> Double? {
        var t = text.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return nil }
        if t.contains(",") {
            t = t.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        }
        return Double(t)
    }
}
