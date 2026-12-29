#if DEBUG
import Backup
import Engine
import Foundation

/// DEBUG only, for UI tests and screenshots: `-uiTestSeed N` fills a fresh test store
/// with N suggested categories (up to 9) and a few fictitious goals.
enum UITestSeed {
    static func count(in args: [String] = ProcessInfo.processInfo.arguments) -> Int? {
        guard args.contains("-uiTestStore"), let i = args.firstIndex(of: "-uiTestSeed"), args.indices.contains(i + 1) else { return nil }
        return Int(args[i + 1]).map { min(max($0, 0), CategoryTemplate.all.count) }
    }

    static func state(categories count: Int, today: DayKey, now: Date) -> GameState {
        let categories = CategoryTemplate.all.prefix(count).enumerated().map { index, template in
            GoalCategory(name: template.name, icon: template.icon, order: index, template: template.key)
        }
        let start = today.adding(days: -20)
        let titles = ["Revisar a aula", "Fechar as tarefas", "Treinar", "Ler"]
        var goals: [Goal] = []
        var logs: [LogEntry] = []
        for (index, category) in categories.prefix(titles.count).enumerated() {
            let target: RecurringTarget = index == 3 ? .quantity(15, unit: "páginas") : .check
            let goal = Goal(category: category.id, title: titles[index], start: start, end: today.endOfYear,
                            kind: .recurring(Recurrence(RecurrenceRule(period: .daily, target: target), from: start), difficulty: .medium))
            goals.append(goal)
            // Some history so the bars are not all empty.
            for offset in stride(from: 1, through: 20, by: index + 2) {
                logs.append(LogEntry(timestamp: now.addingTimeInterval(Double(-offset) * 86_400), day: today.adding(days: -offset),
                                     category: category.id, kind: .mission(goal.id), amount: index == 3 ? 15 : 1))
            }
        }
        // One more, so there is always something in "Extras".
        if let first = categories.first {
            goals.append(Goal(category: first.id, title: "Organizar a semana", start: start, end: today.endOfYear,
                              kind: .recurring(Recurrence(RecurrenceRule(period: .weekly, target: .count(2)), from: start), difficulty: .easy)))
        }
        return GameState(goals: goals, logs: logs, categories: categories)
    }
}
#endif
