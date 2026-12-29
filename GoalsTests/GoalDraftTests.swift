import Engine
import Foundation
import Testing
@testable import Goals

@Suite("Goal form")
struct GoalDraftTests {
    let today = DayKey(year: 2027, month: 3, day: 10)
    let december = DayKey(year: 2026, month: 12, day: 29)

    @Test func categorySuggestionPrefillsTheForm() throws {
        let reading = GoalDraft(template: "reading", frequency: .daily, today: today)
        #expect(reading.title == "Ler")
        #expect(reading.target == .quantity && reading.quantityText == "15" && reading.unit == "páginas")
        let goal = try #require(reading.makeGoal(today: today))
        guard case .recurring(let recurrence, let difficulty) = goal.kind else { Issue.record("kind"); return }
        #expect(recurrence.currentRule == RecurrenceRule(period: .daily, target: .quantity(15, unit: "páginas")))
        #expect(difficulty == .medium)
        #expect(goal.importance == 2)
        #expect(goal.start == today && goal.end == DayKey(year: 2027, month: 12, day: 31))
    }

    @Test func otherFrequencyStartsBlank() {
        let draft = GoalDraft(template: "reading", frequency: .weekly, today: today)
        #expect(draft.title.isEmpty)
        #expect(draft.target == .check)
        #expect(draft.problems(today: today) == ["Dê um nome à meta."])
    }

    @Test func lastDaysOfTheYearDefaultToNextYear() {
        let draft = GoalDraft(template: "food", frequency: .daily, today: december)
        #expect(draft.start == DayKey(year: 2027, month: 1, day: 1))
        #expect(draft.end == DayKey(year: 2027, month: 12, day: 31))
    }

    @Test func weekdaysNeedAtLeastOneDay() {
        var draft = GoalDraft(template: "college", frequency: .weekdays, today: today)
        #expect(draft.problems(today: today).isEmpty)
        draft.weekdays = []
        #expect(draft.problems(today: today).contains("Escolha pelo menos um dia da semana."))
    }

    @Test func deadlineKinds() throws {
        var books = GoalDraft(template: "reading", frequency: .deadline, today: today)
        books.title = "12 livros"
        books.totalText = "12"
        #expect(books.deadlineKind == .cumulative && books.unit == "livros")
        #expect(try #require(books.makeGoal(today: today)).kind == .cumulative(total: 12, unit: "livros"))

        var weight = GoalDraft(template: "weight", frequency: .deadline, today: today)
        weight.initialText = "60,5"
        weight.targetValueText = "66"
        let goal = try #require(weight.makeGoal(today: today))
        guard case .targetValue(let spec) = goal.kind else { Issue.record("kind"); return }
        #expect(spec.initial == 60.5 && spec.target == 66 && spec.unit == "kg")
        #expect(spec.checkIn?.currentRule == GoalDefaults.weighInRule())
        #expect(spec.smoothsRecentValues && spec.checkInTitle == "Registrar peso")

        weight.targetValueText = "60,5"
        #expect(weight.problems(today: today).contains("O alvo precisa ser diferente do valor atual."))

        var steps = GoalDraft(template: "college", frequency: .deadline, today: today)
        steps.title = "TCC"
        steps.milestones = ["Tema", " ", "Entrega"]
        guard case .milestones(let list) = try #require(steps.makeGoal(today: today)).kind else { Issue.record("kind"); return }
        #expect(list.map(\.title) == ["Tema", "Entrega"])
    }

    @Test func madeUpCategoryUsesNeutralDefaults() throws {
        let mine = CategoryID()
        let draft = GoalDraft(category: mine, frequency: .weekly, today: today)
        #expect(draft.title.isEmpty && draft.target == .check)
        #expect(GoalSuggestion.neutral.frequency == .weekly && GoalSuggestion.neutral.target == .check)
        var value = GoalDraft(category: mine, frequency: .deadline, today: today)
        #expect(value.deadlineKind == .cumulative)
        value.deadlineKind = .targetValue
        value.title = "Juntar"
        value.initialText = "0"
        value.targetValueText = "5000"
        guard case .targetValue(let spec) = try #require(value.makeGoal(today: today)).kind else { Issue.record("kind"); return }
        // Options of the value goal: off by default, except the weekly reminder with a neutral name.
        #expect(!spec.smoothsRecentValues && spec.checkIn != nil && spec.checkInTitle == "Registrar valor")
        value.value.checkInTitle = " "
        #expect(value.problems(today: today).contains("Dê um nome à missão de registro."))
    }

    @Test func investmentSuggestsMoneyEveryMonth() {
        let draft = GoalDraft(template: "investment", frequency: .monthly, today: today)
        #expect(draft.title == "Aportar" && draft.target == .quantity && draft.quantityText == "300" && draft.unit == "R$")
        let savings = GoalDraft(template: "investment", frequency: .deadline, today: today)
        #expect(savings.deadlineKind == .cumulative && savings.unit == "R$")
    }

    @Test func editingKeepsIdAndChangesTheRuleFromTheNextPeriod() throws {
        let start = DayKey(year: 2027, month: 1, day: 1)
        let original = try #require(GoalDraft(template: "gym", frequency: .weekly, today: start).makeGoal(today: start))
        var draft = GoalDraft(goal: original)
        #expect(draft.count == 4)
        draft.count = 3
        let edited = try #require(draft.makeGoal(existing: original, today: today))
        #expect(edited.id == original.id)
        guard case .recurring(let recurrence, _) = edited.kind else { Issue.record("kind"); return }
        #expect(recurrence.rule(on: today)?.target == .count(4))
        #expect(recurrence.rule(on: today.endOfWeek.adding(days: 1))?.target == .count(3))
    }

    @Test func editingMilestonesKeepsTheIdsOfNamesThatStay() throws {
        var draft = GoalDraft(template: "college", frequency: .deadline, today: today)
        draft.title = "TCC"
        draft.milestones = ["Tema", "Entrega"]
        let original = try #require(draft.makeGoal(today: today))
        var edit = GoalDraft(goal: original)
        edit.milestones = ["Tema", "Banca", "Entrega"]
        let edited = try #require(edit.makeGoal(existing: original, today: today))
        guard case .milestones(let before) = original.kind, case .milestones(let after) = edited.kind else { Issue.record("kind"); return }
        #expect(after[0].id == before[0].id && after[2].id == before[1].id)
    }

    @Test func amountsAcceptCommaOrDot() {
        #expect(Formatting.parseAmount("2,5") == 2.5)
        #expect(Formatting.parseAmount("2.5") == 2.5)
        #expect(Formatting.parseAmount("1.620,5") == 1620.5)
        #expect(Formatting.parseAmount("abc") == nil)
        #expect(Formatting.parseAmount("") == nil)
    }
}
