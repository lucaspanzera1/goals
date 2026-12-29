import Foundation
import Testing
@testable import Engine

@Suite("DayKey")
struct DayKeyTests {
    @Test func roundTripsCivilDates() {
        let key = DayKey(year: 2026, month: 12, day: 29)
        #expect(key.year == 2026 && key.month == 12 && key.day == 29)
        #expect(key.description == "2026-12-29")
        #expect(DayKey("2026-12-29") == key)
        #expect(DayKey("2026-02-30") == nil)
        #expect(DayKey(ordinal: 0).description == "1970-01-01")
    }

    @Test func weekdaysAndWeeksStartOnMonday() {
        let tuesday = DayKey(year: 2026, month: 12, day: 29)
        #expect(tuesday.weekday == .tuesday)
        #expect(tuesday.startOfWeek == DayKey(year: 2026, month: 12, day: 28))
        #expect(tuesday.endOfWeek == DayKey(year: 2027, month: 1, day: 3))
        #expect(DayKey(year: 2027, month: 1, day: 1).weekday == .friday)
        #expect(DayKey(ordinal: -1).weekday == .wednesday)
    }

    @Test func monthsAndLeapYears() {
        #expect(DayKey(year: 2028, month: 2, day: 10).endOfMonth == DayKey(year: 2028, month: 2, day: 29))
        #expect(DayKey(year: 2027, month: 2, day: 10).endOfMonth == DayKey(year: 2027, month: 2, day: 28))
        #expect(DayKey.yearRange(2027).dayCount == 365)
        #expect(DayKey.yearRange(2028).dayCount == 366)
    }

    @Test func arithmeticCrossesYearBoundary() {
        let newYearsEve = DayKey(year: 2026, month: 12, day: 31)
        #expect(newYearsEve.adding(days: 1) == DayKey(year: 2027, month: 1, day: 1))
        #expect(DayKey(year: 2027, month: 1, day: 1) - newYearsEve == 1)
    }

    @Test func rangeIntersection() {
        let a = DayKey(year: 2027, month: 1, day: 1)...DayKey(year: 2027, month: 1, day: 10)
        let b = DayKey(year: 2027, month: 1, day: 5)...DayKey(year: 2027, month: 1, day: 20)
        #expect(a.intersection(b) == DayKey(year: 2027, month: 1, day: 5)...DayKey(year: 2027, month: 1, day: 10))
        let c = DayKey(year: 2027, month: 2, day: 1)...DayKey(year: 2027, month: 2, day: 2)
        #expect(a.intersection(c) == nil)
    }
}

@Suite("DayCalendar")
struct DayCalendarTests {
    let saoPaulo = TimeZone(identifier: "America/Sao_Paulo")!

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = saoPaulo
        return cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    @Test func dayTurnsAtThreeAM() {
        let calendar = DayCalendar(timeZone: saoPaulo)
        #expect(calendar.dayKey(for: date(2027, 3, 10, 2, 59)) == DayKey(year: 2027, month: 3, day: 9))
        #expect(calendar.dayKey(for: date(2027, 3, 10, 3, 0)) == DayKey(year: 2027, month: 3, day: 10))
        #expect(calendar.dayKey(for: date(2027, 3, 10, 23, 59)) == DayKey(year: 2027, month: 3, day: 10))
    }

    @Test func yearTurnsAtThreeAMOnJanuaryFirst() {
        let calendar = DayCalendar(timeZone: saoPaulo)
        #expect(calendar.dayKey(for: date(2027, 1, 1, 0, 30)) == DayKey(year: 2026, month: 12, day: 31))
        #expect(calendar.dayKey(for: date(2027, 1, 1, 3, 0)) == DayKey(year: 2027, month: 1, day: 1))
    }

    @Test func startHourIsConfigurable() {
        let midnight = DayCalendar(timeZone: saoPaulo, dayStartHour: 0)
        #expect(midnight.dayKey(for: date(2027, 3, 10, 0, 30)) == DayKey(year: 2027, month: 3, day: 10))
        #expect(midnight.start(of: DayKey(year: 2027, month: 3, day: 10)) == date(2027, 3, 10, 0))
        #expect(DayCalendar(timeZone: saoPaulo).start(of: DayKey(year: 2027, month: 3, day: 10)) == date(2027, 3, 10, 3))
    }

    @Test func fixedClockIsInjected() {
        let clock: any GameClock = FixedClock(date(2027, 1, 1, 2))
        #expect(DayCalendar(timeZone: saoPaulo).dayKey(for: clock.now) == DayKey(year: 2026, month: 12, day: 31))
    }
}
