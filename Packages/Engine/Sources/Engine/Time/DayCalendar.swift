import Foundation

/// Converts instants into `DayKey`s. The game day starts at `dayStartHour`
/// local time (03:00 by default), so 02:59 still belongs to the previous day.
public struct DayCalendar: Sendable {
    public var timeZone: TimeZone
    public var dayStartHour: Int

    public init(timeZone: TimeZone, dayStartHour: Int = GameBalance.standard.dayStartHour) {
        precondition((0...23).contains(dayStartHour), "dayStartHour must be 0...23")
        self.timeZone = timeZone
        self.dayStartHour = dayStartHour
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    public func dayKey(for date: Date) -> DayKey {
        let c = calendar.dateComponents([.year, .month, .day, .hour], from: date)
        let key = DayKey(year: c.year!, month: c.month!, day: c.day!)
        return c.hour! < dayStartHour ? key.adding(days: -1) : key
    }

    /// The instant the given game day begins.
    public func start(of day: DayKey) -> Date {
        let components = DateComponents(year: day.year, month: day.month, day: day.day, hour: dayStartHour)
        return calendar.date(from: components)!
    }
}
