import Foundation

/// A calendar day, independent of time zone. Stored as days since 1970-01-01,
/// so arithmetic is exact and never affected by daylight saving.
public struct DayKey: Hashable, Sendable, Strideable, CustomStringConvertible {
    public let ordinal: Int

    public init(ordinal: Int) {
        self.ordinal = ordinal
    }

    public init(year: Int, month: Int, day: Int) {
        precondition((1...12).contains(month), "invalid month \(month)")
        precondition((1...DayKey.daysInMonth(year: year, month: month)).contains(day), "invalid day \(day)")
        self.ordinal = DayKey.daysFromCivil(year: year, month: month, day: day)
    }

    /// Parses `YYYY-MM-DD`.
    public init?(_ string: String) {
        let parts = string.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              (1...12).contains(parts[1]),
              (1...DayKey.daysInMonth(year: parts[0], month: parts[1])).contains(parts[2])
        else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    /// A day far beyond any real goal, used for open-ended ranges.
    public static let distantFuture = DayKey(ordinal: 1_000_000)

    public var year: Int { civil.year }
    public var month: Int { civil.month }
    public var day: Int { civil.day }

    public var weekday: Weekday {
        // 1970-01-01 was a Thursday.
        Weekday(rawValue: ((ordinal % 7) + 7 + 3) % 7 + 1)!
    }

    public func adding(days: Int) -> DayKey {
        DayKey(ordinal: ordinal + days)
    }

    /// Weeks start on Monday.
    public var startOfWeek: DayKey { adding(days: -(weekday.rawValue - 1)) }
    public var endOfWeek: DayKey { startOfWeek.adding(days: 6) }
    public var startOfMonth: DayKey { DayKey(year: year, month: month, day: 1) }
    public var endOfMonth: DayKey {
        let c = civil
        return DayKey(year: c.year, month: c.month, day: DayKey.daysInMonth(year: c.year, month: c.month))
    }
    public var startOfYear: DayKey { DayKey(year: year, month: 1, day: 1) }
    public var endOfYear: DayKey { DayKey(year: year, month: 12, day: 31) }

    public static func yearRange(_ year: Int) -> ClosedRange<DayKey> {
        DayKey(year: year, month: 1, day: 1)...DayKey(year: year, month: 12, day: 31)
    }

    public var description: String {
        let c = civil
        return String(format: "%04d-%02d-%02d", c.year, c.month, c.day)
    }

    // MARK: Strideable

    public func distance(to other: DayKey) -> Int { other.ordinal - ordinal }
    public func advanced(by n: Int) -> DayKey { DayKey(ordinal: ordinal + n) }
    public static func < (lhs: DayKey, rhs: DayKey) -> Bool { lhs.ordinal < rhs.ordinal }

    /// Number of days from `rhs` to `lhs`.
    public static func - (lhs: DayKey, rhs: DayKey) -> Int { lhs.ordinal - rhs.ordinal }

    // MARK: Calendar math (proleptic Gregorian, Howard Hinnant's algorithms)

    public static func isLeapYear(_ year: Int) -> Bool {
        (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
    }

    public static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case 2: return isLeapYear(year) ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    private var civil: (year: Int, month: Int, day: Int) { DayKey.civilFromDays(ordinal) }

    private static func daysFromCivil(year: Int, month: Int, day: Int) -> Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    private static func civilFromDays(_ days: Int) -> (year: Int, month: Int, day: Int) {
        let z = days + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let doe = z - era * 146_097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146_096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        return (yoe + era * 400 + (m <= 2 ? 1 : 0), m, d)
    }
}

/// ISO weekday: Monday is 1, Sunday is 7.
public enum Weekday: Int, CaseIterable, Hashable, Sendable, Comparable {
    case monday = 1, tuesday, wednesday, thursday, friday, saturday, sunday

    public static func < (lhs: Weekday, rhs: Weekday) -> Bool { lhs.rawValue < rhs.rawValue }
}

extension ClosedRange where Bound == DayKey {
    public func intersection(_ other: ClosedRange<DayKey>) -> ClosedRange<DayKey>? {
        let lower = Swift.max(lowerBound, other.lowerBound)
        let upper = Swift.min(upperBound, other.upperBound)
        return lower <= upper ? lower...upper : nil
    }

    public var dayCount: Int { upperBound - lowerBound + 1 }
}
