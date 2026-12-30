import Engine
import Foundation
import Testing
@testable import Goals

@MainActor
@Suite("Session: daily use")
struct SessionTests {
    let start = DayKey(year: 2027, month: 1, day: 1)
    let end = DayKey(year: 2027, month: 12, day: 31)

    /// 2027-03-10 (Wednesday) at 10:00 local time.
    func clock(hour: Int = 10, day: Int = 10) -> FixedClock {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return FixedClock(calendar.date(from: DateComponents(year: 2027, month: 3, day: day, hour: hour, minute: 0))!)
    }

    func settings() -> AppSettings {
        AppSettings(defaults: UserDefaults(suiteName: "tests-\(UUID().uuidString)")!)
    }

    func makeSession(clock: FixedClock? = nil, settings: AppSettings? = nil) throws -> GameSession {
        let store = try GameStore.withTestCategories()
        return GameSession(store: store, state: GameState(), clock: clock ?? self.clock(), settings: settings ?? self.settings())
    }

    func recurring(_ title: String, _ category: CategoryID, _ period: PeriodKind, _ target: RecurringTarget) -> Goal {
        Goal(category: category, title: title, start: start, end: end,
             kind: .recurring(Recurrence(RecurrenceRule(period: period, target: target), from: start), difficulty: .medium))
    }

    @Test func threeMissionsAreThreeTapsAndAreSaved() throws {
        let session = try makeSession()
        session.save(goal: recurring("Levar marmita", .food, .daily, .check))
        session.save(goal: recurring("Treinar", .gym, .weekly, .count(4)))
        session.save(goal: recurring("Ler", .reading, .daily, .quantity(15, unit: "páginas")))
        #expect(session.home.missions.count == 3)

        for mission in session.home.missions { session.tap(missionID: mission.id) }

        #expect(session.home.missions.allSatisfy { $0.isDone })
        let stored = try session.store.loadState()
        #expect(stored.logs.count == 3)
        #expect(stored.goals.count == 3)
        #expect(session.engine.snapshot(of: session.state, today: session.today).respect > 0)
    }

    @Test func secondTapUndoes() throws {
        let session = try makeSession()
        session.save(goal: recurring("Levar marmita", .food, .daily, .check))
        let id = try #require(session.home.missions.first?.id)
        session.tap(missionID: id)
        session.tap(missionID: id)
        #expect(try session.store.loadState().logs.isEmpty)
        #expect(session.home.missions.first?.isDone == false)
    }

    @Test func planIsKeptAndOnlyFreeSlotsAreFilled() throws {
        let session = try makeSession()
        session.save(goal: recurring("A", .food, .daily, .check))
        session.save(goal: recurring("B", .gym, .daily, .check))
        let firstTwo = try #require(session.plan?.missionIDs)
        #expect(firstTwo.count == 2)
        session.save(goal: recurring("C", .college, .daily, .check))
        session.save(goal: recurring("D", .work, .daily, .check))
        let plan = try #require(session.plan?.missionIDs)
        #expect(plan.count == 3)
        #expect(Array(plan.prefix(2)) == firstTwo)
        #expect(session.home.extras.count == 1)
        #expect(try session.store.loadState().dayPlans.count == 1)
    }

    @Test func swappingPutsAnExtraInTheMainList() throws {
        let session = try makeSession()
        for (title, category) in [("A", CategoryID.food), ("B", .gym), ("C", .college), ("D", .work)] {
            session.save(goal: recurring(title, category, .daily, .check))
        }
        let main = try #require(session.home.missions.first?.id)
        let extra = try #require(session.home.extras.first?.id)
        session.swap(main: main, with: extra)
        #expect(session.home.missions.first?.id == extra)
        #expect(session.home.extras.contains { $0.id == main })
    }

    @Test func dayChangesAtTheChosenHour() throws {
        let settings = settings()
        let session = try makeSession(clock: clock(hour: 2, day: 11), settings: settings)
        #expect(session.today == DayKey(year: 2027, month: 3, day: 10))
        session.dayStartHour = 0
        #expect(session.today == DayKey(year: 2027, month: 3, day: 11))
        #expect(settings.dayStartHour == 0)
    }

