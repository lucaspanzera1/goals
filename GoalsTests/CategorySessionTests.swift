import Engine
import Foundation
import Testing
@testable import Goals

@MainActor
@Suite("Session: categories")
struct CategorySessionTests {
    let tests = SessionTests()

    /// A first launch: nothing stored, not even categories.
    func emptySession() throws -> (GameSession, GameStore) {
        let store = GameStore(container: try Persistence.makeContainer(inMemory: true))
        return (GameSession(store: store, state: GameState(), clock: tests.clock(), settings: tests.settings()), store)
    }

    @Test func appStartsEmptyWithOneTapSuggestions() throws {
        let (session, store) = try emptySession()
        #expect(session.openCategories.isEmpty && store.isEmpty)
        #expect(session.home.attributes.isEmpty)
        #expect(session.home.suggestions.map(\.name)
                == ["Faculdade", "Trabalho", "Academia", "Leitura", "Comida", "Peso", "Investimento", "Sono", "Projetos"])
        let investment = try #require(CategoryTemplate.of("investment"))
        let added = try #require(session.add(investment))
        #expect(added.name == "Investimento" && added.template == "investment")
        #expect(!session.home.suggestions.contains { $0.key == "investment" })
        #expect(try store.loadState().categories.map(\.name) == ["Investimento"])
    }

    @Test func namesAreShortAndUnique() throws {
        let (session, _) = try emptySession()
        #expect(session.addCategory(name: "  Música  ", icon: "music.note")?.name == "Música")
        #expect(session.addCategory(name: "musica", icon: "music.note") == nil)
        #expect(session.addCategory(name: String(repeating: "a", count: 21), icon: "book") == nil)
        #expect(session.addCategory(name: String(repeating: "a", count: 20), icon: "book") != nil)
        #expect(session.problems(saving: GoalCategory(name: "MÚSICA", icon: "book", order: 9)) == ["Já existe uma categoria com esse nome."])
    }

    @Test func atMostTwelveActive() throws {
        let (session, _) = try emptySession()
        for n in 1...12 { #expect(session.addCategory(name: "C\(n)", icon: "book") != nil) }
        #expect(session.addCategory(name: "C13", icon: "book") == nil)
        session.archive(session.openCategories[0].id)
        #expect(session.addCategory(name: "C13", icon: "book") != nil)
        // Unarchiving with twelve open is refused and explained.
        session.unarchive(session.archivedCategories[0].id)
        #expect(session.archivedCategories.count == 1 && session.failure != nil)
    }

    @Test func renameIconReorderPause() throws {
        let (session, store) = try emptySession()
        let a = try #require(session.addCategory(name: "A", icon: "book"))
        let b = try #require(session.addCategory(name: "B", icon: "book"))
        var renamed = a
        renamed.name = "Estudos"
        renamed.icon = "graduationcap"
        session.save(category: renamed)
        session.reorder([b.id, a.id])
        #expect(session.openCategories.map(\.name) == ["B", "Estudos"])
        session.pause(b.id)
        #expect(session.category(b.id)?.status(on: session.today) == .paused)
        session.resume(b.id)
        #expect(session.category(b.id)?.status(on: session.today) == .active)
        let stored = try store.loadState().categories.sorted { $0.order < $1.order }
        #expect(stored.map(\.name) == ["B", "Estudos"] && stored[1].icon == "graduationcap")
    }

    @Test func archiveAndDeleteOnlyWhenSafe() throws {
        let (session, _) = try emptySession()
        let c = try #require(session.addCategory(name: "Música", icon: "music.note"))
        #expect(session.canArchive(c.id) && session.canDelete(c.id))
        let goal = tests.recurring("Tocar", c.id, .daily, .check)
        session.save(goal: goal)
        #expect(!session.canArchive(c.id) && !session.canDelete(c.id))
        session.archive(c.id)
        #expect(session.archivedCategories.isEmpty)
        session.deleteCategory(c.id)
        #expect(session.category(c.id) != nil)
        // Only a goal that already ended: archive yes, delete no.
        let old = try #require(session.addCategory(name: "Antiga", icon: "book"))
        var ended = tests.recurring("Antes", old.id, .daily, .check)
        ended.end = session.today.adding(days: -1)
        session.save(goal: ended)
        #expect(session.canArchive(old.id) && !session.canDelete(old.id))
        session.archive(old.id)
        #expect(session.archivedCategories.map(\.name) == ["Antiga"])
    }

    @Test func homeShowsAllUpToSixThenFivePlusSeeAll() {
        #expect(HomeView.shown(Array(1...3)) == (Array(1...3), false))
        #expect(HomeView.shown(Array(1...6)).items == Array(1...6))
        #expect(!HomeView.shown(Array(1...6)).seeAll)
        #expect(HomeView.shown(Array(1...9)).items == Array(1...5))
        #expect(HomeView.shown(Array(1...9)).seeAll)
    }

    @Test func homeFollowsTheUserOrderAndHidesArchived() throws {
        let (session, _) = try emptySession()
        let a = try #require(session.addCategory(name: "A", icon: "book"))
        let b = try #require(session.addCategory(name: "B", icon: "book"))
        let c = try #require(session.addCategory(name: "C", icon: "book"))
        session.reorder([c.id, a.id, b.id])
        session.archive(a.id)
        #expect(session.home.attributes.map(\.category.name) == ["C", "B"])
    }
}
