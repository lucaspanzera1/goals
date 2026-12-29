/// Ready-made values for the creation forms.
public enum GoalDefaults {
    /// Today until December 31. In the last `endOfYearWindowDays` days of the
    /// year, January 1 to December 31 of the next year (the user may still pick today).
    public static func dateRange(today: DayKey, balance: GameBalance = .standard) -> ClosedRange<DayKey> {
        let daysLeftAfterToday = today.endOfYear - today
        if daysLeftAfterToday < balance.endOfYearWindowDays {
            return DayKey.yearRange(today.year + 1)
        }
        return today...today.endOfYear
    }

    /// Suggested weigh-in: once a week.
    public static func weighInRule() -> RecurrenceRule {
        RecurrenceRule(period: .weekly, target: .check)
    }

    public static func missionDifficulty(balance: GameBalance = .standard) -> Difficulty {
        balance.defaultMissionDifficulty
    }
}