    @Test func weighInAsksForAValue() throws {
        let session = try makeSession()
        let goal = Goal(category: .weight, title: "Pesagem", start: start, end: end,
                        kind: .targetValue(TargetValueSpec(initial: 60, target: 66, unit: "kg",
                                                           checkIn: Recurrence(GoalDefaults.weighInRule(), from: start), smoothsRecentValues: true)))
        session.save(goal: goal)
        let item = try #require(session.home.missions.first)
        #expect(item.acceptsAmount && item.unit == "kg")
        #expect(session.tap(missionID: item.id) == .needsValue)
        session.log(missionID: item.id, amount: 61.4)
        #expect(session.home.missions.first?.isDone == true)
    }

    @Test func warmUpUntilTheDayTurnsAtThreeOnJanuaryFirst() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> FixedClock {
            FixedClock(calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!)
        }
        let goal = Goal(category: .reading, title: "Ler", start: DayKey(year: 2026, month: 12, day: 29), end: DayKey(year: 2027, month: 12, day: 31),
                        kind: .recurring(Recurrence(RecurrenceRule(period: .daily, target: .check), from: DayKey(year: 2026, month: 12, day: 29)), difficulty: .medium))
        let store = try GameStore.withTestCategories()
        try store.save(goal: goal)
        let state = try store.loadState()

        let dec29 = GameSession(store: store, state: state, clock: at(2026, 12, 29, 10), settings: settings())
        #expect(dec29.home.warmUp?.year == 2027 && dec29.home.warmUp?.daysLeft == 3)
        #expect(dec29.home.yearPercent == nil)
        dec29.tap(missionID: goal.id)
        #expect(dec29.engine.snapshot(of: dec29.state, today: dec29.today).respect == 35) // 20 for the mission + 15 for the complete day

        let night = GameSession(store: store, state: try store.loadState(), clock: at(2027, 1, 1, 2, 59), settings: settings())
        #expect(night.today == DayKey(year: 2026, month: 12, day: 31))
        #expect(night.home.warmUp?.daysLeft == 1)

        let morning = GameSession(store: store, state: try store.loadState(), clock: at(2027, 1, 1, 3), settings: settings())
        #expect(morning.today == DayKey(year: 2027, month: 1, day: 1))
        #expect(morning.home.warmUp == nil)
        #expect(morning.home.yearPercent == 0)
    }

    @Test func goalsOnlyForNextYearExplainTheEmptyPercentage() throws {
        let session = try makeSession()
        session.save(goal: Goal(category: .reading, title: "12 livros", start: DayKey(year: 2028, month: 1, day: 1),
                                end: DayKey(year: 2028, month: 12, day: 31), kind: .cumulative(total: 12, unit: "livros")))
        let home = session.home
        #expect(home.yearPercent == nil)
        #expect(home.yearMessage != nil)
        #expect(!home.isEmpty)
    }
}

@Suite("Mission detail text")
struct MissionDetailTests {
    let today = DayKey(year: 2027, month: 3, day: 10)

    func text(_ period: PeriodKind, _ target: RecurringTarget, difficulty: Difficulty = .medium, logged: [Double] = []) -> String {
        let goal = Goal(category: .reading, title: "x", start: DayKey(year: 2027, month: 1, day: 1), end: DayKey(year: 2027, month: 12, day: 31),
                        kind: .recurring(Recurrence(RecurrenceRule(period: period, target: target), from: DayKey(year: 2027, month: 1, day: 1)), difficulty: difficulty))
        let logs = logged.enumerated().map { i, amount in
            LogEntry(timestamp: Date(timeIntervalSince1970: Double(i)), day: today, category: .reading, kind: .mission(goal.id), amount: amount)
        }
        let status = GameEngine().missionStatuses(in: GameState(goals: [goal], logs: logs), today: today).first!
        return MissionDetail.text(status)
    }

