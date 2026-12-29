import Foundation

/// Timestamps are kept to whole milliseconds so they survive JSON exactly.
public enum Timestamps {
    public static func milliseconds(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    public static func date(milliseconds: Int64) -> Date {
        Date(timeIntervalSince1970: Double(milliseconds) / 1000)
    }

    /// The instant the app should store for a new log.
    public static func normalized(_ date: Date) -> Date {
        Self.date(milliseconds: milliseconds(date))
    }
}
