#if DEBUG
import Engine
import Foundation

/// Fictitious data that exercises every field of the backup. DEBUG only:
/// for tests and previews, never shipped as real data.
public enum SampleState {
    public static func rich() -> GameState {
        func day(_ y: Int, _ m: Int, _ d: Int) -> DayKey { DayKey(year: y, month: m, day: d) }
        func at(_ day: DayKey, _ minute: Int) -> Date {
            Timestamps.date(milliseconds: Int64(day.ordinal) * 86_400_000 + Int64(minute) * 60_000 + 123)
        }
        let id = { (n: Int) in UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", n))! }
        let jan4 = day(2027, 1, 4)
        let cat = { (key: String) in LegacyAreas.id(forKey: key)! }

        var reading = Recurrence(RecurrenceRule(period: .daily, target: .quantity(15, unit: "páginas")), from: day(2027, 1, 1))
        reading.change(to: RecurrenceRule(period: .daily, target: .quantity(20, unit: "páginas")), on: day(2027, 2, 10))
        var gym = Recurrence(RecurrenceRule(period: .weekly, target: .count(4)), from: day(2027, 1, 1))
        gym.change(to: RecurrenceRule(period: .weekdays([.monday, .wednesday, .friday]), target: .check), on: day(2027, 3, 3))

        let goals = [
            Goal(id: id(1), category: cat("reading"), title: "Ler todo dia", start: day(2027, 1, 1), end: day(2027, 12, 31),
                 importance: 3, kind: .recurring(reading, difficulty: .medium), isPinned: true),
            Goal(id: id(2), category: cat("gym"), title: "Treinar", start: day(2027, 1, 1), end: day(2027, 12, 31),
                 kind: .recurring(gym, difficulty: .hard),
                 pauses: [DayRange(start: day(2027, 2, 1), end: day(2027, 2, 7)), DayRange(start: day(2027, 6, 1))]),
            Goal(id: id(3), category: cat("reading"), title: "12 livros", start: day(2027, 1, 1), end: day(2027, 12, 31),
                 importance: 1, kind: .cumulative(total: 12, unit: "livros")),
            Goal(id: id(4), category: cat("weight"), title: "Ganhar peso", start: day(2027, 1, 1), end: day(2027, 6, 30),
                 kind: .targetValue(TargetValueSpec(initial: 68.4, target: 74, unit: "kg",
                                                    checkIn: Recurrence(RecurrenceRule(period: .weekly, target: .check), from: day(2027, 1, 1)),
                                                    smoothsRecentValues: true, checkInTitle: "Registrar peso"))),
            Goal(id: id(5), category: cat("college"), title: "TCC", start: day(2027, 2, 1), end: day(2027, 11, 30),
                 kind: .milestones([Milestone(id: id(51), title: "Projeto", weight: 1), Milestone(id: id(52), title: "Defesa", weight: 3)])),
            Goal(id: id(6), category: cat("food"), title: "Marmita", start: day(2027, 1, 1), end: day(2027, 12, 31),
                 kind: .recurring(Recurrence(RecurrenceRule(period: .monthly, target: .count(8)), from: day(2027, 1, 1)), difficulty: .easy),
                 closure: .archived(on: day(2027, 3, 1))),
            Goal(id: id(7), category: cat("work"), title: "Curso", start: day(2027, 1, 1), end: day(2027, 12, 31),
                 kind: .cumulative(total: 40, unit: "horas"), closure: .removedFromYear(on: day(2027, 4, 1))),
        ]
        let missions = [
            Mission(id: id(10), category: cat("reading"), title: "Terminar um livro", difficulty: .hard,
                    schedule: .recurring(Recurrence(RecurrenceRule(period: .monthly, target: .check), from: jan4)),
                    createdOn: jan4, goalID: id(3), contribution: 1),
            Mission(id: id(11), category: cat("work"), title: "Entregar relatório", difficulty: .medium,
                    schedule: .once(due: day(2027, 1, 15)), createdOn: jan4),
            Mission(id: id(12), category: cat("work"), title: "Antiga", difficulty: .easy, schedule: .once(due: nil),
                    createdOn: jan4, archivedOn: day(2027, 2, 1), isPinned: true),
        ]
        let logs = [
            LogEntry(id: id(100), timestamp: at(jan4, 600), day: jan4, category: cat("reading"), kind: .mission(id(1)), amount: 10, difficulty: .medium),
            LogEntry(id: id(101), timestamp: at(jan4, 900), day: jan4, category: cat("reading"), kind: .mission(id(1)), amount: 5.5, difficulty: .medium),
            LogEntry(id: id(102), timestamp: at(jan4, 700), day: jan4, category: cat("gym"), kind: .mission(id(2)), amount: 1, difficulty: .hard),
            LogEntry(id: id(103), timestamp: at(jan4, 720), day: jan4, category: cat("weight"), kind: .measurement(goalID: id(4)), amount: 68.9, difficulty: .easy),
            LogEntry(id: id(104), timestamp: at(day(2027, 2, 2), 800), day: day(2027, 2, 2), category: cat("college"),
                     kind: .milestone(goalID: id(5), milestoneID: id(51)), amount: 1, difficulty: .medium),
            LogEntry(id: id(105), timestamp: at(day(2027, 1, 20), 1300), day: day(2027, 1, 20), category: cat("reading"),
                     kind: .mission(id(10)), amount: 1, difficulty: .hard, linkedGoalID: id(3), contribution: 1),
            LogEntry(id: id(106), timestamp: at(day(2027, 1, 21), 100), day: day(2027, 1, 20), category: cat("work"),
                     kind: .increment(goalID: id(7)), amount: 2.5, difficulty: .medium),
        ]
        return GameState(
            goals: goals, missions: missions, logs: logs,
            dayPlans: [DayPlan(day: jan4, missionIDs: [id(1), id(2), id(11)]), DayPlan(day: day(2027, 1, 5), missionIDs: [id(4)])],
            categories: LegacyAreas.categories(pauses: [
                "college": [DayRange(start: day(2027, 1, 1), end: day(2027, 1, 31))], "work": [DayRange(start: day(2027, 7, 1))],
            ]) + [GoalCategory(id: CategoryID(id(900)), name: "Investimento", icon: "chart.line.uptrend.xyaxis", order: 6,
                                  archivedOn: day(2027, 5, 1))]
        )
    }
}
#endif