    @Test func shortWeekIsExplained() throws {
        let wednesday = DayKey(year: 2027, month: 3, day: 10)
        let goal = Goal(category: .gym, title: "Treinar", start: wednesday, end: wednesday.endOfYear,
                        kind: .recurring(Recurrence(RecurrenceRule(period: .weekly, target: .count(4)), from: wednesday), difficulty: .medium))
        let status = try #require(GameEngine().missionStatuses(in: GameState(goals: [goal]), today: wednesday).first)
        #expect(MissionDetail.shortPeriodNote(status) == "Semana curta: 3 em vez de 4")
        let model = HomeBuilder.model(state: GameState(goals: [goal]), today: wednesday, plan: nil, engine: GameEngine())
        #expect(model.extras.first?.periodNote == "Semana curta: 3 em vez de 4")
        let whole = try #require(GameEngine().missionStatuses(in: GameState(goals: [goal]), today: DayKey(year: 2027, month: 3, day: 15)).first)
        #expect(MissionDetail.shortPeriodNote(whole) == nil)

        let reading = Goal(category: .reading, title: "Ler", start: DayKey(year: 2027, month: 3, day: 21), end: wednesday.endOfYear,
                           kind: .recurring(Recurrence(RecurrenceRule(period: .monthly, target: .quantity(300, unit: "páginas")), from: DayKey(year: 2027, month: 3, day: 21)), difficulty: .medium))
        let month = try #require(GameEngine().missionStatuses(in: GameState(goals: [reading]), today: DayKey(year: 2027, month: 3, day: 21)).first)
        // A cut month keeps the full target and explains that a miss does not count against.
        #expect(month.target == 300 && month.isOptionalPeriod)
        #expect(MissionDetail.shortPeriodNote(month) == MissionDetail.monthNote)
        #expect(MissionDetail.text(month) == "0/300 páginas")
    }

    @Test func checkInIsNamedForTheActionNotTheGoal() throws {
        let today = DayKey(year: 2027, month: 3, day: 10)
        // The name is an option of the value goal, never derived from the category.
        func goal(_ category: CategoryID, title: String?) -> Goal {
            Goal(category: category, title: "Chegar ao peso", start: today, end: today.endOfYear,
                 kind: .targetValue(TargetValueSpec(initial: 70, target: 75, unit: "kg",
                                                    checkIn: Recurrence(RecurrenceRule(period: .weekly, target: .check), from: today),
                                                    checkInTitle: title)))
        }
        let named = HomeBuilder.model(state: GameState(goals: [goal(.work, title: "Registrar peso")]), today: today, plan: nil, engine: GameEngine())
        #expect((named.missions + named.extras).map(\.title) == ["Registrar peso"])
        let unnamed = HomeBuilder.model(state: GameState(goals: [goal(.weight, title: nil)]), today: today, plan: nil, engine: GameEngine())
        #expect((unnamed.missions + unnamed.extras).map(\.title) == ["Registrar valor"])
        let gym = Goal(category: .gym, title: "Treinar", start: today, end: today.endOfYear,
                       kind: .recurring(Recurrence(RecurrenceRule(period: .daily, target: .check), from: today), difficulty: .medium))
        let plain = HomeBuilder.model(state: GameState(goals: [gym]), today: today, plan: nil, engine: GameEngine())
        #expect((plain.missions + plain.extras).map(\.title) == ["Treinar"])
    }

    @Test func checkShowsNothingThenDone() {
        // No points on screen: nothing until it is done.
        #expect(text(.daily, .check) == "")
        #expect(text(.daily, .check, difficulty: .hard) == "")
        #expect(text(.daily, .check, logged: [1]) == "Feita")
    }

    @Test func moneyQuantitiesUseReais() {
        #expect(text(.monthly, .quantity(300, unit: "R$"), logged: [100]) == "R$\u{00A0}100 de R$\u{00A0}300")
        #expect(text(.monthly, .quantity(300, unit: "R$"), logged: [99.5]) == "R$\u{00A0}99,50 de R$\u{00A0}300")
    }

    @Test func timesAndQuantitiesShowProgress() {
        #expect(text(.weekly, .count(4), logged: [1]) == "1/4 na semana")
        #expect(text(.monthly, .count(2)) == "0/2 no mês")
        #expect(text(.daily, .quantity(15, unit: "páginas"), logged: [10]) == "10/15 páginas")
        #expect(text(.daily, .quantity(2, unit: "litros"), logged: [1.5]) == "1,5/2 litros")
    }
}
