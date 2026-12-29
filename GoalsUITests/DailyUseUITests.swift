import XCTest

/// Drives the real app on a separate test store: first launch, creating goals,
/// completing missions and relaunching. With `SCREENSHOT_DIR` set (pass it as
/// `TEST_RUNNER_SCREENSHOT_DIR`), saves a PNG of each step there.
@MainActor
final class DailyUseUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(reset: Bool, store: String = "daily-use") {
        app = XCUIApplication()
        app.launchArguments = ["-uiTestStore", store, "-now", "2026-12-29T10:00"] + (reset ? ["-uiTestReset"] : [])
        app.launch()
    }

    private func shot(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        if let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] {
            try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Scrolls until the element can be tapped.
    private func reveal(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        var tries = 0
        // In forms the save button is a fixed footer: the element must sit above it, not under it.
        func coveredByFooter() -> Bool {
            let footer = app.buttons.matching(NSPredicate(format: "identifier IN %@", ["goal.save", "mission.save"])).firstMatch
            return footer.exists && element.frame.maxY > footer.frame.minY - 24
        }
        while !(element.exists && element.isHittable && !coveredByFooter()) && tries < 8 {
            app.swipeUp()
            tries += 1
        }
        XCTAssertTrue(element.isHittable, "not reachable: \(element)", file: file, line: line)
    }

    /// Back to the top of a form. A swipe down at the very top would close the sheet, so only swipe while the name is hidden.
    private func scrollFormToTop() {
        var tries = 0
        while !app.textFields["goal.title"].isHittable && tries < 6 {
            app.swipeDown()
            tries += 1
        }
    }

    private func mission(_ label: String) -> XCUIElement { app.buttons[label] }

    /// Taps a field until it has the keyboard, then types (scrolling closes the keyboard).
    private func type(_ text: String, into field: XCUIElement) {
        let done = app.buttons["keyboard.done"]
        if done.exists { done.tap() }
        reveal(field)
        for _ in 0..<3 {
            field.tap()
            if app.keyboards.firstMatch.waitForExistence(timeout: 2),
               (field.value(forKey: "hasKeyboardFocus") as? Bool) == true { break }
        }
        field.typeText(text)
    }

    private func createGoal(area: String, frequency: String, title: String? = nil, startToday: Bool, fields: [String: String] = [:], shotName: String? = nil) {
        app.buttons["Nova meta"].firstMatch.tap()
        app.buttons[area].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", frequency)).firstMatch.tap()
        if let title {
            let field = app.textFields["goal.title"]
            field.tap()
            field.typeText(title)
        }
        for (id, text) in fields {
            type(text, into: app.textFields[id])
        }
        if startToday {
            let toggle = app.buttons["goal.startToday"]
            reveal(toggle)
            toggle.tap()
        }
        let done = app.buttons["keyboard.done"]
        if done.exists { done.tap() }
        if let shotName {
            scrollFormToTop()
            shot(shotName)
        }
        // The save button sits in the fixed footer: no scrolling needed.
        app.buttons["goal.save"].tap()
        XCTAssertTrue(app.staticTexts["MISSÕES DE HOJE"].waitForExistence(timeout: 5))
    }

    func testFirstLaunchCreateGoalsCompleteMissionsAndRelaunch() {
        launch(reset: true)

        // First launch
        XCTAssertTrue(app.buttons["Criar primeira meta"].waitForExistence(timeout: 5))
        shot("01-primeira-abertura")
        app.buttons["Agora não"].tap()
        XCTAssertTrue(app.buttons["Nova meta"].firstMatch.waitForExistence(timeout: 5))
        shot("02-home-vazia")

        // The three kinds asked for: daily, weekly, with a deadline.
        app.buttons["Nova meta"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Qual área?"].waitForExistence(timeout: 5))
        shot("03-nova-meta-area")
        app.buttons["Leitura"].tap()
        shot("04-nova-meta-frequencia")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Todo dia")).firstMatch.tap()
        let toggle = app.buttons["goal.startToday"]
        reveal(toggle)
        toggle.tap()
        scrollFormToTop()
        shot("05-meta-diaria")
        // The save button sits in the fixed footer: no scrolling needed.
        app.buttons["goal.save"].tap()

        createGoal(area: "Academia", frequency: "Toda semana", startToday: true, shotName: "06-meta-semanal")
        createGoal(area: "Leitura", frequency: "Com prazo", title: "Ler 12 livros", startToday: false,
                   fields: ["goal.total": "12"], shotName: "07-meta-com-prazo")
        createGoal(area: "Comida", frequency: "Todo dia", startToday: true)
        createGoal(area: "Faculdade", frequency: "Dias específicos", startToday: true)
        createGoal(area: "Trabalho", frequency: "Toda semana", startToday: true)

        // Missions generated by themselves: 3 main, the rest in Extras.
        app.swipeDown()
        XCTAssertTrue(app.buttons["home.extras"].waitForExistence(timeout: 5))
        shot("08-home-extras-fechado")

        // Three missions, three taps.
        let main = app.buttons.matching(NSPredicate(format: "value BEGINSWITH '+' OR value CONTAINS '/'")).allElementsBoundByIndex.prefix(3).map { $0.label }
        XCTAssertEqual(main.count, 3)
        for label in main { mission(label).tap() }
        sleep(1)
        for label in main {
            XCTAssertTrue((mission(label).value as? String ?? "").hasPrefix("concluída"), "\(label) not done")
        }
        shot("09-home-tres-feitas")

        app.buttons["home.extras"].tap()
        reveal(app.buttons["Ajustes"])
        shot("10-home-extras-aberto")

        // Close and reopen: everything is still there.
        app.terminate()
        launch(reset: false)
        XCTAssertTrue(app.buttons["home.extras"].waitForExistence(timeout: 5))
        for label in main {
            XCTAssertTrue((mission(label).value as? String ?? "").hasPrefix("concluída"), "\(label) lost after relaunch")
        }
        shot("11-home-reaberto")

        // Settings
        let settings = app.buttons["Ajustes"]
        reveal(settings)
        settings.tap()
        XCTAssertTrue(app.staticTexts["VIRADA DO DIA"].waitForExistence(timeout: 5))
        shot("12-ajustes")
    }

    /// The weight area end to end, the mission menu, the goals list and a short week.
    func testWeightMissionMenuAndGoalsList() {
        launch(reset: true, store: "weight-menus")
        XCTAssertTrue(app.buttons["Agora não"].waitForExistence(timeout: 5))
        app.buttons["Agora não"].tap()

        // 4 times a week starting on a Tuesday: 6 of 7 days → 3 instead of 4.
        app.buttons["Nova meta"].firstMatch.tap()
        app.buttons["Academia"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Toda semana")).firstMatch.tap()
        let times = app.descendants(matching: .any)["Vezes por semana"]
        reveal(times)
        for _ in 0..<5 where (times.value as? String) != "4" { times.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).tap() }
        XCTAssertEqual(times.value as? String, "4")
        let gymToday = app.buttons["goal.startToday"]
        reveal(gymToday)
        gymToday.tap()
        app.buttons["goal.save"].tap()
        XCTAssertTrue(app.staticTexts["MISSÕES DE HOJE"].waitForExistence(timeout: 5))
        createGoal(area: "Leitura", frequency: "Todo dia", startToday: true)

        // Weight: a value goal with a weekly weigh-in.
        app.buttons["Nova meta"].firstMatch.tap()
        app.buttons["Peso"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Com prazo")).firstMatch.tap()
        type("70", into: app.textFields["goal.initial"])
        let target = app.textFields["goal.target"]
        target.tap()
        target.typeText("75")
        XCTAssertTrue(app.buttons["keyboard.done"].waitForExistence(timeout: 3))
        shot("w1-teclado-com-ok")
        app.buttons["keyboard.done"].tap()
        let toggle = app.buttons["goal.startToday"]
        reveal(toggle)
        toggle.tap()
        scrollFormToTop()
        shot("w2-meta-de-peso")
        app.buttons["goal.save"].tap()
        XCTAssertTrue(app.staticTexts["MISSÕES DE HOJE"].waitForExistence(timeout: 5))
        shot("w3-home-com-pesagem")

        // Weigh-in: one tap asks for the value.
        let weighIn = mission("Registrar peso, Peso")
        reveal(weighIn)
        weighIn.tap()
        let field = app.textFields["amount.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText("70,4")
        shot("w4-registrar-pesagem")
        app.buttons["amount.save"].tap()
        XCTAssertTrue((weighIn.value as? String ?? "").hasPrefix("concluída"))
        app.swipeDown()
        shot("w5-home-pesagem-feita")

        // Hold a mission: menu with the short-week note.
        let training = mission("Treinar, Academia")
        reveal(training)
        training.press(forDuration: 1.2)
        let note = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Semana curta")).firstMatch
        _ = note.waitForExistence(timeout: 3)
        shot("w6-menu-da-missao")
        XCTAssertTrue(note.exists)
        for _ in 0..<3 where note.exists {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.15)).tap()
            _ = note.waitForNonExistence(timeout: 2)
        }

        // Goals list and editing.
        let goals = app.buttons["Metas e missões"]
        reveal(goals)
        goals.tap()
        XCTAssertTrue(app.navigationBars["Metas e missões"].waitForExistence(timeout: 5))
        shot("w7-metas-e-missoes")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Treinar")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Semana curta: 3 em vez de 4")).firstMatch.waitForExistence(timeout: 5))
        shot("w8-editar-semana-curta")
        app.buttons["form.close"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Chegar ao peso")).firstMatch.tap()
        let progress = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Atual 70,4 kg")).firstMatch
        reveal(progress)
        shot("w9-editar-peso")
    }

    /// The fixed footer with the form at the top, in the middle and at the end of the scroll.
    func testFormFooterWhileScrolling() {
        launch(reset: true, store: "form-footer")
        XCTAssertTrue(app.buttons["Agora não"].waitForExistence(timeout: 5))
        app.buttons["Agora não"].tap()
        app.buttons["Nova meta"].firstMatch.tap()
        app.buttons["Academia"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Toda semana")).firstMatch.tap()
        XCTAssertTrue(app.buttons["goal.save"].waitForExistence(timeout: 3))
        shot("f1-rodape-topo")
        app.swipeUp(velocity: .slow)
        shot("f2-rodape-meio")
        for _ in 0..<4 { app.swipeUp() }
        shot("f3-rodape-fim")
        XCTAssertTrue(app.buttons["goal.save"].isHittable)
    }
}
